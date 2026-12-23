param([string]$Extra="", [int]$Total=180, [string]$Tag="g", [switch]$Fps30, [switch]$NoBuild, [switch]$Early, [int]$EarlyLevel=1)
$S=$PSScriptRoot; $t0 = Get-Date
Set-Location D:\pikmin-4\pikmin4-recomp
if (-not $NoBuild) { .\scripts\build-runtime.ps1 -Python python -Cc C:\WinLibs\mingw64\bin\gcc.exe -Force 2>&1 | Select-String ' error' | Select -First 5; Copy-Item external\SwitchRECOMP\bin\runtime_win64_win32.exe build\Pikmin4.exe -Force }
$sv="build\run20\save-before-$Tag"; Remove-Item -Recurse -Force $sv -ErrorAction SilentlyContinue; Copy-Item -Recurse build\Pikmin4_data\save $sv
if ($env:FLICK_SAVE) { Remove-Item -Recurse -Force build\Pikmin4_data\save; Copy-Item -Recurse $env:FLICK_SAVE build\Pikmin4_data\save }
Copy-Item build\Pikmin4.ini.bak build\Pikmin4.ini -Force
$ini = (Get-Content build\Pikmin4.ini) -replace '^profile=0','profile=2'
if (-not $Fps30) { $ini = $ini -replace '^game_fps=30','game_fps=60' }
if ($Early) { $ini += "early_frame_signal=$EarlyLevel" }
$ini + 'frame_stats=1' + $(if ($Extra) { $Extra -split ";" } else { @() }) | Set-Content build\Pikmin4.ini -Encoding ascii
$env:SNX_LOG_KEEP="0"; $env:SWR_PROF_GPU="1"
try { & "$S\drive3.ps1" -Total $Total 2>&1 | Select -Last 1 }
finally {
  # Always restore the maintainer's ini and save, also when the run ends early or is interrupted.
  Remove-Item Env:SWR_PROF_GPU -ErrorAction SilentlyContinue
  Get-Process Pikmin4 -ErrorAction SilentlyContinue | Where-Object { $_.StartTime -gt $t0 } | Stop-Process -Force
  Start-Sleep 1
  Copy-Item build\Pikmin4.ini.bak build\Pikmin4.ini -Force
  Remove-Item -Recurse -Force build\Pikmin4_data\save; Copy-Item -Recurse $sv build\Pikmin4_data\save
}
Copy-Item build\Pikmin4.log "build\run20\$Tag.log"; Copy-Item build\profile.txt "build\run20\$Tag.prof.txt"
Select-String -Path build\Pikmin4.log -Pattern 'diag: GPU thread|frame stats' | ? { $_.Line -match '^\[ *1[2-9]\d\.' } | % { $_.Line -replace '^.*(diag|frame stats): ','' }

Get-ChildItem build\captures\*.ppm | Sort LastWriteTime | Select -Last 1 | % { python -I "$S\ppm2png.py" $_.FullName "build\run20\$Tag.png" | Out-Null }
