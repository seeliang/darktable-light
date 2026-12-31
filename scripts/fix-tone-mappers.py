#!/usr/bin/env python3
"""Leave exactly one tone mapper (AgX) on in every photo, using darktable itself.

  python3 scripts/fix-tone-mappers.py CONFIG_DIR [--test] [--dry-run] [--darktable EXE]

Why: the apply_camera_style plugin's camera styles switch filmic on, but they
predate AgX, so with the AgX workflow photos ended up tone-mapped twice
(docs/basic-plus.md, README log 2026-12-27).

How: reads the library (a copy), works out each photo's final module states,
and for every photo with two or more tone mappers on, builds a small darktable
style that switches all but AgX off (and AgX on, if it isn't). Photos with a
single tone mapper (AgX or filmic, e.g. picked with basic+'s switch) and photos
with none (JPEGs) are left alone.
Each module keeps its own parameters, so re-enabling filmic later (basic+'s
tone mapper switch) brings the photo's filmic settings back. darktable then
applies the styles from Lua, the same as applying a style in the lighttable:
the change is a new history step (the old look is one step back), thumbnails
refresh and XMP sidecars are written per darktable's own setting. The styles
are deleted afterwards.

  --test     run on a copy of the library in %TEMP%\\dtl-tm-test with sidecar
             writing off; nothing in CONFIG_DIR or next to the photos changes
  --dry-run  only print the plan

Real runs need darktable closed; library.db and data.db are backed up first.
"""
import argparse, shutil, sqlite3, subprocess, sys, tempfile, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from apply import find_darktable

TONE_MAPPERS = ("agx", "filmicrgb", "sigmoid", "basecurve", "filmic", "basicadj")
KEEP = "agx"


def sh(cmd):
    return subprocess.run(cmd, capture_output=True, text=True).stdout.replace("\r", "").strip()


def win_path(p):
    return sh(["wslpath", "-w", str(p)])


def darktable_running():
    return "darktable.exe" in sh(["tasklist.exe"]).lower()


def read_library(lib):
    """{imgid: (filename, {(op, prio): row})} with each module's last row before history_end."""
    with tempfile.TemporaryDirectory() as td:
        copy = Path(td) / "library.db"
        shutil.copy2(lib, copy)
        db = sqlite3.connect(copy)
        out = {}
        for imgid, fn, hend in db.execute("SELECT id, filename, history_end FROM images ORDER BY id"):
            last = {}
            for row in db.execute(
                    "SELECT num, module, operation, op_params, enabled, blendop_params,"
                    " blendop_version, multi_priority, multi_name, multi_name_hand_edited"
                    " FROM history WHERE imgid=? AND num<? ORDER BY num", (imgid, hend)):
                if row[2] in TONE_MAPPERS:
                    last[(row[2], row[7])] = row
            out[imgid] = (fn, last)
        db.close()
        return out


def plan(library):
    """[(items, [imgid...])]: items = ((op, module_version, params, enabled, blend, blendver), ...)"""
    template = None   # default AgX row, for photos that never had AgX
    for fn, last in library.values():
        r = last.get((KEEP, 0))
        if r and r[8] == "_builtin_scene-referred default":
            template = r
            break
    groups, skipped = {}, []
    for imgid, (fn, last) in library.items():
        on = sorted({op for (op, prio), r in last.items() if r[4]})
        if len(on) < 2:
            continue      # one tone mapper (your choice, AgX or filmic) or none (JPEG)
        if any(prio != 0 for (op, prio), r in last.items() if r[4]):
            skipped.append((imgid, fn, "several instances of a tone mapper"))
            continue
        items = []
        for op in on:
            if op != KEEP:
                r = last[(op, 0)]
                items.append((op, r[1], r[3], 0, r[5], r[6]))
        if KEEP not in on:
            r = last.get((KEEP, 0)) or template
            if r is None:
                skipped.append((imgid, fn, "no AgX parameters to start from"))
                continue
            items.append((KEEP, r[1], r[3], 1, r[5], r[6]))
        groups.setdefault(tuple(items), []).append(imgid)
    return list(groups.items()), skipped


def dtstyle(name, items):
    plugins = []
    for n, (op, ver, params, enabled, blend, blendver) in enumerate(items):
        plugins.append(
            "<plugin><num>%d</num><module>%d</module><operation>%s</operation>"
            "<op_params>%s</op_params><enabled>%d</enabled><blendop_params>%s</blendop_params>"
            "<blendop_version>%d</blendop_version><multi_priority>0</multi_priority>"
            "<multi_name></multi_name><multi_name_hand_edited>0</multi_name_hand_edited></plugin>"
            % (n, ver, op, params.hex(), enabled, (blend or b"").hex(), blendver))
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<darktable_style version="1.0">'
            "<info><name>%s</name><description>darktable-light: one tone mapper</description></info>"
            "<style>%s</style></darktable_style>\n" % (name, "".join(plugins)))


LUA = r'''local dt = require "darktable"
local WORK = [[%(work)s]]
local GROUPS = %(groups)s
local out = io.open(WORK .. "fix.log", "w")
local function log(...)
  local t = {}
  for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
  out:write(table.concat(t, "\t"), "\n"); out:flush()
end
dt.control.dispatch(function()
  for _ = 1, 240 do
    local v = dt.gui.current_view()
    if v and v.id == "lighttable" then break end
    dt.control.sleep(500)
  end
  dt.control.sleep(3000)
  local by_id = {}
  for i = 1, #dt.database do local img = dt.database[i]; by_id[img.id] = img end
  local applied = 0
  for _, g in ipairs(GROUPS) do
    dt.styles.import(WORK .. g.name .. ".dtstyle")
    local style
    for i = 1, #dt.styles do if dt.styles[i].name == g.name then style = dt.styles[i] end end
    if not style then
      log("STYLE-MISSING", g.name)
    else
      for _, e in ipairs(g.images) do
        local img = by_id[e[1]]
        if img and img.filename == e[2] then
          style:apply(img); applied = applied + 1
        else
          log("SKIP", e[1], e[2], img and img.filename or "not in library")
        end
      end
      style:delete()
    end
  end
  log("applied", applied)
  log("DONE")
  out:close()
end)
'''


