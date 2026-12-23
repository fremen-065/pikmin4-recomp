param([int]$Total=900, [string]$Tag="ng", [string]$Extra="", [int]$WatchMs=1000)
$b = "D:\pikmin-4\pikmin4-recomp\build"; $out = "$b\run20\$Tag"
if (Get-Process Pikmin4 -ErrorAction SilentlyContinue) { "GAME RUNNING - skipped"; return }
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W3 { [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l); }
"@
Remove-Item -Recurse -Force $out -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $out | Out-Null
$sv = "$out\save-before"; Copy-Item -Recurse "$b\Pikmin4_data\save" $sv
Remove-Item -Recurse -Force "$b\captures\watch" -ErrorAction SilentlyContinue
try {
  Remove-Item -Recurse -Force "$b\Pikmin4_data\save"; New-Item -ItemType Directory "$b\Pikmin4_data\save" | Out-Null
  (Get-Content "$b\Pikmin4.ini.bak") + $(if ($Extra) { $Extra -split ";" } else { @() }) | Set-Content "$b\Pikmin4.ini" -Encoding ascii
  $env:SNX_LOG_KEEP = "0"; $env:SNX_WATCH = "$WatchMs"; $env:SNX_SHOT_STEP = "4"
  $p = Start-Process -FilePath "$b\Pikmin4.exe" -WorkingDirectory $b -PassThru
  $t0 = Get-Date; $k = 0
  function Key($vk) { $p.Refresh(); $h = $p.MainWindowHandle; [W3]::PostMessage($h,0x100,[IntPtr]$vk,[IntPtr]0) | Out-Null; Start-Sleep -Milliseconds 120; [W3]::PostMessage($h,0x101,[IntPtr]$vk,[IntPtr]0) | Out-Null }
  Start-Sleep 20
  while (((Get-Date) - $t0).TotalSeconds -lt $Total -and -not $p.HasExited) {
    $k++; if ($k % 6 -eq 0) { Key 0x0D } else { Key 0x20 }; Start-Sleep -Milliseconds 700
  }
  "exited=$($p.HasExited) elapsed=$([int]((Get-Date)-$t0).TotalSeconds)"
  if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; $p.WaitForExit(5000) | Out-Null }
} finally {
  Remove-Item Env:SNX_LOG_KEEP, Env:SNX_WATCH, Env:SNX_SHOT_STEP -ErrorAction SilentlyContinue
  Copy-Item "$b\Pikmin4.ini.bak" "$b\Pikmin4.ini" -Force
  Remove-Item -Recurse -Force "$b\Pikmin4_data\save"; Copy-Item -Recurse $sv "$b\Pikmin4_data\save"
}
Copy-Item "$b\Pikmin4.log" "$out\run.log"
Move-Item "$b\captures\watch" "$out\watch"
"shots: $((Get-ChildItem $out\watch).Count)"
if (Compare-Object (Get-ChildItem -Recurse "$b\Pikmin4_data\save" | Get-FileHash | % Hash) (Get-ChildItem -Recurse "$b\run27\save-copy" | Get-FileHash | % Hash)) { "SAVE DIFFERS" } else { "save = the maintainer's" }
if ((Get-FileHash "$b\Pikmin4.ini").Hash -eq (Get-FileHash "$b\run27\Pikmin4.ini").Hash) { "ini = the maintainer's" } else { "INI DIFFERS" }
