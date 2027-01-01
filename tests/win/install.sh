#!/usr/bin/env bash
# Test install.cmd and undo.cmd as a new user would run them: a copy of this folder on a
# Windows drive (with a space in its name) and brand-new darktable settings.
#   tests/run.sh install                      a new user
#   OLD=c81d0be tests/run.sh install          somebody who has used that older version first
# The Lightroom names are left out: they are written into the darktable program folder.
# OUT=folder for pictures and logs. More: tests/win/bench.sh
set -uo pipefail
REPO=$(cd "$(dirname "$0")/../.." && pwd); . "$REPO/tests/win/bench.sh"
FAIL=0
bench_new install
rm -rf "$T/config"; mkdir -p "$T/config" "$T/my repo"
(cd "$REPO" && tar c --exclude=.git --exclude=.python --exclude=.lavish .) | tar x -C "$T/my repo"
bench_photos drawn

ok() { if [ "$1" = 0 ]; then echo "PASS	$2"; else echo "FAIL	$2"; FAIL=$((FAIL + 1)); fi; }
setup() {   # REPO-FOLDER install.cmd|undo.cmd [SETTINGS-FOLDER]
  (cd "$T/$1" && DTL_NO_PAUSE=1 WSLENV=DTL_NO_PAUSE cmd.exe /c "$2" -Yes -Config "$T_WIN\\${3:-config}" -Only lightroom,plugins,panel,layout 2>&1 </dev/null | tr -d '\r'; exit "${PIPESTATUS[0]}")
}
cat > "$T/quit.lua" <<'P'
local dt = require "darktable"
local file = dt.configuration.config_dir .. "/quit"
dt.control.dispatch(function()
  while true do
    dt.control.sleep(300)
    local f = io.open(file)
    if f then f:close() os.remove(file) dt.gui.action("global/quit", 0, "", "activate", 1) return end
  end
end)
P
start() { LUACMD="dofile([[$T_WIN\\quit.lua]])" bench_start; sleep "${1:-12}"; }
close() {   # darktable quits by itself and saves its settings
  touch "$T/config/quit"
  for _ in $(seq 40); do bench_open || { PID=; rm -f "$T/config/quit"; return; }; sleep 0.5; done
  echo "FAIL	darktable didn't quit"; FAIL=$((FAIL + 1)); bench_stop
}
snap() {    # a copy of the settings to compare
  mkdir -p "$1"; for f in darktablerc darktablerc-common shortcutsrc user.css; do [ ! -e "$T/config/$f" ] || sort "$T/config/$f" > "$1/$f"; done
  python3 - "$T/config/data.db" > "$1/presets" <<'P'
import shutil, sqlite3, sys, tempfile
with tempfile.NamedTemporaryFile() as t:
    shutil.copy(sys.argv[1], t.name)
    for r in sqlite3.connect(t.name).execute("select operation, name from presets where writeprotect=0 order by 1, 2"): print(*r)
P
}

setup "my repo" install.cmd > "$T/early.txt"; [ $? != 0 ] && grep -q "Start darktable once" "$T/early.txt"; ok $? "before darktable's first start it stops: $(tail -1 "$T/early.txt")"
echo 'ui/show_welcome_screen=FALSE' > "$T/config/darktablerc"   # its first-start questions would wait for a click
start
setup "my repo" install.cmd > "$T/open.txt"; [ $? != 0 ] && grep -q "darktable is open" "$T/open.txt"; ok $? "refuses while darktable is open"
close; snap "$T/before"
if [ -n "${OLD:-}" ]; then
  cp -r "$T/config" "$T/fresh"; mkdir "$T/old repo"; (cd "$REPO" && git archive "$OLD") | tar x -C "$T/old repo"
  setup "old repo" install.cmd > "$T/old.txt"; ok $? "the older version ($OLD) is installed"
  start; close
