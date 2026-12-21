# Recompiles Pikmin 4 from game\ into build\ with SwitchRECOMP.
# Usage (PowerShell, from the repo root):
#   .\scripts\build.ps1 [-Cc gcc|tcc|C:\path\to\gcc.exe] [-Python C:\path\to\python.exe] [-Game D:\path\to\game] [-Native]
# By default it uses SwitchRECOMP's own Python and GCC (fetched by its Install.bat on the first run).
# To use ones already on the PC instead, pass -Python (any Python 3) and -Cc with a compiler on PATH or a full path,
# e.g. -Python python -Cc C:\WinLibs\mingw64\bin\gcc.exe ; then Install.bat is not run.
# Note: the source checkout of SwitchRECOMP has no bundled tcc\ (that comes in its release package), so -Cc tcc only
# works if tcc is on PATH.
param(
  [string]$Cc = "gcc",
  [string]$Python,
  [string]$Game,
  [switch]$Native,
  [switch]$NoVulkan   # skip the Vulkan renderer (OpenGL only; config\pikmin4.ini then needs renderer=opengl)
)
# The runtime (Pikmin4.exe) is compiled from external\SwitchRECOMP\runtime with the same compiler. If -Cc is tcc it
# cannot be (TCC has no C++): build it once with gcc, or keep the Pikmin4.exe already in build\.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$sr = Join-Path $root "external\SwitchRECOMP"
if (-not $Game) { $Game = Join-Path $root "game" }
$out = Join-Path $root "build"

if (-not (Test-Path "$Game\exefs\main")) { throw "No $Game\exefs\main. Run scripts\extract.ps1 first." }
if (-not $Python) {
  $Python = "$sr\python\python.exe"
  if (-not (Test-Path $Python)) {
    Write-Host "First run: fetching SwitchRECOMP's Python and GCC (Install.bat)..."
    Push-Location $sr; cmd /c "Install.bat < NUL"; Pop-Location
    if (-not (Test-Path $Python)) { throw "Install.bat did not produce $Python" }
  }
}
New-Item -ItemType Directory -Force -Path $out | Out-Null
# Local fixes to the submodule (patches\*.patch), applied once; e.g. GCC 14+ rejects implicit declarations.
# Later patches change lines earlier ones added, so a single patch can't be checked on its own: the whole chain is
# applied to a clean copy of the submodule's HEAD and the files it touches are compared with the submodule's.
$patches = @(Get-ChildItem "$root\patches" -Filter *.patch | Sort-Object Name)
$ErrorActionPreference = "Continue"
git -C $sr diff --quiet HEAD -- runtime 2>$null
$clean = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = "Stop"
if ($clean) {
  foreach ($p in $patches) {
    git -C $sr apply $p.FullName
    if ($LASTEXITCODE -ne 0) { throw "could not apply $($p.Name) to external\SwitchRECOMP" }
  }
} else {
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("p4chain_" + [guid]::NewGuid().ToString("N"))
  New-Item -ItemType Directory -Force -Path $tmp | Out-Null
  try {
    git -C $sr archive -o "$tmp\rt.tar" HEAD runtime
    tar -xf "$tmp\rt.tar" -C $tmp
    $touched = @{}
    foreach ($p in $patches) {
      git -C $tmp apply --whitespace=nowarn $p.FullName
      if ($LASTEXITCODE -ne 0) { throw "$($p.Name) does not apply in order to a clean external\SwitchRECOMP" }
      Select-String -Path $p.FullName -Pattern '^\+\+\+ b/(.+)$' | ForEach-Object { $touched[$_.Matches[0].Groups[1].Value] = 1 }
    }
    $bad = @($touched.Keys | Where-Object {
      $want = "$tmp\$_"; $have = Join-Path $sr $_
      -not (Test-Path $have) -or ([IO.File]::ReadAllText($want) -replace "`r", "") -ne ([IO.File]::ReadAllText($have) -replace "`r", "")
    })
    if ($bad.Count) { throw "external\SwitchRECOMP has changes that are not patches\*.patch applied in order: $($bad -join ', ')" }
  } finally { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
}
# The Vulkan renderer (default in config\pikmin4.ini) and Opus audio need a runtime linked with libsnxvk.a and
# libopus.a; build them once.
if (-not $NoVulkan -and -not ((Test-Path "$sr\runtime\snxvk\libsnxvk.a") -and (Test-Path "$sr\runtime\opus\win\libopus.a"))) {
  & "$PSScriptRoot\build-runtime.ps1" -Python $Python -Cc $Cc
}
# -o is a name only (SwitchRECOMP strips path characters from it); the folder goes in --outdir.
$opts = @("-I", "$sr\switchrecomp.py", $Game, "--outdir", $out, "-o", "Pikmin4", "--cc", $Cc, "-O", "3")
if ($Native) { $opts += "--native" }
$t0 = Get-Date
# Windows PowerShell turns a native program's stderr into errors, so don't stop on them here; the exit code decides.
$ErrorActionPreference = "Continue"
& $Python @opts 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath "$out\recompile.log"
$code = $LASTEXITCODE
$ErrorActionPreference = "Stop"
if ($code -ne 0) { throw "recompile failed ($code), see $out\recompile.log" }
# the defaults only where there are no settings yet: a rebuild keeps the player's own
if (-not (Test-Path "$out\Pikmin4.ini")) { Copy-Item "$root\config\pikmin4.ini" "$out\Pikmin4.ini" }
Write-Host ("Built $out\Pikmin4.exe in {0:n0} s" -f ((Get-Date) - $t0).TotalSeconds)
