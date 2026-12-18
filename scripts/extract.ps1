# Extracts YOUR OWN Pikmin 4 dump into game\exefs and game\romfs with nstool.
# Usage (PowerShell, from the repo root):
#   .\scripts\extract.ps1 -Keys C:\switch\prod.keys -Base C:\dumps\Pikmin4.nsp [-Update C:\dumps\Pikmin4_v1.x.nsp] [-NsTool C:\tools\nstool.exe]
# nstool: https://github.com/jakcron/nstool/releases (v1.9.2 tested; it handles key generation 16, hactool 1.4.0 does not).
# Title keys come from the .tik inside the NSP, so title.keys is not needed for eShop dumps.
# Keys and dumps are read where they are. Temporary files go to -Work (default %TEMP%\pikmin4-extract);
# only game\ (git-ignored) is written in the repo. The NCAs are about the size of the dump, so pick a -Work on a
# drive with room. Dump file names with [ ] or (TM) are fine: they are read with -LiteralPath.
param(
  [Parameter(Mandatory)] [string]$Keys,
  [Parameter(Mandatory)] [string]$Base,
  [string]$Update,
  [string]$NsTool = "nstool",
  [string]$Work = (Join-Path $env:TEMP "pikmin4-extract")
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
$Keys = (Resolve-Path -LiteralPath $Keys).Path
Remove-Item -Recurse -Force $Work -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $game, $Work | Out-Null

function Invoke-NsTool([string[]]$a) {
  # nstool prints key material with -v/--showkeys; we never pass those, and only keep its exit code.
  & $NsTool -k $Keys @a | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "nstool failed ($LASTEXITCODE): $($a -join ' ')" }
}
function Expand-Package($file, $dir) {
  $file = (Resolve-Path -LiteralPath $file).Path
  if ($file -match '\.xci$') { Invoke-NsTool @('-x', '/secure', $dir, $file) }
  else { Invoke-NsTool @('-x', $dir, $file) }
}
# The Program NCA is the largest NCA in the package.
function Get-ProgramNca($dir) { Get-ChildItem $dir -Filter *.nca | Sort-Object Length -Descending | Select-Object -First 1 }
function Get-Ticket($dir) { Get-ChildItem $dir -Filter *.tik | Select-Object -First 1 }

Expand-Package $Base "$Work\base"
$baseNca = (Get-ProgramNca "$Work\base").FullName
$baseTik = Get-Ticket "$Work\base"
$nca = $baseNca; $tik = $baseTik; $extra = @()
if ($Update) {
  Expand-Package $Update "$Work\update"
  $nca = (Get-ProgramNca "$Work\update").FullName
  $tik = Get-Ticket "$Work\update"
  $extra = @('--basenca', $baseNca)
}
$tikArg = if ($tik) { @('--tik', $tik.FullName) } else { @() }
# Partition 0 = exefs, partition 1 = romfs (for an update NCA with --basenca, the patched romfs).
Remove-Item -Recurse -Force "$game\exefs", "$game\romfs" -ErrorAction SilentlyContinue
Invoke-NsTool ($tikArg + $extra + @('--part0', "$game\exefs", $nca))
Invoke-NsTool ($tikArg + $extra + @('--part1', "$game\romfs", $nca))
Remove-Item -Recurse -Force $Work

Get-ChildItem "$game\exefs" | Select-Object Name, Length
Write-Host "main SHA-256: $((Get-FileHash "$game\exefs\main").Hash)"
Write-Host "Done. exefs and romfs are in $game (ignored by git). Next: .\scripts\build.ps1"
