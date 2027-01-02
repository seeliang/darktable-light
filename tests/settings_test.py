#!/usr/bin/env python3
"""Test which settings the installer writes on small screens, and that it keeps what somebody
has chosen. Needs neither darktable nor Windows:  python3 tests/settings_test.py"""
import contextlib
import importlib.util
import io
import json
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("apply", Path(__file__).resolve().parent.parent / "scripts" / "apply.py")
apply = importlib.util.module_from_spec(spec)
spec.loader.exec_module(apply)

HISTOGRAM = "plugins/darkroom/histogram/graphheight"       # darktable writes 180 when it first closes
SOLO_OFF = "lua/lightroom_basic_plus/solo_off"
OPEN = "lua/lightroom_basic_plus/open_sections"
FILTER = "plugins/lighttable/filtering/"


def install(folder, height):
    apply.screen_height = lambda: height
    with contextlib.redirect_stdout(io.StringIO()):
        record = apply.Record(folder)
        apply.set_rc(folder, apply.install_panel(folder), record)
        record.save()
    return dict(l.split("=", 1) for l in (folder / "darktablerc").read_text().splitlines())


def settings(tmp, text):
    folder = Path(tempfile.mkdtemp(dir=tmp))
    (folder / "darktablerc").write_text(text)
    return folder


failed = 0


def check(ok, text):
    global failed
    if not ok:
        failed += 1
    print("PASS" if ok else "FAIL", text, sep="\t")


with tempfile.TemporaryDirectory() as tmp:
    for height, solo_off, histogram in ((720, "FALSE", "140"), (864, "FALSE", "180"), (1080, "TRUE", "180"), (0, "TRUE", "180")):
        rc = install(settings(tmp, HISTOGRAM + "=180\n"), height)
        check((rc[SOLO_OFF], rc[HISTOGRAM]) == (solo_off, histogram),
              f"screen {height or 'unknown'}: one section at a time {'on' if rc[SOLO_OFF] == 'FALSE' else 'off'}, histogram {rc[HISTOGRAM]}")
    check(install(settings(tmp, HISTOGRAM + "=220\n"), 720)[HISTOGRAM] == "220", "a height somebody has chosen stays")
    folder = settings(tmp, HISTOGRAM + "=180\n")
    install(folder, 720)
    rc = folder / "darktablerc"
    rc.write_text(rc.read_text().replace(HISTOGRAM + "=140", HISTOGRAM + "=180").replace(OPEN + "=light", OPEN + "="))
    after = install(folder, 720)
    check((after[HISTOGRAM], after[OPEN]) == ("180", ""), "an update keeps the height 180 and all sections folded, if somebody chose that")
    before = json.loads((folder / apply.RECORD).read_text())["rc"]["darktablerc"]
    check((before[HISTOGRAM], before[SOLO_OFF]) == ("180", None), "undo knows what was there before the first install")

    lib = folder / "lua" / "lightroom" / "lib"
    (lib / "gone.lua").write_text("-- from an earlier version")
    install(folder, 720)
    check(sorted(f.name for f in lib.iterdir()) == sorted(f.name for f in (apply.REPO / "lua" / "lightroom" / "lib").glob("*.lua")),
          "an update takes away a file that isn't used any more")

    def bar(*items, string2=""):
        folder = settings(tmp, "".join(f"{FILTER}item{i}={n}\n" for i, n in enumerate(items)) + f"{FILTER}string2={string2}\n")
        new = apply.filter_bar(folder)
        return [new.get(f"{FILTER}{k}") for k in ("item0", "string0", "item2", "string2")]

    check(bar() == ["33", "", "34", ""], "a new darktable gets the star filter and the search box")
    check(bar(32, 18, 33, string2=">=3") == ["33", ">=3", "34", ""], "a star filter that is on stays on")
    check(bar(33, 18, 34) == [None] * 4 and bar(32, 17, 33) == [None] * 4, "a filter bar somebody has arranged stays")

sys.exit(1 if failed else 0)
