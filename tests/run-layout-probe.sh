#!/usr/bin/env bash
# Test the Lightroom layout in a throw-away darktable: own settings written by the
# real installer, in-memory library, copies of the photos (deleted afterwards).
# WATCH=1 writes crash.txt: where in darktable a crash happened
# PART=panels (default: layout, switch, one click), PART=tools (crop, sliders) mask, brush, linear, range or color
#   tests/run-layout-probe.sh 'G:\My Drive\photos' _DSC9541.ARW _DSC9540.ARW
# Screenshots go to the folder in OUT (default: a new temp folder).
set -euo pipefail
SRC=${1:?folder}; shift
PROBE=${PROBE:-layout}
DT_EXE=${DT_EXE:-'I:\darktable\bin\darktable.exe'}
REPO=$(cd "$(dirname "$0")/.." && pwd)
OUT=${OUT:-$(mktemp -d)}; mkdir -p "$OUT"
cd /mnt/c
WIN_TEMP=$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')
T_WIN="$WIN_TEMP\\dtl-test-layout"; T=$(wslpath "$T_WIN")
USER_CFG=$(wslpath "$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')\\darktable")
rm -rf "$T"; mkdir -p "$T/config/lua/lightroom" "$T/cache" "$T/img"
trap '[ -n "${PID:-}" ] && powershell.exe -NoProfile -Command "Stop-Process -Id $PID -ErrorAction SilentlyContinue"; for _ in $(seq 16); do rm -rf "$T" 2>/dev/null && break; sleep 0.5; done' EXIT
trap 'exit 1' TERM INT
cp "$USER_CFG/data.db" "$T/config/"
python3 - "$T/config/data.db" <<'P'      # two albums, whatever the owner's own list holds
import sqlite3, sys
d = sqlite3.connect(sys.argv[1])
for n in ("Collections|aa test", "Collections|bb test"): d.execute("insert or ignore into tags (name) values (?)", (n,))
d.commit()
P
cp "$USER_CFG/shortcutsrc.defaults" "$T/config/shortcutsrc"
[ -f "$USER_CFG/darktablerc-common" ] && cp "$USER_CFG/darktablerc-common" "$T/config/"   # interface language
printf '%s\n' 'write_sidecar_files=never' 'ui_last/maximized=FALSE' 'ui_last/window_w=2400' 'ui_last/window_h=1500' "lua/probe/part=${PART:-panels}" > "$T/config/darktablerc"
# not "names": those labels are written into the darktable install itself
python3 -B "$REPO/scripts/apply.py" "$T/config" --only lightroom,panel,layout | grep -v '^  lua'
echo "F12=views/darkroom/undo" >> "$T/config/shortcutsrc"
cp "$REPO/tests/probe_$PROBE.lua" "$T/config/lua/lightroom/probe.lua"
for f in "$@"; do cmd.exe /c copy /y "$SRC\\$f" "$T_WIN\\img\\" >/dev/null; done
cat > "$T/shot.ps1" <<'P'
param($id,$out)
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class W { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 public struct R { public int L, T, Rt, B; } }
'@
[W]::SetProcessDPIAware()|Out-Null; $h=(Get-Process -Id $id).MainWindowHandle; $r=New-Object W+R; [W]::GetWindowRect($h,[ref]$r)|Out-Null
$b=New-Object System.Drawing.Bitmap ($r.Rt-$r.L),($r.B-$r.T); $g=[System.Drawing.Graphics]::FromImage($b); $d=$g.GetHdc()
[W]::PrintWindow($h,$d,2)|Out-Null; $g.ReleaseHdc($d); $b.Save($out)
P
cat > "$T/tap.ps1" <<'P'
param($id,[int]$x,[int]$y,[int]$x2,[int]$y2)
Add-Type @'
using System; using System.Runtime.InteropServices;
public class M { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l); }
'@
[M]::SetProcessDPIAware()|Out-Null; $h=(Get-Process -Id $id).MainWindowHandle
# "key N": press F12 N times (undo, in the test copy only)
if($x -eq 99999){ foreach($i in 1..$y){ [M]::PostMessage($h,0x100,[IntPtr]0x7B,[IntPtr]0x00580001)|Out-Null; Start-Sleep -Milliseconds 60; [M]::PostMessage($h,0x101,[IntPtr]0x7B,[IntPtr]0xC0580001L)|Out-Null; Start-Sleep -Milliseconds 340 }; exit }
$l=[IntPtr](([int]$y -shl 16) -bor [int]$x)
if(-not $x2){ $x2=$x; $y2=$y }
$e=[IntPtr](([int]$y2 -shl 16) -bor [int]$x2)
foreach($m in @(@(0x200,0),@(0x200,0),@(0x201,1))){ [M]::PostMessage($h,$m[0],[IntPtr]$m[1],$l)|Out-Null; Start-Sleep -Milliseconds 120 }
if($x2 -ne $x -or $y2 -ne $y){ foreach($i in 1..12){ $p=[IntPtr](([int]($y+($y2-$y)*$i/12) -shl 16) -bor [int]($x+($x2-$x)*$i/12)); [M]::PostMessage($h,0x200,[IntPtr]1,$p)|Out-Null; Start-Sleep -Milliseconds 40 } }
[M]::PostMessage($h,0x202,[IntPtr]0,$e)|Out-Null; Start-Sleep -Milliseconds 120
P
powershell.exe -NoProfile -Command "\$p = (Start-Process -FilePath '$DT_EXE' -PassThru -RedirectStandardError '$T_WIN\err.txt' -RedirectStandardOutput '$T_WIN\out.txt' -ArgumentList @('-d','lua','--configdir','$T_WIN\\config','--cachedir','$T_WIN\\cache','--library',':memory:','--disable-opencl','--luacmd','require(''lightroom/probe'')','$T_WIN\\img')); \$null = \$p.Handle; \$p.Id | Out-File -Encoding ascii '$T_WIN\pid.txt'; \$p.WaitForExit(); '0x{0:x}' -f \$p.ExitCode | Out-File -Encoding ascii '$T_WIN\exit.txt'" >/dev/null 2>&1 </dev/null &
for _ in $(seq 1 40); do [ -s "$T/pid.txt" ] && break; sleep 0.25; done
PID=$(tr -d '\r\n' < "$T/pid.txt")
if [ -n "${WATCH:-}" ]; then   # say where it crashes: see tests/crash-watch.ps1
  cp "$REPO/tests/crash-watch.ps1" "$T/watch.ps1"
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\watch.ps1" "$PID" "$T_WIN\\crash.txt" >/dev/null 2>&1 </dev/null &
fi
i=0
for _ in $(seq 1 110); do
  for f in "$T"/config/shot_*; do
    [ -e "$f" ] || continue
    n=${f##*/shot_}; [ -e "$T/config/done_$n" ] && continue
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\shot.ps1" "$PID" "$T_WIN\\$n.png" || true
    cp "$T/$n.png" "$OUT/" 2>/dev/null || true
    touch "$T/config/done_$n"
  done
  for f in "$T"/config/tap_*; do
    n=${f##*/tap_}; case $n in '*'|*.tmp) continue;; esac; [ -e "$T/config/tapped_$n" ] && continue
    read -r X Y X2 Y2 < "$f" || true
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\tap.ps1" "$PID" "$X" "$Y" $X2 $Y2 || true
    touch "$T/config/tapped_$n"
  done
  grep -q '^DONE' "$T/config/probe.txt" 2>/dev/null && break
  if [ $((++i % 8)) = 0 ] && ! tasklist.exe /FI "PID eq $PID" | grep -qi darktable; then sleep 1; echo "FAIL darktable closed by itself, exit code $(tr -d '\r\n' < "$T/exit.txt" 2>/dev/null)"; break; fi
  if [ $i -ge 40 ] && [ ! -e "$T/config/probe.txt" ]; then
    echo "FAIL darktable hangs at startup"
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\shot.ps1" "$PID" "$T_WIN\\hang.png" && cp "$T/hang.png" "$OUT/" || true
    break
  fi
  sleep 0.5
done
powershell.exe -NoProfile -Command "Stop-Process -Id $PID -ErrorAction SilentlyContinue" || true; sleep 1
[ ! -e "$T/crash.txt" ] || cp "$T/crash.txt" "$OUT/"
cat "$T/out.txt" "$T/err.txt" > "$OUT/darktable.log" 2>/dev/null || true
cat "$T/config/probe.txt" 2>/dev/null || { echo "FAIL no output; end of darktable's log:"; tail -15 "$OUT/darktable.log"; }
echo "screenshots: $OUT"
