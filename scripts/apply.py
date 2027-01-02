#!/usr/bin/env python3
"""Make darktable 5.8 look and work like Lightroom, or undo it.

Most people use install.cmd and undo.cmd, which run this script.

  python scripts/apply.py [CONFIG_DIR] [--only PARTS] [--darktable DIR] [--force]
  python scripts/apply.py [CONFIG_DIR] --undo

CONFIG_DIR is darktable's settings folder, by default %LOCALAPPDATA%\\darktable. From WSL
pass it, e.g. /mnt/c/Users/<you>/AppData/Local/darktable. The darktable program is found
in Windows' list of installed programs; --darktable names its folder instead.

darktable rewrites its settings when it exits, so it must be closed. Every run first backs
up the files it changes. What each setting was before the first install is kept in
darktable-light.json in CONFIG_DIR; --undo puts back those settings and nothing else.

Parts:
  lightroom  module tabs, Lightroom's keys, AgX workflow   -> docs/lightroom-interface.md
  plugins    three Lua scripts that come with darktable    -> docs/lightroom-interface.md
  panel      the Edit, Albums and Deleted panels           -> docs/basic-plus.md
  layout     Lightroom's panel order, other panels hidden  -> docs/basic-plus.md
  names      Lightroom's names for darktable's labels      -> docs/lightroom-interface.md
  gpu        not part of a normal install: graphics card settings for one computer, an
             AMD RX 9060 XT next to an RX 6600 XT          -> docs/gpu-amd.md
"""
import argparse, json, os, re, shutil, sqlite3, subprocess, sys, tempfile, time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CONF = REPO / "config"
VERSION = "5.8"                 # the darktable this is made for
SMALL_SCREEN = 1000             # lower than this, the Edit panel can't show two open sections
LAPTOP_SCREEN = 800             # lower than this, its longest pages need some of the histogram's room
DEFAULT_PARTS = "lightroom,plugins,panel,layout,names"
LUA_FILES = ("bar.lua", "basic_plus.lua", "collections.lua", "deleted.lua", "guard.lua", "layout.lua")
LUA_FOLDERS = {"lib": "*.lua", "icons": "*.svg"}        # used by them
BACKED_UP = ("darktablerc", "darktablerc-common", "shortcutsrc", "data.db", "user.css")
RECORD = "darktable-light.json"
OUR_KEYS = re.compile(r"/lightroom_(bar|basic_plus|collections|deleted|guard|layout)|^lua/script_manager/lightroom/")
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
    # with tests/run.sh basic_plus); only the auto-tune picker sits in "exposure range"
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
         ("geometry", "effect", ["ashift"]), ("curve", "tone", ["tonecurve"]),
         ("tones on the photo", "active", ["toneequal"]), ("colors on the photo", "color", ["colorequal"])]


def preset_params(groups=GROUPS, quick=QAP):
    s = "1|0" + SEP + ("1" if quick else "0") + "|||" + "|".join(quick)
    for name, icon, mods in groups:
        s += SEP + f"{name}|{icon}||" + "|".join(mods)
    return s.encode("utf-8")


def read_conf(path):
    """key=value lines. {a,b} in a key stands for one line each; key? is for set_rc"""
    def expand(key):
        m = re.search(r"\{([^{}]*)\}", key)
        return [key] if not m else [k for one in m[1].split(",") for k in expand(key[:m.start()] + one + key[m.end():])]

    out = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.lstrip().startswith("#"):
            key, v = line.split("=", 1)
            out.update(dict.fromkeys(expand(key), v))
    return out


# ---- where darktable is --------------------------------------------------------
UNINSTALL = r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\darktable_is1"


def run(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, errors="replace").stdout.replace("\r", "")
    except OSError:
        return ""


def find_darktable():
    """(program folder, version) from Windows' list of installed programs, or (None, None)"""
    for root in ("HKCU", "HKLM"):
        out = run("reg.exe", "query", f"{root}\\{UNINSTALL}", "/reg:64")
        found = dict(re.findall(r"^\s+(InstallLocation|DisplayVersion)\s+REG_SZ\s+(.*?)\s*$", out, re.M))
        if found.get("InstallLocation"):
            folder = found["InstallLocation"]
            if os.name != "nt":
                folder = run("wslpath", "-u", folder).strip()
            if (Path(folder) / "share" / "locale").is_dir():
                return Path(folder), found.get("DisplayVersion")
    if os.name == "nt":
        folder = Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "darktable"
        if (folder / "share" / "locale").is_dir():
            return folder, None
    return None, None


