# Mouse or keyboard input for one window only; the real mouse doesn't move.
#   tap.ps1 PROCESS_ID X Y [X2 Y2]     click, or drag to X2,Y2
#   tap.ps1 PROCESS_ID on X Y          click on something that only reacts while the mouse is
#                                      over it, such as a photo in Compare. darktable looks at
#                                      the real mouse then, so its window moves there, in front
#                                      of the others, and back
#   tap.ps1 PROCESS_ID rest X Y        the same, but the mouse rests there before the click. For a
#                                      spot or a mask's outline: it's chosen while the mouse moves
#   tap.ps1 PROCESS_ID double X Y      the same as "on", with a double click
#   tap.ps1 PROCESS_ID hover X Y       leave the mouse there, for a picture. Afterwards: tap.ps1 PROCESS_ID back
#   tap.ps1 PROCESS_ID pull X Y DX     a drag to the right by DX, as a real mouse does it: the window slides under it
#   tap.ps1 PROCESS_ID wheel X Y N     turn the mouse wheel over X,Y: N steps up, or down if it's negative.
#                                      The window moves under the mouse, as with "on"
#   tap.ps1 PROCESS_ID key CODE [N]    press a key N times (Windows key code, e.g. 0x7B = F12)
#   tap.ps1 PROCESS_ID keys CODE:MS,CODE:MS...    press these keys, each followed by a pause
# A test can't press keys together with Ctrl, Shift or Alt.
param($id,$x,$y,$x2,$y2)
Add-Type @'
using System; using System.Runtime.InteropServices;
public class M { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint c, uint t);
 public struct P { public int X, Y; }
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out P p);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P p);
 public struct R { public int L, T, Rt, B; }
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
 public static void Send(IntPtr h, IntPtr at, params uint[] all) { foreach (uint m in all) PostMessage(h, m, (IntPtr)(m == 0x201 ? 1 : 0), at); } }
'@
[M]::SetProcessDPIAware()|Out-Null; $h=(Get-Process -Id $id).MainWindowHandle
if($x -eq 'key'){ $code=[int]$y; $times=if($x2){[int]$x2}else{1}; $scan=[long][M]::MapVirtualKey($code,0)
  foreach($i in 1..$times){ [M]::PostMessage($h,0x100,[IntPtr]$code,[IntPtr](1 -bor ($scan -shl 16)))|Out-Null; Start-Sleep -Milliseconds 60
    [M]::PostMessage($h,0x101,[IntPtr]$code,[IntPtr](0xC0000001L -bor ($scan -shl 16)))|Out-Null; Start-Sleep -Milliseconds 240 }
  exit }
if($x -eq 'keys'){ foreach($one in $y -split ','){ $code,$ms=$one -split ':' | ForEach-Object { [int]$_ }; $scan=[long][M]::MapVirtualKey($code,0)
    [M]::PostMessage($h,0x100,[IntPtr]$code,[IntPtr](1 -bor ($scan -shl 16)))|Out-Null; Start-Sleep -Milliseconds 30
    [M]::PostMessage($h,0x101,[IntPtr]$code,[IntPtr](0xC0000001L -bor ($scan -shl 16)))|Out-Null; Start-Sleep -Milliseconds $ms }
  exit }
function At($x,$y){ [IntPtr](($y -shl 16) -bor $x) }
$place=Join-Path $PSScriptRoot 'hover.txt'
if($x -eq 'back'){ $l,$t=(Get-Content $place) -split ' ' | ForEach-Object { [int]$_ }; [M]::SetWindowPos($h,[IntPtr](-2),$l,$t,0,0,0x11)|Out-Null; Start-Sleep -Milliseconds 200; exit }
if($x -eq 'pull'){ $x=[int]$y; $y=[int]$x2; $dx=[int]$y2; $r=New-Object M+R; $c=New-Object M+P; $p=New-Object M+P; $p.X=$x; $p.Y=$y
  [M]::GetWindowRect($h,[ref]$r)|Out-Null; [M]::ClientToScreen($h,[ref]$p)|Out-Null; [M]::GetCursorPos([ref]$c)|Out-Null; $l=$r.L+$c.X-$p.X; $t=$r.T+$c.Y-$p.Y
  [M]::SetWindowPos($h,[IntPtr](-1),$l,$t,0,0,0x11)|Out-Null; Start-Sleep -Milliseconds 300; [M]::Send($h,(At $x $y),@(0x2A3,0x200,0x200,0x201)); Start-Sleep -Milliseconds 100
  foreach($i in 1..10){ $m=[int]($dx*$i/10); [M]::SetWindowPos($h,[IntPtr](-1),$l-$m,$t,0,0,0x11)|Out-Null; [M]::PostMessage($h,0x200,[IntPtr]1,(At ($x+$m) $y))|Out-Null; Start-Sleep -Milliseconds 40 }
  [M]::Send($h,(At ($x+$dx) $y),@(0x202)); Start-Sleep -Milliseconds 200; [M]::SetWindowPos($h,[IntPtr](-2),$r.L,$r.T,0,0,0x11)|Out-Null; Start-Sleep -Milliseconds 200; exit }
