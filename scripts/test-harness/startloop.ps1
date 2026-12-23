param([int]$N=20, [string]$Extra="")
$b = "D:\pikmin-4\pikmin4-recomp\build"; $out = "$b\run20\startloop"; New-Item -ItemType Directory -Force $out | Out-Null
if (Get-Process Pikmin4 -ErrorAction SilentlyContinue) { "GAME RUNNING - skipped"; return }
$sv = "$out\save-before"; Remove-Item -Recurse -Force $sv -ErrorAction SilentlyContinue; Copy-Item -Recurse "$b\Pikmin4_data\save" $sv
$ini = (Get-Content "$b\Pikmin4.ini.bak") + $(if ($Extra) { $Extra -split ";" } else { @() })
$env:SNX_LOG_KEEP = "0"; if ($env:LOOP_PROF) { $env:SWR_PROF_GPU = "1" }
$hangs = 0; $early = 0
for ($i = 1; $i -le $N; $i++) {
  if (Get-Process Pikmin4 -ErrorAction SilentlyContinue | ? { $_.Id -ne $p.Id }) { "GAME STARTED BY SOMEONE ELSE - stopping"; break }
  $ini | Set-Content "$b\Pikmin4.ini" -Encoding ascii
  $p = Start-Process -FilePath "$b\Pikmin4.exe" -WorkingDirectory $b -PassThru
  $t0 = Get-Date; $hang = $false
  while (((Get-Date) - $t0).TotalSeconds -lt 16 -and -not $p.HasExited) { Start-Sleep 1 }
  $log = Get-Content "$b\Pikmin4.log" -ErrorAction SilentlyContinue
  if (($log | Select-String 'without a new image \(frames=0' -Quiet)) { $hang = $true; while (((Get-Date) - $t0).TotalSeconds -lt 30 -and -not $p.HasExited) { Start-Sleep 1 } }
  $exited = $p.HasExited
  if (-not $exited) { Stop-Process -Id $p.Id -Force; $p.WaitForExit(5000) | Out-Null }
  if ($hang -or $exited) { Copy-Item "$b\Pikmin4.log" "$out\run$i.log" -Force }
  if ($hang) { $hangs++ }; if ($exited) { $early++ }
  "run $i : hang=$hang exited_early=$exited"
  Copy-Item "$b\Pikmin4.ini.bak" "$b\Pikmin4.ini" -Force
  Remove-Item -Recurse -Force "$b\Pikmin4_data\save"; Copy-Item -Recurse $sv "$b\Pikmin4_data\save"
  Start-Sleep 2
}
Remove-Item Env:SNX_LOG_KEEP; Remove-Item Env:SWR_PROF_GPU -ErrorAction SilentlyContinue
"done: $hangs hangs, $early early exits out of $i"
if (Compare-Object (Get-ChildItem -Recurse "$b\Pikmin4_data\save" | Get-FileHash | % Hash) (Get-ChildItem -Recurse "$b\run27\save-copy" | Get-FileHash | % Hash)) { "SAVE DIFFERS" } else { "save = the maintainer's" }
if ((Get-FileHash "$b\Pikmin4.ini").Hash -eq (Get-FileHash "$b\run27\Pikmin4.ini").Hash) { "ini = the maintainer's" } else { "INI DIFFERS" }