def screen_height():
    """of the main screen, without Windows' scaling (1080 pixels at 150 % are 720), or 0"""
    out = run("powershell.exe", "-NoProfile", "-Command",
              "Add-Type -A System.Windows.Forms; [Windows.Forms.Screen]::PrimaryScreen.Bounds.Height")
    return int(out) if out.strip().isdigit() else 0


def check_closed(cfg):
    """a lock file holds the process id of the darktable that uses these settings;
    after a crash it stays, and darktable itself ignores it then"""
    for lock in (cfg / "data.db.lock", cfg / "library.db.lock"):
        if not lock.exists():
            continue
        pid = re.sub(r"\D", "", lock.read_text(errors="replace"))
        out = run("tasklist.exe", "/FI", f"PID eq {pid}", "/NH") if pid else ""
        if not pid or not out.strip() or "darktable" in out.lower():
            sys.exit("darktable is open. Close it, then run this again.\n"
                     f"(If it isn't open: {lock} is left from a crash. Delete it, or add --force.)")


# ---- what the settings were before the first install ---------------------------
class Record:
    """Remembers a setting the first time it is changed, so that --undo can put it back."""

    def __init__(self, cfg):
        self.path = cfg / RECORD
        self.old = None         # installed before this record existed: ask the oldest backup
        self.data = {"rc": {}, "shortcuts": [], "names": None}
        if self.path.exists():
            self.data = json.loads(self.path.read_text(encoding="utf-8"))
        else:
            backups = [(m[1], d) for d in cfg.glob("backup-*")
                       if (m := re.search(r"(\d{8}-\d{6})", d.name)) and (d / "darktablerc").exists()]
            installed = (cfg / "lua" / "lightroom" / "basic_plus.lua").exists()
            if backups and installed:
                self.old = min(backups)[1]

    def _before(self, path):
        if self.old is None:
            return path
        return self.old / path.name

    def rc(self, path, keys):
        seen = self.data["rc"].setdefault(path.name, {})
        before = self._before(path)
        now = {}
        if before.exists():
            now = dict(l.split("=", 1) for l in before.read_text(encoding="utf-8").splitlines() if "=" in l)
        for k in keys:
            seen.setdefault(k, now.get(k))

    def shortcuts(self, path, removed):
        before = self._before(path)
        if not before.exists():
            return
        lines = set(before.read_text(encoding="utf-8").splitlines())
        self.data["shortcuts"] = sorted(set(self.data["shortcuts"]) | (lines & removed))

    def save(self):
        self.path.write_text(json.dumps(self.data, indent=1, sort_keys=True), encoding="utf-8")


def set_rc(cfg, values, record, name="darktablerc"):
    """"key?" is only set if it has no value yet, and "key?180" also if darktable's own 180 is
    still there and we never changed it"""
    rc = cfg / name
    lines = rc.read_text(encoding="utf-8").splitlines() if rc.exists() else []
    there = dict(l.split("=", 1) for l in lines if "=" in l)
    changed = record.data["rc"].get(name, {})

    def wanted(key):
        k, ask, own = key.partition("?")
        return not ask or k not in there or (own and there[k] == own and k not in changed)

    values = {k.partition("?")[0]: v for k, v in values.items() if wanted(k)}
    record.rc(rc, values)
    seen = set()
    for i, line in enumerate(lines):
        k = line.split("=", 1)[0]
        if k in values:
            lines[i] = f"{k}={values[k]}"
            seen.add(k)
    lines += [f"{k}={v}" for k, v in values.items() if k not in seen]
    rc.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"  {name}: {len(values)} keys set")


def install_names(darktable, record):
    """build the en@lightroom language into darktable's share/locale"""
    if darktable is None:
        print("  names: left out, darktable's program folder wasn't found (add --darktable FOLDER)")
        return {}
    done = subprocess.run([sys.executable, "-B", str(REPO / "scripts" / "lightroom-names.py"), str(darktable)],
                          capture_output=True, text=True, errors="replace")
    if done.returncode:
        print(f"  names: left out. {done.stderr.strip().splitlines()[-1] if done.stderr.strip() else ''}")
        return {}
    record.data["names"] = str(darktable / "share" / "locale" / "en@lightroom")
    print("  Lightroom names: language en@lightroom built")
    return read_conf(CONF / "names.conf")


def edit_db(cfg, change):
    with tempfile.TemporaryDirectory() as tmp:  # sqlite on /mnt/c is unreliable: edit a copy
        work = Path(tmp) / "data.db"
        shutil.copy2(cfg / "data.db", work)
        con = sqlite3.connect(work)
        try:
            change(con)
            con.commit()
            if con.execute("pragma integrity_check").fetchone()[0] != "ok":
                sys.exit("data.db is damaged; nothing was changed in it")
        finally:
            con.close()
        shutil.copy2(work, cfg / "data.db")


