#!/usr/bin/env python3
"""Apply the darktable-light setup to a darktable 5.8 config folder.

darktable rewrites darktablerc and shortcutsrc when it exits, so run this only
while darktable is CLOSED. Every run backs up the files it touches first.

Usage:
  python3 scripts/apply.py [CONFIG_DIR] [--only lightroom,plugins,panel,gpu,names] [--force]

CONFIG_DIR defaults to %LOCALAPPDATA%\\darktable on Windows. From WSL pass it
explicitly, e.g. /mnt/c/Users/<you>/AppData/Local/darktable.

Components:
  lightroom  "lightroom-like" module-group preset (data.db), Lightroom shortcuts
             (shortcutsrc), panel behaviour (darktablerc)  -> docs/lightroom-interface.md
  plugins    start four bundled Lua scripts                -> docs/lightroom-interface.md
  panel      "lightroom basic+", "collections" and "deleted" Lua panels (lua/lightroom/)
             -> docs/basic-plus.md, docs/collections-export.md, docs/deleted-group.md
  gpu        OpenCL on the RX 9060 XT only                 -> docs/gpu-amd.md
  names      Lightroom names for darktable's labels: builds the en@lightroom
             language into darktable's share/locale and selects it
             (darktablerc-common)                          -> docs/lightroom-interface.md
"""
import argparse, os, shutil, sqlite3, sys, tempfile, time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CONF = REPO / "config"
PRESET = "lightroom-like"
SEP = chr(0xAB39)  # "ꬹ", the separator darktable uses inside module-group presets

# ---- module groups: Lightroom Develop panels ------------------------------------
# quick access panel ~ Lightroom "Basic" panel, in Lightroom's order
# ("module/[section/]widget", as darktable's own built-in presets name them).
# Tone mapper is AgX (config/lightroom.conf sets the AgX workflow): never put
# sigmoid/filmic widgets here, touching one would enable a second tone mapper.
QAP = [
    "temperature/temperature", "temperature/tint",
    "exposure/exposure", "agx/curve/contrast",
    "contrastntexture/highlights", "contrastntexture/shadows",
    # whites/blacks have no section (checked in darktable 5.8 src/iop/agx.c and
    # with tests/run-probe.sh); only the auto-tune picker sits in "exposure range"
    "agx/white relative exposure",                 # ~ Whites
    "agx/black relative exposure",                 # ~ Blacks
    "agx/exposure range/auto tune levels",         # ~ Auto for whites/blacks
    "contrastntexture/fine details",    # ~ Texture
    "contrastntexture/medium details",  # ~ Clarity
    "hazeremoval/strength",             # ~ Dehaze
    "colorbalancergb/global vibrance", "colorbalancergb/global saturation",
    "ashift/rotation", "lens", "denoiseprofile/strength",
]
# (tab name, icon, modules). Icons darktable knows: active basic color correct
# effect favorites grading technical tone
GROUPS = [
    ("basic", "basic", ["temperature", "channelmixerrgb", "exposure", "agx", "highlights",
                        "toneequal", "contrastntexture", "hazeremoval", "colorbalancergb"]),
    # other tone mappers stay reachable here, for photos edited before the AgX switch
    ("tone curve", "tone", ["rgbcurve", "tonecurve", "rgblevels", "levels", "toneequal",
                            "sigmoid", "filmicrgb"]),
    ("color mixer (HSL)", "color", ["colorequal", "colorzones", "channelmixerrgb", "monochrome",
                                    "colorharmonizer", "primaries", "satcurvergb"]),
    ("color grading", "grading", ["colorbalancergb", "splittoning", "colorize", "lut3d"]),
    ("detail", "correct", ["sharpen", "diffuse", "denoiseprofile", "rawdenoise", "nlmeans",
                           "hotpixels", "contrastntexture"]),
    ("lens and crop", "technical", ["lens", "cacorrect", "cacorrectrgb", "ashift", "crop",
                                    "flip", "retouch", "liquify", "enlargecanvas"]),
    ("effects", "effect", ["vignette", "grain", "bloom", "soften", "graduatednd", "blurs",
                           "lowlight", "borders", "watermark"]),
    ("calibration", "favorites", ["channelmixerrgb", "colorin", "colorout", "demosaic",
                                  "rawprepare", "highlights", "negadoctor"]),
]


