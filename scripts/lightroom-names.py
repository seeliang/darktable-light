#!/usr/bin/env python3
"""Build darktable's "en@lightroom" interface language: Lightroom names for darktable labels.

  python3 scripts/lightroom-names.py [DARKTABLE_DIR] [--check]

DARKTABLE_DIR is the darktable program folder; by default it is looked up in
Windows' list of installed programs. The script reads darktable's shipped
share/locale/en@truecase/LC_MESSAGES/darktable.mo (sentence-case English),
applies the renames in config/lightroom-names.txt and writes
share/locale/en@lightroom/LC_MESSAGES/darktable.mo. Pick it in darktable:
preferences > general > interface language > en@lightroom, then restart.
Run it again after a darktable update (an update can replace share/locale).

  --check   print what would change, write nothing
"""
import argparse, struct, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))   # missing in the small Python of install.cmd
from apply import find_darktable

REPO = Path(__file__).resolve().parent.parent
NAMES = REPO / "config" / "lightroom-names.txt"


def read_mo(path):
    data = path.read_bytes()
    magic = struct.unpack("<I", data[:4])[0]
    order = "<" if magic == 0x950412DE else ">"
    _, n, o_off, t_off = struct.unpack(order + "4I", data[4:20])
    entries = []
    for i in range(n):
        ol, oo = struct.unpack(order + "2I", data[o_off + 8 * i: o_off + 8 * i + 8])
        tl, to = struct.unpack(order + "2I", data[t_off + 8 * i: t_off + 8 * i + 8])
        entries.append((data[oo:oo + ol], data[to:to + tl]))
    return entries


def write_mo(path, entries):
    entries = sorted(entries, key=lambda e: e[0])
    n = len(entries)
    o_off, t_off = 28, 28 + 8 * n
    s_off = t_off + 8 * n
    keys = b"".join(k + b"\0" for k, _ in entries)
    vals = b"".join(v + b"\0" for _, v in entries)
    o_tab, t_tab, pos = [], [], s_off
    for k, _ in entries:
        o_tab.append(struct.pack("<2I", len(k), pos)); pos += len(k) + 1
    for _, v in entries:
        t_tab.append(struct.pack("<2I", len(v), pos)); pos += len(v) + 1
    head = struct.pack("<7I", 0x950412DE, 0, n, o_off, t_off, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(head + b"".join(o_tab) + b"".join(t_tab) + keys + vals)


def read_names():
    names = {}
    for line in NAMES.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        k, v = (s.strip() for s in line.split("=", 1))
        names[k.encode()] = v.encode()
    return names


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("darktable_dir", nargs="?", type=Path)
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.darktable_dir is None:
        a.darktable_dir = find_darktable()[0] or sys.exit("darktable wasn't found: pass its folder")
    locale = a.darktable_dir / "share" / "locale"
    src = locale / "en@truecase" / "LC_MESSAGES" / "darktable.mo"
    if not src.exists():
        sys.exit(f"{src} not found: is {a.darktable_dir} the darktable folder?")
    names = read_names()
    entries, hits = [], {k: 0 for k in names}
    for key, val in read_mo(src):
        if key == b"":
            val = val.replace(b"Language: en@truecase", b"Language: en@lightroom")
        elif b"\0" not in key:                         # skip plural entries
            msgid = key.split(b"\x04", 1)[-1]          # drop a msgctxt
            if msgid in names:
                val = names[msgid]
                hits[msgid] += 1
        entries.append((key, val))
    for k, v in names.items():                         # strings en@truecase leaves as they are
        if hits[k] == 0:
            entries.append((k, v))
            hits[k] = 1
    for k, v in names.items():
        print(f"  {k.decode():24} -> {v.decode()}")
    if a.check:
        return
    dst = locale / "en@lightroom" / "LC_MESSAGES" / "darktable.mo"
    try:
        write_mo(dst, entries)
    except PermissionError:
        sys.exit("No permission to write in darktable's folder. For Lightroom's names, right-click "
                 "install.cmd and choose 'Run as administrator'.")
    print(f"wrote {dst} ({len(entries)} strings). In darktable: preferences > general > "
          "interface language > en@lightroom, then restart.")


if __name__ == "__main__":
    main()
