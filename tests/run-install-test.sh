#!/usr/bin/env bash
# Test install.cmd and undo.cmd as a new user would run them: a copy of this folder on a
# Windows drive (with a space in its name), brand-new darktable settings, and no Python.
# Uses %TEMP%\dtl-test-install and deletes it afterwards. Your own settings aren't touched.
#   OUT=folder tests/run-install-test.sh [picture (WSL path)]     screenshots go to OUT
# The Lightroom names are left out: they are written into the darktable program folder.
set -uo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); PIC=${1:-}
OUT=${OUT:-$(mktemp -d)}; mkdir -p "$OUT"
DT_EXE=$(cd "$REPO/scripts" && python3 -B -c 'import apply; print(apply.find_darktable()[0])')/bin/darktable.exe
cd /mnt/c
T_WIN="$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')\\dtl-test-install"; T=$(wslpath "$T_WIN")
DT_WIN=$(wslpath -w "$DT_EXE"); PID=
stop() { [ -n "$PID" ] && powershell.exe -NoProfile -Command "Stop-Process -Id $PID -ErrorAction SilentlyContinue"; PID=; sleep 1; }
trap 'stop; for _ in $(seq 16); do rm -rf "$T" 2>/dev/null && break; sleep 0.5; done' EXIT
trap 'exit 1' TERM INT
rm -rf "$T"; mkdir -p "$T/my repo" "$T/img" "$T/cache"
(cd "$REPO" && tar c --exclude=.git --exclude=.python --exclude=.lavish .) | tar x -C "$T/my repo"
[ -z "$PIC" ] || cp "$PIC" "$T/img/"
ok() { if [ "$1" = 0 ]; then echo "PASS  $2"; else echo "FAIL  $2"; fi; }
start() {
  rm -f "$T/pid.txt"
  powershell.exe -NoProfile -Command "(Start-Process '$DT_WIN' -PassThru -ArgumentList @('-d','lua','--configdir','$T_WIN\\config','--cachedir','$T_WIN\\cache','--library',':memory:','--disable-opencl',$1'$T_WIN\\img') -RedirectStandardOutput '$T_WIN\\out.txt' -RedirectStandardError '$T_WIN\\err.txt').Id | Out-File -Encoding ascii '$T_WIN\\pid.txt'" >/dev/null 2>&1 </dev/null &
  for _ in $(seq 40); do [ -s "$T/pid.txt" ] && break; sleep 0.25; done
  PID=$(tr -d '\r\n' < "$T/pid.txt")
}
close() {   # darktable quits by itself (Lua, below) and saves its settings
  touch "$T/config/quit"
  for _ in $(seq 40); do tasklist.exe /FI "PID eq $PID" | grep -qi darktable || { PID=; rm -f "$T/config/quit"; return; }; sleep 0.5; done
  echo "FAIL  darktable didn't quit"; stop
}
setup() { (cd "$T/my repo" && DTL_NO_PAUSE=1 WSLENV=DTL_NO_PAUSE cmd.exe /c "$1" -Yes -Config "$T_WIN\\config" -Only lightroom,plugins,panel,layout 2>&1 | tr -d '\r'; exit "${PIPESTATUS[0]}"); }
snap() { mkdir -p "$1"; for f in darktablerc darktablerc-common shortcutsrc user.css; do [ -e "$T/config/$f" ] && sort "$T/config/$f" > "$1/$f"; done; python3 - "$T/config/data.db" > "$1/presets" <<'P'
import shutil, sqlite3, sys, tempfile
with tempfile.NamedTemporaryFile() as t:
    shutil.copy(sys.argv[1], t.name)
    for r in sqlite3.connect(t.name).execute("select operation, name from presets where writeprotect=0 order by 1, 2"): print(*r)
P
}