fi
setup "my repo" install.cmd > "$T/install.txt"; ok $? "install.cmd"; cp "$T/install.txt" "$OUT/"
[ -x "$T/my repo/.python/python.exe" ] && echo "	(used the downloaded Python)" || echo "	(used the Python on this computer)"
! grep -q "^cldevice.*gfx1200\|headroom: 600" "$T/config/darktablerc"; ok $? "no settings of one graphics card"
solo() { sed -i "s|^\(lua/lightroom_basic_plus/solo_off\)=.*|\1=$1|" "$T/config/darktablerc"; }
solo FALSE; setup "my repo" install.cmd > /dev/null; ok $? "a second install"
grep -q "solo_off=FALSE" "$T/config/darktablerc"; ok $? "it keeps what somebody has chosen in the panel"; solo TRUE
if [ -n "${OLD:-}" ]; then
  setup "my repo" install.cmd fresh >/dev/null
  python3 - "$T/config" "$T/fresh" <<'P' | tee "$T/upgrade.txt"
import json, sys; from pathlib import Path
up, new = map(Path, sys.argv[1:])
def rc(p): return dict(l.split("=", 1) for l in p.read_text().splitlines() if "=" in l)
for name, keys in json.loads((new / "darktable-light.json").read_text())["rc"].items():
    a, b = rc(up / name), rc(new / name); bad = [(k, a.get(k), b.get(k)) for k in keys if a.get(k) != b.get(k)]
    print("PASS" if not bad else "FAIL", f"{name}: the same {len(keys)} settings as for a new user", bad or "", sep="\t")
a, b = (set((c / "shortcutsrc").read_text().splitlines()) for c in (up, new))
print("PASS" if a == b else "FAIL", "the same keys as for a new user", "" if a == b else (sorted(a - b)[:5], sorted(b - a)[:5]), sep="\t")
P
  ! grep -q '^FAIL' "$T/upgrade.txt" || FAIL=$((FAIL + 1))
fi
bench_rc ui_last/maximized=FALSE ui_last/window_w=2400 ui_last/window_h=1500 write_sidecar_files=never
bench_run "$REPO/tests/probe_install.lua" || FAIL=$((FAIL + 1)); bench_stop
rm -rf "$T"/config/{shot,done,tap,tapped}_* "$T"/config/{probe,start}.txt "$T"/config/lua/lightroom/{probe.lua,lib/probe_tools.lua}
cp "$T/config/darktable-light.json" "$T/before/record.json"
setup "my repo" undo.cmd > "$OUT/undo.txt"; ok $? "undo.cmd"
snap "$T/after"
diff -q "$T/before/presets" "$T/after/presets" >/dev/null; ok $? "the user's presets are as before"
python3 - "$T/before" "$T/after" > "$T/compare.txt" <<'P'
import json, sys; from pathlib import Path
b, a = map(Path, sys.argv[1:])
def rc(p): return dict(l.split("=", 1) for l in p.read_text().splitlines() if "=" in l) if p.exists() else {}
def say(ok, *text): print("PASS" if ok else "FAIL", *text, sep="\t")
for name, keys in json.loads((b / "record.json").read_text())["rc"].items():
    x, y = rc(b / name), rc(a / name); bad = [k for k in keys if x.get(k) != y.get(k)]
    say(not bad, f"{name}: {len(keys)} settings are as before", bad or "")
    left = [k for k in y if k not in x and "lightroom" in k]
    say(not left, f"{name}: nothing of ours is left", left or "")
    for k in sorted(x.keys() | y.keys()):
        if x.get(k) != y.get(k): print("other", name, k, x.get(k), "->", y.get(k))
s, t = (set((p / "shortcutsrc").read_text().splitlines()) for p in (b, a))
say(s == t, "the keys are as before", "" if s == t else (sorted(s - t)[:5], sorted(t - s)[:5]))
say((a / "user.css").exists() == (b / "user.css").exists(), "user.css is as before")
P
grep -v "^other" "$T/compare.txt"; grep "^other" "$T/compare.txt" > "$OUT/changed-by-darktable.txt"
! grep -q '^FAIL' "$T/compare.txt" || FAIL=$((FAIL + 1))
[ ! -e "$T/config/lua/lightroom" ]; ok $? "the plugins are gone"
setup "my repo" undo.cmd > "$T/again.txt"; [ $? != 0 ] && grep -q "nothing to undo" "$T/again.txt"; ok $? "a second undo says there is nothing to undo"
[ "$FAIL" = 0 ]
