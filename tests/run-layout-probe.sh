#!/usr/bin/env bash
# Albums, panels, tools and masks (specs/001-lightroom-layout) in a throw-away darktable that
# was set up by the real installer, with copies of the photos, or with drawn ones.
#   tests/run-layout-probe.sh 'G:\My Drive\photos' _DSC9541.ARW _DSC9540.ARW
#   tests/run-layout-probe.sh drawn
# PART=panels (default: albums, panels, one click), tools (crop, sliders), mask, brush, linear,
# range or color. PROBE=switch, auto or start runs another probe. More options: tests/win/bench.sh
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); . "$REPO/tests/win/bench.sh"
[ $# -gt 0 ] || { echo "usage: $0 FOLDER PHOTO..., or: $0 drawn"; exit 1; }
bench_new layout
bench_settings "aa test" "bb test"
bench_rc ui_last/window_w=2400 ui_last/window_h=1500 "lua/probe/part=${PART:-panels}"
bench_install lightroom,panel,layout       # not "names": they are written into darktable's own folder
echo "F12=views/darkroom/undo" >> "$T/config/shortcutsrc"
bench_photos "$@"
bench_run "$REPO/tests/probe_${PROBE:-layout}.lua"