cat > "$T/quit.lua" <<'P'
local dt = require "darktable"
dt.control.dispatch(function()
  while true do
    dt.control.sleep(300)
    local f = io.open(dt.configuration.config_dir .. "/quit", "r")
    if f then f:close() os.remove(dt.configuration.config_dir .. "/quit") dt.gui.action("global/quit", 0, "", "activate", 1) return end
  end
end)
P
QUIT="dofile([[$T_WIN\\quit.lua]])"
mkdir "$T/config"; setup install.cmd > "$T/early.txt"; [ $? != 0 ]; ok $? "before darktable's first start it stops: $(grep -i 'start darktable' "$T/early.txt")"
echo 'ui/show_welcome_screen=FALSE' > "$T/config/darktablerc"   # its first-start questions would wait for a click
start "'--luacmd','$QUIT',"; sleep 12
setup install.cmd > "$T/open.txt"; [ $? != 0 ] && grep -q "darktable is open" "$T/open.txt"; ok $? "refuses while darktable is open"
close; snap "$T/before"
setup install.cmd; ok $? "install.cmd"
[ -x "$T/my repo/.python/python.exe" ] && echo "      (used the downloaded Python)" || echo "      (used the Python on this computer)"
grep -q "^cldevice.*gfx1200\|headroom: 600" "$T/config/darktablerc"; [ $? != 0 ]; ok $? "no settings of one graphics card"
setup install.cmd > /dev/null; ok $? "a second install"
cat > "$T/config/lua/lightroom/probe.lua" <<'P'
local dt = require "darktable"
local dir = dt.configuration.config_dir
local function mark(n) local f = io.open(dir .. "/" .. n, "w") f:close() end
dt.control.dispatch(function()
  dt.control.sleep(7000)
  local libs = {}
  for _, n in ipairs({ "lightroom_basic_plus", "lightroom_collections", "lightroom_deleted", "lightroom_layout" }) do
    libs[#libs + 1] = n .. "=" .. tostring(pcall(function() return dt.gui.libs[n].visible end))
  end
  local f = io.open(dir .. "/libs.txt", "w") f:write(table.concat(libs, " ")) f:close()
  mark("shot_library") dt.control.sleep(5000)
  if dt.database[1] then
    dt.gui.views.darkroom.display_image(dt.database[1])
    dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(6000)
    mark("shot_edit") dt.control.sleep(4000)
  end
  mark("finished")
end)
return {}
P
sed -n "/^cat > \"\$T\/shot.ps1\"/,/^P\$/p" "$REPO/tests/run-layout-probe.sh" | sed '1d;$d' > "$T/shot.ps1"
[ -z "$PIC" ] || {   # for screenshots: a big window, and Lightroom's names if they are installed
  sed -i '/^ui_last\/window_\|^ui_last\/maximized/d' "$T/config/darktablerc"
  printf '%s\n' 'ui_last/maximized=FALSE' 'ui_last/window_w=2400' 'ui_last/window_h=1500' >> "$T/config/darktablerc"
  sed -i '/^ui_last\/gui_language/d' "$T/config/darktablerc-common"
  [ ! -d "$(dirname "$DT_EXE")/../share/locale/en@lightroom" ] || echo 'ui_last/gui_language=en@lightroom' >> "$T/config/darktablerc-common"
}
start "'--luacmd','$QUIT;require(''lightroom/probe'')',"
for _ in $(seq 90); do
  for n in library edit; do
    [ -e "$T/config/shot_$n" ] && [ ! -e "$OUT/new-$n.png" ] && { powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\shot.ps1" "$PID" "$T_WIN\\$n.png"; cp "$T/$n.png" "$OUT/new-$n.png"; }
  done
  [ -e "$T/config/finished" ] && break; sleep 0.5
done
grep -o "lightroom_[a-z_]*=true" "$T/config/libs.txt" 2>/dev/null | wc -l | grep -qx 4; ok $? "all four panels load: $(cat "$T/config/libs.txt" 2>/dev/null)"
close; rm -f "$T"/config/{shot_*,finished,libs.txt,lua/lightroom/probe.lua}
cp "$T/config/darktable-light.json" "$T/before/record.json"
setup undo.cmd; ok $? "undo.cmd"
snap "$T/after"
grep -oE "^(\+|~).*" "$REPO/config/shortcuts-lightroom.txt" | cut -c2- | grep -Fxf - "$T/config/shortcutsrc" > "$T/left.txt"; diff -q "$T/before/presets" "$T/after/presets" >/dev/null; ok $? "the user's presets are as before"
python3 - "$T/before" "$T/after" "$REPO" <<'P'
import sys; from pathlib import Path
b, a, repo = map(Path, sys.argv[1:]); sys.path.insert(0, str(repo / "scripts")); sys.dont_write_bytecode = True
def rc(p): return dict(l.split("=", 1) for l in p.read_text().splitlines() if "=" in l) if p.exists() else {}
import json
keys = list(json.loads((b / "record.json").read_text())["rc"]["darktablerc"])
x, y = rc(b / "darktablerc"), rc(a / "darktablerc")
bad = [k for k in keys if x.get(k) != y.get(k)]
print("PASS " if not bad else "FAIL ", len(keys), "settings are as before", bad or "")
left = [k for k in y if k not in x and "lightroom" in k]
print("PASS " if not left else "FAIL ", "nothing of ours is left in darktablerc", left or "")
s, t = set((b / "shortcutsrc").read_text().splitlines()) if (b / "shortcutsrc").exists() else set(), set((a / "shortcutsrc").read_text().splitlines())
print("PASS " if s == t else "FAIL ", "shortcuts are as before", "" if s == t else (sorted(s - t)[:5], sorted(t - s)[:5]))
print("PASS " if (a / "user.css").exists() == (b / "user.css").exists() else "FAIL ", "user.css is as before")
P
[ ! -e "$T/config/lua/lightroom" ]; ok $? "the panels are gone"
setup undo.cmd > "$T/again.txt"; [ $? != 0 ] && grep -q "nothing to undo" "$T/again.txt"; ok $? "a second undo says there is nothing to undo"
echo "screenshots: $OUT"