# what the "lightroom basic+" panel can't do itself; the default preset
TOOLS_PRESET = "lightroom-tools"
# one page per tool, so the list shows only the open one. The first page is the one shown
# without a tool: its module (external raster masks) is made invisible by hide-darktable.css
TOOLS = [("no tool", "basic", ["rasterfile"]), ("masking", "favorites", ["colorbalancergb"]),
         ("crop", "technical", ["crop"]), ("remove", "correct", ["retouch"]),
         ("geometry", "effect", ["ashift"])]


def preset_params(groups=GROUPS, quick=QAP):
    s = "1|0" + SEP + ("1" if quick else "0") + "|||" + "|".join(quick)
    for name, icon, mods in groups:
        s += SEP + f"{name}|{icon}||" + "|".join(mods)
    return s.encode("utf-8")


def read_conf(path):
    out = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.lstrip().startswith("#"):
            k, v = line.split("=", 1)
            out[k] = v
    return out


def set_rc(cfg, values, name="darktablerc"):
    rc = cfg / name
    lines = rc.read_text(encoding="utf-8").splitlines() if rc.exists() else []
    seen = set()
    for i, line in enumerate(lines):
        k = line.split("=", 1)[0]
        if k in values:
            lines[i] = f"{k}={values[k]}"
            seen.add(k)
    lines += [f"{k}={v}" for k, v in values.items() if k not in seen]
    rc.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"  {name}: {len(values)} keys set")


def install_names():
    """build the en@lightroom language into darktable's share/locale"""
    import subprocess
    subprocess.run([sys.executable, str(REPO / "scripts" / "lightroom-names.py")], check=True,
                   stdout=subprocess.DEVNULL)
    print("  en@lightroom language built (scripts/lightroom-names.py)")
    return read_conf(CONF / "names.conf")


def add_preset(cfg):
    with tempfile.TemporaryDirectory() as tmp:  # sqlite on /mnt/c is unreliable: edit a copy
        work = Path(tmp) / "data.db"
        shutil.copy2(cfg / "data.db", work)
        con = sqlite3.connect(work)
        # any built-in one will do; their names change with the interface language
        tmpl = con.execute("select * from presets where operation='modulegroups' "
                           "and writeprotect=1 order by rowid").fetchone()
        if tmpl is None:
            sys.exit("data.db has no built-in module-group presets; start darktable once first")
        cols = [c[1] for c in con.execute("pragma table_info(presets)")]
        for name, desc, params in (
                (PRESET, "all modules in Lightroom-style tabs", preset_params()),
                (TOOLS_PRESET, "only the tools the Edit panel can't replace", preset_params(TOOLS, []))):
            row = dict(zip(cols, tmpl))
            row.update(name=name, description=desc, op_params=params, writeprotect=0)
            con.execute("delete from presets where operation='modulegroups' and name=?", (name,))
            con.execute(f"insert into presets ({','.join(cols)}) "
                        f"values ({','.join('?' * len(cols))})", [row[c] for c in cols])
        con.commit()
        assert con.execute("pragma integrity_check").fetchone()[0] == "ok"
        con.close()
        shutil.copy2(work, cfg / "data.db")
    print(f"  data.db: presets '{PRESET}' and '{TOOLS_PRESET}' written")


def install_panel(cfg):
    """Copy the Lua panel to <config>/lua/lightroom/ (the script manager also
    scans the user lua folder) and return the darktablerc keys that enable it."""
    dst = cfg / "lua" / "lightroom"
    dst.mkdir(parents=True, exist_ok=True)
    for f in ("basic_plus.lua", "collections.lua", "deleted.lua", "layout.lua"):
        shutil.copy2(REPO / "lua" / "lightroom" / f, dst / f)
        print(f"  lua: {dst / f}")
    return read_conf(CONF / "panel.conf")