def drop_presets(con):
    con.execute("delete from presets where operation='modulegroups' and writeprotect=0 "
                "and name in (?,?)", (PRESET, TOOLS_PRESET))


def add_presets(con):
    # any built-in one will do; their names change with the interface language
    tmpl = con.execute("select * from presets where operation='modulegroups' "
                       "and writeprotect=1 order by rowid").fetchone()
    if tmpl is None:
        sys.exit("darktable hasn't finished its first start yet. Start it once, close it, "
                 "then run this again.")
    cols = [c[1] for c in con.execute("pragma table_info(presets)")]
    drop_presets(con)
    for name, desc, params in (
            (PRESET, "all modules in Lightroom-style tabs", preset_params()),
            (TOOLS_PRESET, "only the tools the Edit panel can't replace", preset_params(TOOLS, []))):
        row = dict(zip(cols, tmpl))
        row.update(name=name, description=desc, op_params=params, writeprotect=0)
        con.execute(f"insert into presets ({','.join(cols)}) "
                    f"values ({','.join('?' * len(cols))})", [row[c] for c in cols])


def install_panel(cfg):
    """Copy the Lua panel to <config>/lua/lightroom/ (the script manager also
    scans the user lua folder) and return the darktablerc keys that enable it."""
    dst = cfg / "lua" / "lightroom"
    dst.mkdir(parents=True, exist_ok=True)
    for f in LUA_FILES:
        shutil.copy2(REPO / "lua" / "lightroom" / f, dst / f)
        print(f"  lua: {dst / f}")
    for folder, files in LUA_FOLDERS.items():
        (dst / folder).mkdir(exist_ok=True)
        ours = {f.name: f for f in (REPO / "lua" / "lightroom" / folder).glob(files)}
        for name, f in ours.items():
            shutil.copy2(f, dst / folder / name)
        for f in (dst / folder).glob(files):                   # from an earlier version, not used any more
            if f.name not in ours:
                f.unlink()
    rc = read_conf(CONF / "panel.conf")
    height = screen_height()
    if 0 < height < SMALL_SCREEN:
        rc["lua/lightroom_basic_plus/solo_off?"] = "FALSE"     # "one section at a time"
    if 0 < height < LAPTOP_SCREEN:
        rc["plugins/darkroom/histogram/graphheight?180"] = "140"
    return rc


def read_layout():
    """config/layout.conf: (view, panel) -> (state, position or None)"""
    rules = {}
    for key, rule in read_conf(CONF / "layout.conf").items():
        state, pos = (x.strip() for x in rule.split(",")[:2])
        if state not in ("open", "folded", "hidden", "off"):
            sys.exit(f"layout.conf: {key.strip()}: unknown state '{state}'")
        rules[tuple(key.strip().split("/"))] = state, None if pos == "-" else int(pos)
    return rules


def filter_bar(cfg):
    """darktable 5.8's default settings count its filters one too low: the filter bar has a list
    of "module orders" in place of the stars, and the stars in place of the search box. The keys
    that put this right, if nobody has changed the bar"""
    rc, base = cfg / "darktablerc", "plugins/lighttable/filtering/"
    there = dict(l.split("=", 1) for l in rc.read_text(encoding="utf-8").splitlines() if "=" in l) if rc.exists() else {}
    if any(there.get(base + k, v) != v for k, v in {"num_rules": "3", "item0": "32", "item1": "18", "item2": "33"}.items()):
        return {}
    return {base + "item0": "33", base + "string0": there.get(base + "string2", ""),
            base + "item2": "34", base + "string2": ""}


def install_layout(cfg):
    """Panel order, side and visibility from config/layout.conf, as darktablerc keys."""
    dst = cfg / "lua" / "lightroom"
    dst.mkdir(parents=True, exist_ok=True)
    shutil.copy2(CONF / "layout.conf", dst / "layout.conf")
    shutil.copy2(REPO / "lua" / "lightroom" / "layout.lua", dst / "layout.lua")
    rc = read_conf(CONF / "layout-settings.conf") | filter_bar(cfg)
    for (view, panel), (state, pos) in read_layout().items():
        # darkroom keeps visibility and order per layout (0 = the normal one)
        base = f"plugins/{view}/" + ("0/" if view == "darkroom" else "") + panel
        rc[base + "_visible"] = "FALSE" if state == "off" else "TRUE"
        if pos is not None:
            rc[base + "_position"] = str(pos)
        if state != "off":
            rc[f"plugins/{view}/{panel}/expanded"] = "TRUE" if state == "open" else "FALSE"
    write_css(cfg, build_css())
    print(f"  layout: {dst / 'layout.conf'}, user.css")
    return rc


