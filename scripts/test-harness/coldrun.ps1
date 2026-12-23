param([string]$Tag="ngcold", [int]$Total=330, [string]$Extra="")
$b = "D:\pikmin-4\pikmin4-recomp\build"; $sc = "$b\vulkan_native\shader_cache"; $keep = "$b\vulkan_native\shader_cache.keep-20261222"
if (Get-Process Pikmin4 -ErrorAction SilentlyContinue) { "GAME RUNNING - skipped"; return }
if (Test-Path $keep) { "the kept cache folder already exists - stopping"; return }
Rename-Item $sc $keep
try { & "$PSScriptRoot\newgame.ps1" -Total $Total -Tag $Tag -Extra $Extra }
finally { if (Test-Path $sc) { Remove-Item -Recurse -Force $sc }; Rename-Item $keep $sc; "shader cache restored: $((Get-ChildItem $sc | Measure-Object Length -Sum).Sum/1MB) MB" }
