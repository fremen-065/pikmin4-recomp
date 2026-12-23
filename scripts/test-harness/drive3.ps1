param([int]$Total = 300)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W {
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
}
"@
$p = Start-Process -FilePath "D:\pikmin-4\pikmin4-recomp\build\Pikmin4.exe" -WorkingDirectory "D:\pikmin-4\pikmin4-recomp\build" -PassThru
$t0 = Get-Date
function Focus { $p.Refresh(); $h = $p.MainWindowHandle; [W]::keybd_event(0x12,0,0,[UIntPtr]::Zero); [W]::SetForegroundWindow($h) | Out-Null; [W]::keybd_event(0x12,0,2,[UIntPtr]::Zero); Start-Sleep -Milliseconds 300; return $h }
function Key($vk) { $h = Focus; [W]::PostMessage($h,0x100,[IntPtr]$vk,[IntPtr]0) | Out-Null; Start-Sleep -Milliseconds 120; [W]::PostMessage($h,0x101,[IntPtr]$vk,[IntPtr]0) | Out-Null; Start-Sleep -Milliseconds 400 }
function Down($vk) { $h = Focus; [W]::PostMessage($h,0x100,[IntPtr]$vk,[IntPtr]0) | Out-Null }
function Up($vk) { $h = $p.MainWindowHandle; [W]::PostMessage($h,0x101,[IntPtr]$vk,[IntPtr]0) | Out-Null }
function Hold($vk, $s) { Down $vk; Start-Sleep -Milliseconds ([int]($s*1000)); Up $vk; Start-Sleep -Milliseconds 200 }
Start-Sleep 55
Key 0x28; Key 0x20
for ($i=0; $i -lt 5; $i++) { Start-Sleep 10; if ($i -ge 2) { Key 0x20 } }
# to ~130 s: the save loads into a dialogue in the field; Space through it
while (((Get-Date)-$t0).TotalSeconds -lt 132 -and -not $p.HasExited) { Start-Sleep 2 }
$talk = if ($env:DRIVE_TALK) { [int]$env:DRIVE_TALK } else { 40 }
for ($i=0; $i -lt $talk; $i++) { Key 0x20; Start-Sleep -Milliseconds 600 }
"walk from $([int]((Get-Date)-$t0).TotalSeconds) s"
$n = 0
if ($env:DRIVE_STILL) { $shot=0; # DRIVE_THROW=1: squad test, throw Pikmin (A = Space) around while walking, whistle them back (B = Z), F3 each lap
if ($env:DRIVE_THROW) { while (((Get-Date)-$t0).TotalSeconds -lt $Total -and -not $p.HasExited) {
  Hold 0x57 1.5; for ($k=0; $k -lt 6; $k++) { Key 0x20 }; Hold 0x41 1; for ($k=0; $k -lt 4; $k++) { Key 0x20 }
  Hold 0x5A 1.2; Hold 0x53 1.5; for ($k=0; $k -lt 6; $k++) { Key 0x20 }; Hold 0x44 1; Hold 0x5A 1.2
  $n++; Key 0x72 } }
while (((Get-Date)-$t0).TotalSeconds -lt $Total -and -not $p.HasExited) { Start-Sleep 5; if (-not $shot -and ((Get-Date)-$t0).TotalSeconds -gt $Total-20) { $shot=1; Key 0x72 } } }
# DRIVE_THROW=1: squad test, throw Pikmin (A = Space) around while walking, whistle them back (B = Z), F3 each lap
if ($env:DRIVE_THROW) { while (((Get-Date)-$t0).TotalSeconds -lt $Total -and -not $p.HasExited) {
  Hold 0x57 1.5; for ($k=0; $k -lt 6; $k++) { Key 0x20 }; Hold 0x41 1; for ($k=0; $k -lt 4; $k++) { Key 0x20 }
  Hold 0x5A 1.2; Hold 0x53 1.5; for ($k=0; $k -lt 6; $k++) { Key 0x20 }; Hold 0x44 1; Hold 0x5A 1.2
  $n++; Key 0x72 } }
while (((Get-Date)-$t0).TotalSeconds -lt $Total -and -not $p.HasExited) {
  Hold 0x57 3.5; Hold 0x41 2; Down 0x4A; Hold 0x57 3; Up 0x4A; Hold 0x53 3; Hold 0x44 2; Down 0x4C; Hold 0x57 2.5; Up 0x4C
  $n++; if ($n % 1 -eq 0) { Key 0x72 }
}
"exited=$($p.HasExited) elapsed=$([int]((Get-Date)-$t0).TotalSeconds)"
if (-not $p.HasExited) { Stop-Process -Id $p.Id }
