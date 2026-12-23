param([string]$Tag="fl", [int]$Total=330, [string]$Extra="", [string]$Watch="0")
$b = "D:\pikmin-4\pikmin4-recomp\build"
if (Get-Process Pikmin4 -ErrorAction SilentlyContinue) { "GAME RUNNING - skipped"; return }
Remove-Item -Recurse -Force "$b\captures\watch" -ErrorAction SilentlyContinue
$env:SNX_WATCH = $Watch; $env:SNX_SHOT_STEP = "4"; $env:DRIVE_TALK = "120"
try { & "$PSScriptRoot\gprof4.ps1" -NoBuild -Total $Total -Tag $Tag -Extra "profile=0;$Extra" | Out-Null }
finally { Remove-Item Env:SNX_WATCH, Env:SNX_SHOT_STEP, Env:DRIVE_TALK -ErrorAction SilentlyContinue }
Remove-Item -Recurse -Force "$b\run20\$Tag.watch" -ErrorAction SilentlyContinue
Move-Item "$b\captures\watch" "$b\run20\$Tag.watch"
"$Tag shots: $((Get-ChildItem "$b\run20\$Tag.watch").Count)"
if (Compare-Object (Get-ChildItem -Recurse "$b\Pikmin4_data\save" | Get-FileHash | % Hash) (Get-ChildItem -Recurse "$b\run27\save-copy" | Get-FileHash | % Hash)) { "SAVE DIFFERS" } else { "save = the maintainer's" }
if ((Get-FileHash "$b\Pikmin4.ini").Hash -eq (Get-FileHash "$b\run27\Pikmin4.ini").Hash) { "ini = the maintainer's" } else { "INI DIFFERS" }