def lua_groups(groups, library):
    parts = []
    for i, (items, ids) in enumerate(groups):
        imgs = ", ".join('{%d, [[%s]]}' % (imgid, library[imgid][0]) for imgid in ids)
        parts.append('{ name = "dtl-tonemap-fix-%d", images = { %s } }' % (i + 1, imgs))
    return "{\n  " + ",\n  ".join(parts) + "\n}"


def summary(library, label):
    counts = {}
    for fn, last in library.values():
        on = "+".join(sorted({op for (op, p), r in last.items() if r[4]})) or "none"
        counts[on] = counts.get(on, 0) + 1
    print(f"{label}: " + ", ".join(f"{k} {v}" for k, v in sorted(counts.items(), key=lambda kv: -kv[1])))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("config_dir", type=Path)
    ap.add_argument("--test", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--darktable", help="path of darktable.exe, if it isn't found")
    a = ap.parse_args()
    if not a.darktable:
        folder, _ = find_darktable()
        if folder is None:
            sys.exit("darktable wasn't found: pass --darktable")
        a.darktable = win_path(folder / "bin" / "darktable.exe")
    cfg = a.config_dir
    if not (cfg / "library.db").exists():
        sys.exit(f"{cfg} has no library.db")

    library = read_library(cfg / "library.db")
    summary(library, "before")
    groups, skipped = plan(library)
    n = sum(len(ids) for _, ids in groups)
    print(f"plan: {n} photo(s) in {len(groups)} style(s)")
    for items, ids in groups:
        desc = ", ".join(f"{op} {'on' if en else 'off'}" for op, _, _, en, _, _ in items)
        print(f"  {desc}: {len(ids)} photo(s), e.g. {library[ids[0]][0]}")
    for s in skipped:
        print("  skipped:", *s)
    if a.dry_run or n == 0:
        return

    temp = Path(sh(["wslpath", "-u", sh(["cmd.exe", "/c", "echo %TEMP%"]).splitlines()[-1]]))
    args = []
    if a.test:
        base = temp / "dtl-tm-test"
        shutil.rmtree(base, ignore_errors=True)
        (base / "config").mkdir(parents=True)
        for f in ("data.db", "library.db"):
            shutil.copy2(cfg / f, base / "config" / f)
        rc = (cfg / "darktablerc").read_text(encoding="utf-8").splitlines()
        rc = [l for l in rc if not l.startswith(("write_sidecar_files=", "lua/script_manager/"))]
        rc += ["write_sidecar_files=never"]
        (base / "config" / "darktablerc").write_text("\n".join(rc) + "\n", encoding="utf-8")
        args = ["--configdir", win_path(base / "config"), "--cachedir", win_path(base / "cache"),
                "--disable-opencl"]
        target = base / "config"
    else:
        if darktable_running():
            sys.exit("darktable is open: close it first")
        stamp = time.strftime("%Y%m%d-%H%M%S")
        bak = cfg / f"backup-{stamp}-tonemap"
        bak.mkdir()
        for f in ("library.db", "data.db"):
            shutil.copy2(cfg / f, bak / f)
        print(f"backup: {bak}")
        base = temp / "dtl-tm-fix"
        shutil.rmtree(base, ignore_errors=True)
        base.mkdir(parents=True)
        target = cfg

    work = base / "work"
    work.mkdir(parents=True, exist_ok=True)
    for i, (items, ids) in enumerate(groups):
        (work / f"dtl-tonemap-fix-{i + 1}.dtstyle").write_text(dtstyle(f"dtl-tonemap-fix-{i + 1}", items),
                                                               encoding="utf-8")
    work_win = win_path(work) + "\\"
    (work / "fix.lua").write_text(LUA % {"work": work_win, "groups": lua_groups(groups, library)},
                                  encoding="utf-8")
    luacmd = "dofile([[%sfix.lua]])" % work_win
    ps_args = ",".join("'%s'" % x.replace("'", "''") for x in args + ["--luacmd", luacmd])
    pid = sh(["powershell.exe", "-NoProfile", "-Command",
              f"(Start-Process -FilePath '{a.darktable}' -PassThru -ArgumentList @({ps_args})).Id"])
    print(f"darktable started (pid {pid}); applying...")
    log = work / "fix.log"
    for _ in range(600):
        if log.exists() and "DONE" in log.read_text(encoding="utf-8", errors="replace"):
            break
        time.sleep(1)
    else:
        print("no DONE after 10 minutes; leaving darktable open. log:")
    print(log.read_text(encoding="utf-8", errors="replace") if log.exists() else "(no log)")
    time.sleep(3)
    sh(["powershell.exe", "-NoProfile", "-Command", f"(Get-Process -Id {pid}).CloseMainWindow() | Out-Null"])
    for _ in range(120):
        if not sh(["powershell.exe", "-NoProfile", "-Command",
                   f"Get-Process -Id {pid} -ErrorAction SilentlyContinue | Select -Expand Id"]):
            break
        time.sleep(1)
    else:
        print(f"darktable (pid {pid}) is still open after 2 minutes; close it by hand")
        return
    summary(read_library(target / "library.db"), "after")


if __name__ == "__main__":
    main()
