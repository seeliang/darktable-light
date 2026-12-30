#!/usr/bin/env bash
# Test a lighttable panel in a throw-away darktable (own config, own cache,
# in-memory library, copies of 3 photos). PROBE=collections (default) exports a
# collection of 2; PROBE=deleted moves, restores and really deletes the copies.
#   tests/run-panel-probe.sh 'G:\My Drive\photos' _DSC9541.ARW _DSC9540.ARW _DSC9539.ARW
set -euo pipefail
PROBE=${PROBE:-collections}
SRC=${1:?folder}; shift
DT_EXE='I:\darktable\bin\darktable.exe'
REPO=$(cd "$(dirname "$0")/.." && pwd)
cd /mnt/c
WIN_TEMP=$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')
T_WIN="$WIN_TEMP\\dtl-test-$PROBE"; T=$(wslpath "$T_WIN")
rm -rf "$T"; mkdir -p "$T/config/lua/lightroom" "$T/cache" "$T/img"
cp "$REPO/lua/lightroom/$PROBE.lua" "$T/config/lua/lightroom/"
cp "$REPO/tests/${PROBE_FILE:-probe_$PROBE.lua}" "$T/config/lua/lightroom/probe.lua"
printf '%s\n' 'plugins/darkroom/workflow=scene-referred (AgX)' 'write_sidecar_files=never' \
  'plugins/lighttable/lightroom_'$PROBE'/expanded=TRUE' 'ask_before_delete=false' 'ui_last/maximized=FALSE' \
  'ui_last/window_w=2400' 'ui_last/window_h=1500' > "$T/config/darktablerc"
if [ -n "${PROBE_RC:-}" ]; then printf '%s\n' "$PROBE_RC" >> "$T/config/darktablerc"; fi
for f in "$@"; do cmd.exe /c copy /y "$SRC\\$f" "$T_WIN\\img\\" >/dev/null || { echo "could not copy $f"; exit 1; }; done
# key bindings, written by the installer's own code on darktable's defaults
USER_CFG=$(wslpath "$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')\\darktable")
cp "$USER_CFG/shortcutsrc.defaults" "$T/config/shortcutsrc"
python3 -B -c "import sys, pathlib; sys.path.insert(0, '$REPO/scripts'); import apply; apply.apply_shortcuts(pathlib.Path('$T/config'))"
PID=$(powershell.exe -NoProfile -Command "(Start-Process -FilePath '$DT_EXE' -PassThru -ArgumentList @('--configdir','$T_WIN\\config','--cachedir','$T_WIN\\cache','--library',':memory:','--disable-opencl','--luacmd','require(''lightroom/probe'')','$T_WIN\\img')).Id" | tr -d '\r')
echo "test darktable pid $PID"
for _ in $(seq 1 90); do grep -q '^DONE' "$T/config/probe.txt" 2>/dev/null && break; sleep 1; done
powershell.exe -NoProfile -Command "
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class W { [DllImport(\"user32.dll\")] public static extern bool SetProcessDPIAware();
  [DllImport(\"user32.dll\")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport(\"user32.dll\")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  public struct R { public int L, T, Rt, B; } }
'@
[W]::SetProcessDPIAware() | Out-Null
\$p = Get-Process -Id $PID -ErrorAction SilentlyContinue
if (\$p) { \$h = \$p.MainWindowHandle; \$r = New-Object W+R; [W]::GetWindowRect(\$h, [ref]\$r) | Out-Null
  \$b = New-Object System.Drawing.Bitmap (\$r.Rt - \$r.L), (\$r.B - \$r.T)
  \$g = [System.Drawing.Graphics]::FromImage(\$b); \$dc = \$g.GetHdc()
  [W]::PrintWindow(\$h, \$dc, 2) | Out-Null; \$g.ReleaseHdc(\$dc); \$b.Save('$T_WIN\\screen.png')
  Stop-Process -Id $PID }" | tr -d '\r'
cat "$T/config/probe.txt" || true
echo "files left:"; find "$T/img" -type f -printf '%f %s\n'
echo "screenshot: $T/screen.png"
