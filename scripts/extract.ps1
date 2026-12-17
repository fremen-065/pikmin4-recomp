# Extracts YOUR OWN Pikmin 4 dump into game\exefs and game\romfs.
# Usage (PowerShell, from the repo root):
#   .\scripts\extract.ps1 -Keys C:\switch\prod.keys -Base C:\dumps\Pikmin4.nsp [-Update C:\dumps\Pikmin4_v1.x.nsp]
# Prefer nstool (https://github.com/jakcron/nstool/releases), which handles key generation 16; hactool 1.4.0 does not.
# This script still uses hactoolnet syntax and is being switched to nstool.
# Keys and dumps are read where they are. Temporary files go to %TEMP%; only game\ (git-ignored) is written in the repo.
# For an XCI, pass -Base game.xci; it is unpacked from its secure partition.
param(
  [Parameter(Mandatory)] [string]$Keys,
  [Parameter(Mandatory)] [string]$Base,
  [string]$Update
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
$tmp = Join-Path $env:TEMP "pikmin4-extract"
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $game, $tmp | Out-Null

function Unpack($file, $dir) {
  if ($file -match '\.xci$') { hactoolnet -k $Keys -t xci $file --securedir $dir }
  else { hactoolnet -k $Keys -t pfs0 $file --outdir $dir }
  if ($LASTEXITCODE -ne 0) { throw "could not unpack $file" }
}
# The Program NCA is the largest NCA in the package.
function ProgramNca($dir) { Get-ChildItem $dir -Filter *.nca | Sort-Object Length -Descending | Select-Object -First 1 }

Unpack $Base "$tmp\base"
$baseNca = (ProgramNca "$tmp\base").FullName
if ($Update) {
  Unpack $Update "$tmp\update"
  # Title keys for eShop dumps come from the .tik in the package; hactoolnet reads them from the folder.
  $updNca = (ProgramNca "$tmp\update").FullName
  hactoolnet -k $Keys -t nca --basenca $baseNca $updNca --exefsdir "$game\exefs" --romfsdir "$game\romfs"
} else {
  hactoolnet -k $Keys -t nca $baseNca --exefsdir "$game\exefs" --romfsdir "$game\romfs"
}
if ($LASTEXITCODE -ne 0) { throw "hactoolnet failed ($LASTEXITCODE)" }
Remove-Item -Recurse -Force $tmp

Get-ChildItem "$game\exefs" | Select-Object Name, Length
Write-Host "Done. exefs and romfs are in $game (ignored by git). Next: .\scripts\build.ps1"
