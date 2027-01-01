# Picture of a program's window, also when it's behind others: shot.ps1 PROCESS_ID OUT.png
# Lists and menus are windows of their own: OUT-w2.png, ..., their places in OUT-w.txt
param($id,$out)
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices;
public class W { delegate bool P(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 public struct R { public int L, T, Rt, B; }
 public static List<IntPtr> Of(uint id) { var r = new List<IntPtr>(); EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == id && IsWindowVisible(h)) r.Add(h); return true; }, IntPtr.Zero); return r; } }
'@
[W]::SetProcessDPIAware()|Out-Null
function Rect($h){ $r=New-Object W+R; [W]::GetWindowRect($h,[ref]$r)|Out-Null; $r }
function Shot($h,$file){ $r=Rect $h; $b=New-Object System.Drawing.Bitmap ($r.Rt-$r.L),($r.B-$r.T); $g=[System.Drawing.Graphics]::FromImage($b)
  $d=$g.GetHdc(); [W]::PrintWindow($h,$d,2)|Out-Null; $g.ReleaseHdc($d); $b.Save($file) }
$main=(Get-Process -Id $id).MainWindowHandle; Shot $main $out; $m=Rect $main
$n=1
foreach($h in [W]::Of([uint32]$id)){ $r=Rect $h
  if($h -eq $main -or ($r.Rt-$r.L) -lt 20 -or ($r.B-$r.T) -lt 20){ continue }
  $n++; Shot $h ($out.Replace('.png',"-w$n.png"))
  Add-Content ($out.Replace('.png','-w.txt')) "w$n at $($r.L-$m.L),$($r.T-$m.T) size $($r.Rt-$r.L)x$($r.B-$r.T)" }