def build_css():
    """hide-darktable.css with the hidden panels and the icons filled in"""
    while_hidden = "grid > box:first-child:not(#top-hinter) ~ overlay"     # darktable's top bar
    panels = []
    for (view, panel), (state, _) in read_layout().items():
        if state == "hidden":
            # some panels are hidden in Edit only. There they are in the left column,
            # and in the Library at the right
            one = "#modules-tabs" if panel == "modulegroups" else \
                ("#left " if view == "darkroom" else "") + f".dt_lib_{panel}:not(.dt_module_expanded)"
            panels += [f"{while_hidden} {one}", f"{while_hidden} {one} *"]
    names = sorted(f.stem for f in (REPO / "lua" / "lightroom" / "icons").glob("*.svg"))
    icons, lit = [], []
    for n in names:
        on = n.endswith("_on")
        if not on and n + "_on" not in names:                 # no picture of its own: a lighter field behind it
            lit.append(f"#lr_icons #lr_{n}_on")
        ids = f"#lr_{n}" + ("" if on or n + "_on" in names else f", #lr_{n}_on")
        icons.append(f'{ids} {{ background-image: url("lua/lightroom/icons/{n}.svg"); }}')
    icons.append(",\n".join(lit) + " { background-color: alpha(white, 0.18); }")
    css = (CONF / "hide-darktable.css").read_text(encoding="utf-8")
    for word, text in (("PANELS", ",\n".join(panels)), ("ICONS", "\n".join(icons)), ("HIDDEN", while_hidden)):
        css = re.sub(rf"\b{word}\b", lambda _: text, css)
    return css


def write_css(cfg, block):
    """our block in user.css, replaced on every run ("" takes it out); other rules stay"""
    ours = (CONF / "hide-darktable.css").read_text(encoding="utf-8").splitlines()
    first, last = ours[0], ours[-1]
    css = cfg / "user.css"
    own = css.read_text(encoding="utf-8") if css.exists() else ""
    if first in own and last in own:
        own = own[:own.index(first)] + own[own.index(last) + len(last):].lstrip("\n")
    own = own.rstrip("\n")
    text = own + ("\n\n" if own and block else "\n" if own else "") + block
    if text:
        css.write_text(text, encoding="utf-8", newline="\n")
    elif css.exists():
        css.unlink()


def read_shortcuts():
    remove, old, add = set(), set(), []
    for line in (CONF / "shortcuts-lightroom.txt").read_text(encoding="utf-8").splitlines():
        if line.startswith("-"):
            remove.add(line[1:])
        elif line.startswith("~"):
            old.add(line[1:])
        elif line.startswith("+"):
            add.append(line[1:])
    # a default that is simply missing gets re-added by darktable on start;
    # "key=disabled;action" is how darktable itself records a removed default
    disabled = ["{0}=disabled;{1}".format(*l.split("=", 1)) for l in sorted(remove)]
    return remove, old, add, disabled


def apply_shortcuts(cfg, record):
    remove, old, add, disabled = read_shortcuts()
    sc = cfg / "shortcutsrc"
    record.shortcuts(sc, remove)
    lines = sc.read_text(encoding="utf-8").splitlines() if sc.exists() else []
    lines = [l for l in lines if l not in remove | old]
    lines += [l for l in disabled + add if l not in lines]
    sc.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"  shortcutsrc: {len(remove)} defaults removed, {len(add)} bindings ensured")