def install_layout(cfg):
    """Panel order, side and visibility from config/layout.conf, as darktablerc keys."""
    dst = cfg / "lua" / "lightroom"
    dst.mkdir(parents=True, exist_ok=True)
    shutil.copy2(CONF / "layout.conf", dst / "layout.conf")
    shutil.copy2(REPO / "lua" / "lightroom" / "layout.lua", dst / "layout.lua")
    rc = read_conf(CONF / "layout-settings.conf")
    for key, rule in read_conf(CONF / "layout.conf").items():
        view, panel = key.strip().split("/")
        state, pos = (x.strip() for x in rule.split(",")[:2])
        if state not in ("open", "folded", "hidden"):
            sys.exit(f"layout.conf: {key.strip()}: unknown state '{state}'")
        # darkroom keeps visibility and order per layout (0 = the normal one)
        base = f"plugins/{view}/" + ("0/" if view == "darkroom" else "") + panel
        rc[base + "_visible"] = "FALSE" if state == "hidden" else "TRUE"
        if pos != "-":
            rc[base + "_position"] = str(int(pos))
        if state != "hidden":
            rc[f"plugins/{view}/{panel}/expanded"] = "TRUE" if state == "open" else "FALSE"
    # our block in user.css, replaced on every run; the user's own rules stay
    block = (CONF / "hide-darktable.css").read_text(encoding="utf-8")
    first, last = block.splitlines()[0], block.splitlines()[-1]
    css = cfg / "user.css"
    own = css.read_text(encoding="utf-8") if css.exists() else ""
    if first in own and last in own:
        own = own[:own.index(first)] + own[own.index(last) + len(last):].lstrip("\n")
    css.write_text(own.rstrip("\n") + ("\n\n" if own.strip() else "") + block, encoding="utf-8", newline="\n")
    print(f"  layout: {dst / 'layout.conf'}, user.css")
    return rc


def apply_shortcuts(cfg):
    remove, old, add = set(), set(), []
    for line in (CONF / "shortcuts-lightroom.txt").read_text(encoding="utf-8").splitlines():
        if line.startswith("-"):
            remove.add(line[1:])
        elif line.startswith("~"):
            old.add(line[1:])
        elif line.startswith("+"):
            add.append(line[1:])
    sc = cfg / "shortcutsrc"
    lines = [l for l in sc.read_text(encoding="utf-8").splitlines() if l not in remove | old]
    # a default that is simply missing gets re-added by darktable on start;
    # "key=disabled;action" is how darktable itself records a removed default
    disabled = ["{0}=disabled;{1}".format(*l.split("=", 1)) for l in sorted(remove)]
    lines += [l for l in disabled + add if l not in lines]
    sc.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"  shortcutsrc: {len(remove)} defaults removed, {len(add)} bindings ensured")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    default = Path(os.environ["LOCALAPPDATA"]) / "darktable" if os.name == "nt" else None
    ap.add_argument("config_dir", nargs="?", type=Path, default=default)
    ap.add_argument("--only", default="lightroom,plugins,panel,layout,gpu,names")
    ap.add_argument("--force", action="store_true", help="ignore darktable lock files")
    a = ap.parse_args()
    if a.config_dir is None:
        ap.error("pass the darktable config folder")
    cfg = a.config_dir
    parts = set(a.only.split(","))
    if not (cfg / "data.db").exists():
        sys.exit(f"{cfg} is not a darktable config folder (no data.db)")
    locks = [p.name for p in (cfg / "data.db.lock", cfg / "library.db.lock") if p.exists()]
    if locks and not a.force:
        sys.exit(f"darktable looks open ({', '.join(locks)} present). Close it first; "
                 "if it crashed, delete the lock files or pass --force.")

    stamp = time.strftime("%Y%m%d-%H%M%S")
    bak, n = cfg / f"backup-{stamp}", 1
    while bak.exists():
        bak, n = cfg / f"backup-{stamp}-{n}", n + 1
    bak.mkdir()
    for f in ("darktablerc", "darktablerc-common", "shortcutsrc", "data.db", "user.css"):
        if (cfg / f).exists():
            shutil.copy2(cfg / f, bak / f)
    print(f"backup: {bak}")

    rc = {}
    if "lightroom" in parts:
        add_preset(cfg)
        apply_shortcuts(cfg)
        rc.update(read_conf(CONF / "lightroom.conf"))
    if "plugins" in parts:
        rc.update(read_conf(CONF / "plugins.conf"))
    if "panel" in parts:
        rc.update(install_panel(cfg))
    if "layout" in parts:
        rc.update(install_layout(cfg))
        set_rc(cfg, {"themes/usercss": "TRUE"}, "darktablerc-common")   # darktable reads user.css
    if "gpu" in parts:
        rc.update(read_conf(CONF / "gpu-9060xt.conf"))
    if rc:
        set_rc(cfg, rc)
    if "names" in parts:
        set_rc(cfg, install_names(), "darktablerc-common")
    print("done. Start darktable to use it.")


if __name__ == "__main__":
    main()
