# Builds SwitchRECOMP's optional runtime libraries and rebuilds the Windows runtime (Pikmin4.exe) with them:
#   - runtime\snxvk\libsnxvk.a : the Vulkan renderer (renderer=vulkan_native). GPL-3.0: a runtime built with it is a
#     GPL-3.0 work (see external\SwitchRECOMP\runtime\snxvk\README.txt).
#   - runtime\opus\win\libopus.a : libopus 1.5.2 (BSD-3) for the hwopus service; without it Opus audio is silent.
# Usage (PowerShell, from the repo root):  .\scripts\build-runtime.ps1 [-Python python] [-Cc C:\path\to\gcc.exe] [-Force]
# Downloads, once, the official sources the renderer's build_lib.py expects into runtime\snxvk\deps
# (Vulkan-Headers 1.4.365, volk 1.4.363, VulkanMemoryAllocator 3.4.0), glslang 16.6.0 into tools\glslang, and the
# opus-1.5.2 release tarball (SHA-256 checked). libopus needs cmake and ninja (WinLibs ships both).
param([string]$Python = "python", [string]$Cc = "gcc", [switch]$Force)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$sr = Join-Path $root "external\SwitchRECOMP"
$vk = Join-Path $sr "runtime\snxvk"
$lib = Join-Path $vk "libsnxvk.a"
$tools = Join-Path $root "tools"
$dl = Join-Path $tools "downloads"

function Get-Zip($url, $name, $dest) {
  New-Item -ItemType Directory -Force $dl, $dest | Out-Null
  $zip = Join-Path $dl $name
  if (-not (Test-Path $zip)) { Write-Host "Downloading $url"; Invoke-WebRequest $url -OutFile "$zip.part" -UseBasicParsing; Move-Item "$zip.part" $zip }  # .part: an interrupted download is not reused
  Expand-Archive -Force $zip $dest
}

if ($Force -or -not (Test-Path $lib)) {
  $deps = Join-Path $vk "deps"
  if (-not (Test-Path "$deps\Vulkan-Headers-1.4.365")) {
    Get-Zip "https://github.com/KhronosGroup/Vulkan-Headers/archive/refs/tags/v1.4.365.zip" "Vulkan-Headers-1.4.365.zip" $deps }
  if (-not (Test-Path "$deps\volk-vulkan-sdk-1.4.363.0")) {
    Get-Zip "https://github.com/zeux/volk/archive/refs/tags/vulkan-sdk-1.4.363.0.zip" "volk-1.4.363.0.zip" $deps }
  if (-not (Test-Path "$deps\VulkanMemoryAllocator-3.4.0")) {
    Get-Zip "https://github.com/GPUOpen-LibrariesAndSDKs/VulkanMemoryAllocator/archive/refs/tags/v3.4.0.zip" "VulkanMemoryAllocator-3.4.0.zip" $deps }
  $glslang = Join-Path $tools "glslang\bin\glslang.exe"
  if (-not (Test-Path $glslang)) {
    Get-Zip "https://github.com/KhronosGroup/glslang/releases/download/16.6.0/glslang-16.6.0-windows-x86_64-release.zip" "glslang-16.6.0.zip" (Join-Path $tools "glslang") }

  # build_lib.py calls the cross-compiler names (x86_64-w64-mingw32-ld/nm/objcopy/ar). Native MinGW builds such as
  # WinLibs ship them unprefixed; make prefixed copies in tools\mingw-prefix when they are missing.
  $env:Path = "$(Split-Path -Parent (Get-Command $Cc).Source);$env:Path"
  $pfx = Join-Path $tools "mingw-prefix"
  foreach ($t in "gcc", "g++", "ld", "nm", "objcopy", "ar") {
    if (-not (Get-Command "x86_64-w64-mingw32-$t" -ErrorAction SilentlyContinue)) {
      New-Item -ItemType Directory -Force $pfx | Out-Null
      Copy-Item (Get-Command $t).Source (Join-Path $pfx "x86_64-w64-mingw32-$t.exe") -Force
    }
  }
  $env:Path = "$pfx;$env:Path"
  $env:GLSLANG = $glslang
  $env:SWR_NO_DLSS = "1"   # DLSS needs NVIDIA's SDK; the stub is used instead
  $ErrorActionPreference = "Continue"
  & $Python -I (Join-Path $vk "build_lib.py")
  $code = $LASTEXITCODE; $ErrorActionPreference = "Stop"
  if ($code -ne 0 -or -not (Test-Path $lib)) { throw "libsnxvk.a build failed ($code)" }
}

$opusLib = Join-Path $sr "runtime\opus\win\libopus.a"
if ($Force -or -not (Test-Path $opusLib)) {
  New-Item -ItemType Directory -Force $dl, (Join-Path $tools "src") | Out-Null
  $tgz = Join-Path $dl "opus-1.5.2.tar.gz"
  if (-not (Test-Path $tgz)) {
    Invoke-WebRequest "https://github.com/xiph/opus/releases/download/v1.5.2/opus-1.5.2.tar.gz" -OutFile $tgz -UseBasicParsing }
  if ((Get-FileHash $tgz).Hash -ne "65C1D2F78B9F2FB20082C38CBE47C951AD5839345876E46941612EE87F9A7CE1") {
    Remove-Item $tgz; throw "opus-1.5.2.tar.gz checksum mismatch" }
  tar -xzf $tgz -C (Join-Path $tools "src")
  $osrc = Join-Path $tools "src\opus-1.5.2"; $obld = Join-Path $tools "src\opus-build"
  $env:Path = "$(Split-Path -Parent (Get-Command $Cc).Source);$env:Path"
  $ErrorActionPreference = "Continue"
  cmake -S $osrc -B $obld -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=gcc -DBUILD_SHARED_LIBS=OFF `
    -DOPUS_BUILD_TESTING=OFF -DOPUS_BUILD_PROGRAMS=OFF -DOPUS_STACK_PROTECTOR=OFF -DOPUS_FORTIFY_SOURCE=OFF | Out-Null
  cmake --build $obld | Select-Object -Last 1
  $ErrorActionPreference = "Stop"
  if (-not (Test-Path "$obld\libopus.a")) { throw "libopus build failed" }
  New-Item -ItemType Directory -Force (Split-Path -Parent $opusLib) | Out-Null
  Copy-Item "$obld\libopus.a" $opusLib -Force
}

# The recompiler reuses bin\runtime_win64_win32.exe when it exists, so rebuild it now that the library is there.
$ErrorActionPreference = "Continue"
& $Python -I (Join-Path $sr "switchrecomp.py") --build-runtime --target win64 --backend win32 --cc $Cc
$code = $LASTEXITCODE; $ErrorActionPreference = "Stop"
if ($code -ne 0) { throw "runtime build failed ($code)" }
Write-Host "Runtime with the Vulkan renderer and Opus: $sr\bin\runtime_win64_win32.exe"