def undo(cfg):
    path = cfg / RECORD
    if not path.exists():
        sys.exit(f"nothing to undo: darktable-light isn't installed in {cfg}")
    data = json.loads(path.read_text(encoding="utf-8"))
    for name, keys in data["rc"].items():
        rc, out = cfg / name, []
        left = {k: v for k, v in keys.items() if not OUR_KEYS.search(k)}
        for line in rc.read_text(encoding="utf-8").splitlines() if rc.exists() else []:
            k = line.split("=", 1)[0]
            if OUR_KEYS.search(k):                             # only our panels use these
                continue
            if k in keys:
                if left.pop(k, None) is None:
                    continue
                line = f"{k}={keys[k]}"
            out.append(line)
        out += [f"{k}={v}" for k, v in left.items() if v is not None]
        rc.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
        print(f"  {name}: {len(keys)} settings put back")
    sc = cfg / "shortcutsrc"
    if sc.exists():
        _, old, add, disabled = read_shortcuts()
        ours = old | set(add) | set(disabled)
        lines = [l for l in sc.read_text(encoding="utf-8").splitlines() if l not in ours]
        lines += [l for l in data["shortcuts"] if l not in lines]
        sc.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
        print("  shortcutsrc: darktable's own keys are back")
    edit_db(cfg, drop_presets)
    write_css(cfg, "")
    lua = cfg / "lua" / "lightroom"
    for f in LUA_FILES + ("layout.conf",):
        (lua / f).unlink(missing_ok=True)
    for folder, files in LUA_FOLDERS.items():
        for f in (lua / folder).glob(files):
            f.unlink()
    for d in (*(lua / folder for folder in LUA_FOLDERS), lua, cfg / "lua"):
        if d.is_dir() and not any(d.iterdir()):
            d.rmdir()
    if data["names"]:
        mo = Path(data["names"]) / "LC_MESSAGES" / "darktable.mo"
        try:
            mo.unlink(missing_ok=True)
            for d in (mo.parent, mo.parent.parent):
                if d.is_dir() and not any(d.iterdir()):
                    d.rmdir()
        except OSError:
            print(f"  {mo} is still there: no permission to delete it. It does no harm.")
    path.unlink()
    print("  panels, presets and names removed")
    print("done. darktable is back to how it was. Your photos, edits and albums are untouched.")


def main():
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(errors="replace", line_buffering=True)
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    default = Path(os.environ["LOCALAPPDATA"]) / "darktable" if os.name == "nt" else None
    ap.add_argument("config_dir", nargs="?", type=Path, default=default, help="darktable's settings folder")
    ap.add_argument("--only", default=DEFAULT_PARTS, help="parts to install (default: %(default)s)")
    ap.add_argument("--undo", action="store_true", help="put the settings back as they were")
    ap.add_argument("--darktable", type=Path, help="darktable's program folder, if it isn't found")
    ap.add_argument("--force", action="store_true",
                    help="ignore darktable's lock files and version")
    a = ap.parse_args()
    if a.config_dir is None:
        ap.error("pass the darktable config folder")
    cfg = a.config_dir
    parts = set(a.only.split(","))
    unknown = parts - set(DEFAULT_PARTS.split(",")) - {"gpu"}
    if unknown:
        ap.error(f"unknown part: {', '.join(sorted(unknown))}")
    darktable, version = (a.darktable, None) if a.darktable else find_darktable()
    if not (cfg / "data.db").exists():
        sys.exit(f"No darktable settings in {cfg}.\n" +
                 ("Start darktable once, close it, then run this again." if darktable else
                  "Install darktable 5.8 from darktable.org, start it once, close it, then run this again."))
    if version and not version.startswith(VERSION) and not a.undo and not a.force:
        sys.exit(f"This is made for darktable {VERSION}, and you have {version}. Nothing was changed. "
                 "(--force installs it anyway.)")
    if not a.force:
        check_closed(cfg)
    if a.undo and not (cfg / RECORD).exists():
        undo(cfg)                                              # says that there is nothing to undo

    stamp = time.strftime("%Y%m%d-%H%M%S")
    bak, n = cfg / f"backup-{stamp}", 1
    while bak.exists():
        bak, n = cfg / f"backup-{stamp}-{n}", n + 1
    record = Record(cfg)                                       # looks at the older backups only
    bak.mkdir()
    for f in BACKED_UP:
        if (cfg / f).exists():
            shutil.copy2(cfg / f, bak / f)
    print(f"backup: {bak}")
    if a.undo:
        undo(cfg)
        return

    try:
        rc = {}
        if "lightroom" in parts:
            edit_db(cfg, add_presets)
            print(f"  data.db: presets '{PRESET}' and '{TOOLS_PRESET}' written")
            apply_shortcuts(cfg, record)
            rc.update(read_conf(CONF / "lightroom.conf"))
        if "plugins" in parts:
            rc.update(read_conf(CONF / "plugins.conf"))
        if "layout" in parts:
            set_rc(cfg, read_conf(CONF / "theme.conf"), record, "darktablerc-common")
        if "panel" in parts:
            rc.update(install_panel(cfg))
        if "layout" in parts:
            rc.update(install_layout(cfg))
        if "gpu" in parts:
            rc.update(read_conf(CONF / "gpu-9060xt.conf"))
        if rc:
            set_rc(cfg, rc, record)
        if "names" in parts:
            names = install_names(darktable, record)
            if names:
                set_rc(cfg, names, record, "darktablerc-common")
    finally:
        record.save()                                          # also after an error: undo needs it
    print("done. Start darktable to use it.")


if __name__ == "__main__":
    main()
