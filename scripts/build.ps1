# Recompiles Pikmin 4 from game\ into build\ with SwitchRECOMP.
# Usage (PowerShell, from the repo root):  .\scripts\build.ps1 [-Cc gcc|tcc] [-Native]
param([string]$Cc = "gcc", [switch]$Native)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$sr = Join-Path $root "external\SwitchRECOMP"
$game = Join-Path $root "game"
$out = Join-Path $root "build"

if (-not (Test-Path "$game\exefs\main")) { throw "No game\exefs\main. Run scripts\extract.ps1 first." }
if (-not (Test-Path "$sr\python\python.exe")) {
  Write-Host "First run: fetching SwitchRECOMP's Python and GCC (Install.bat)..."
  Push-Location $sr; cmd /c Install.bat; Pop-Location
}
New-Item -ItemType Directory -Force -Path $out | Out-Null
$opts = @("$sr\switchrecomp.py", $game, "-o", "$out\Pikmin4", "--cc", $Cc, "-O", "3")
if ($Native) { $opts += "--native" }
& "$sr\python\python.exe" @opts
if ($LASTEXITCODE -ne 0) { throw "recompile failed ($LASTEXITCODE)" }
Copy-Item "$root\config\pikmin4.ini" "$out\Pikmin4.ini" -Force
Write-Host "Built $out\Pikmin4.exe"
