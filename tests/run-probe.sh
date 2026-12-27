#!/usr/bin/env bash
# Run lua/lightroom/basic_plus.lua in a throw-away darktable instance and report.
#
#   tests/run-probe.sh 'G:\My Drive\photos\_DSC9540.ARW' [I:\darktable\bin\darktable.exe]
#
# Runs from WSL. Uses %TEMP%\dtl-test (own config dir, own cache, in-memory
# library, OpenCL off), so a darktable you have open is not touched.
# Output: probe.txt and screen.png in %TEMP%\dtl-test, printed at the end.
# Extra darktablerc lines: PROBE_RC=$'key=value\nkey=value' tests/run-probe.sh ...
# (darktablerc-common: PROBE_RC_COMMON, same format)
set -euo pipefail

IMAGE_WIN=${1:?usage: run-probe.sh <windows path of a raw file> [darktable.exe]}
DT_EXE=${2:-'I:\darktable\bin\darktable.exe'}
REPO=$(cd "$(dirname "$0")/.." && pwd)

WIN_TEMP=$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')
T_WIN="$WIN_TEMP\\dtl-test"
T=$(wslpath "$T_WIN")
USER_CFG=$(wslpath "$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')\\darktable")

rm -rf "$T"
mkdir -p "$T/config/lua/lightroom" "$T/cache" "$T/img"
cp "$REPO/lua/lightroom/basic_plus.lua" "$T/config/lua/lightroom/basic_plus.lua"
cp "$REPO/tests/probe_basic_plus.lua" "$T/config/lua/lightroom/probe.lua"
[ -f "$USER_CFG/darktablerc-common" ] && cp "$USER_CFG/darktablerc-common" "$T/config/"
cat > "$T/config/darktablerc" <<'EOF'
plugins/darkroom/workflow=scene-referred (AgX)
plugins/darkroom/histogram/panel_position=right
plugins/darkroom/lightroom_basic_plus/expanded=TRUE
write_sidecar_files=never
ui_last/maximized=FALSE
ui_last/window_x=0
ui_last/window_y=0
ui_last/window_w=3800
ui_last/window_h=2000
EOF
# extra darktablerc lines, e.g. PROBE_RC=$'lua/lightroom_basic_plus/placement=left'
if [ -n "${PROBE_RC:-}" ]; then printf '%s\n' "$PROBE_RC" >> "$T/config/darktablerc"; fi
# extra darktablerc-common lines (5.8 keeps some keys there, e.g. the interface
# language): PROBE_RC_COMMON=$'ui_last/gui_language=en@lightroom'; a key given
# here replaces the copied one
if [ -n "${PROBE_RC_COMMON:-}" ]; then
  while IFS= read -r line; do
    key=${line%%=*}
    sed -i "/^${key//\//\\/}=/d" "$T/config/darktablerc-common" 2>/dev/null
    printf '%s\n' "$line" >> "$T/config/darktablerc-common"
  done <<< "$PROBE_RC_COMMON"
fi

IMG_NAME=$(basename "${IMAGE_WIN//\\//}")
cmd.exe /c copy /y "$IMAGE_WIN" "$T_WIN\\img\\" >/dev/null
[ -f "$T/img/$IMG_NAME" ] || { echo "could not copy $IMAGE_WIN"; exit 1; }

PID=$(powershell.exe -NoProfile -Command "(Start-Process -FilePath '$DT_EXE' -PassThru -ArgumentList @('--configdir','$T_WIN\\config','--cachedir','$T_WIN\\cache','--library',':memory:','--disable-opencl','--luacmd','require(''lightroom/probe'')','$T_WIN\\img\\$IMG_NAME')).Id" | tr -d '\r')
echo "test darktable pid $PID"

for _ in $(seq 1 120); do
  grep -q '^DONE' "$T/config/probe.txt" 2>/dev/null && break
  sleep 3
done

powershell.exe -NoProfile -Command "
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class W { [DllImport(\"user32.dll\")] public static extern bool SetProcessDPIAware();
  [DllImport(\"user32.dll\")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport(\"user32.dll\")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport(\"user32.dll\")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  public struct R { public int L, T, Rt, B; } }
'@
[W]::SetProcessDPIAware() | Out-Null
\$p = Get-Process -Id $PID -ErrorAction SilentlyContinue
if (\$p) {
  \$h = \$p.MainWindowHandle; Start-Sleep 3
  \$r = New-Object W+R; [W]::GetWindowRect(\$h, [ref]\$r) | Out-Null
  \$b = New-Object System.Drawing.Bitmap (\$r.Rt - \$r.L), (\$r.B - \$r.T)
  \$g = [System.Drawing.Graphics]::FromImage(\$b); \$dc = \$g.GetHdc()
  [W]::PrintWindow(\$h, \$dc, 2) | Out-Null; \$g.ReleaseHdc(\$dc)
  \$b.Save('$T_WIN\\screen.png'); 'screenshot saved ' + \$b.Width + 'x' + \$b.Height
  Stop-Process -Id $PID
}" | tr -d '\r'

echo "---- probe.txt"
cat "$T/config/probe.txt" 2>/dev/null || echo "(no probe output)"
echo "---- screenshot: $T/screen.png"