if($x -eq 'hover'){ $x=[int]$y; $y=[int]$x2; $r=New-Object M+R; $c=New-Object M+P; $p=New-Object M+P; $p.X=$x; $p.Y=$y
  [M]::GetWindowRect($h,[ref]$r)|Out-Null; [M]::ClientToScreen($h,[ref]$p)|Out-Null; [M]::GetCursorPos([ref]$c)|Out-Null; "$($r.L) $($r.T)" | Set-Content $place
  [M]::SetWindowPos($h,[IntPtr](-1),$r.L+$c.X-$p.X,$r.T+$c.Y-$p.Y,0,0,0x11)|Out-Null; Start-Sleep -Milliseconds 300
  foreach($i in 1..3){ [M]::Send($h,(At $x $y),@(0x2A3,0x200)); Start-Sleep -Milliseconds 100 }; exit }
if($x -in 'on','rest','double','wheel'){ $wheel=$x -eq 'wheel'; $rest=$x -eq 'rest'; $double=$x -eq 'double'; $x=[int]$y; $y=[int]$x2
  $r=New-Object M+R; $c=New-Object M+P; $p=New-Object M+P; $p.X=$x; $p.Y=$y
  [M]::GetWindowRect($h,[ref]$r)|Out-Null; [M]::ClientToScreen($h,[ref]$p)|Out-Null; [M]::GetCursorPos([ref]$c)|Out-Null
  [M]::SetWindowPos($h,[IntPtr](-1),$r.L+$c.X-$p.X,$r.T+$c.Y-$p.Y,0,0,0x11)|Out-Null; Start-Sleep -Milliseconds 300
  foreach($i in 1..3){ [M]::Send($h,(At $x $y),@(0x2A3,0x200)); Start-Sleep -Milliseconds 80 }      # leave, enter: lets go of the last click
  if($wheel){ $n=[int]$y2; $turn=[IntPtr]([long]([math]::Sign($n)*120) -shl 16)
    foreach($i in 1..[math]::Abs($n)){ [M]::PostMessage($h,0x20A,$turn,(At $c.X $c.Y))|Out-Null; Start-Sleep -Milliseconds 400 } }
  elseif($rest){ foreach($m in 0x200,0x200,0x201,0x202){ [M]::Send($h,(At $x $y),@($m)); Start-Sleep -Milliseconds 150 } }
  elseif($double){ foreach($m in 0x200,0x201,0x202,0x201,0x202){ [M]::Send($h,(At $x $y),@($m)); Start-Sleep -Milliseconds 40 } }
  else { [M]::Send($h,(At $x $y),@(0x2A3,0x200,0x201,0x202)); Start-Sleep -Milliseconds 300 }
  [M]::SetWindowPos($h,[IntPtr](-2),$r.L,$r.T,0,0,0x11)|Out-Null; Start-Sleep -Milliseconds 200; exit }
$x=[int]$x; $y=[int]$y
if($x2){ $x2=[int]$x2; $y2=[int]$y2 } else { $x2=$x; $y2=$y }
foreach($m in @(@(0x200,0),@(0x200,0),@(0x201,1))){ [M]::PostMessage($h,$m[0],[IntPtr]$m[1],(At $x $y))|Out-Null; Start-Sleep -Milliseconds 120 }
if($x2 -ne $x -or $y2 -ne $y){ foreach($i in 1..12){ [M]::PostMessage($h,0x200,[IntPtr]1,(At ([int]($x+($x2-$x)*$i/12)) ([int]($y+($y2-$y)*$i/12))))|Out-Null; Start-Sleep -Milliseconds 40 } }
[M]::PostMessage($h,0x202,[IntPtr]0,(At $x2 $y2))|Out-Null; Start-Sleep -Milliseconds 120
