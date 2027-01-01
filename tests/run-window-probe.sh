#!/usr/bin/env bash
# Test the Lightroom window (specs/002-lightroom-window) in a throw-away darktable with drawn
# photos, set up by the real installer.
#   PART=leave tests/run-window-probe.sh
# freeze   stars and labels while the Edit panel is busy
# leave    Edit closed right after a photo was opened
# close    darktable is closed 17 times, at different moments: it must end properly, and keep its
#          settings and the last edit
# W and H set the size of the window, DPI the size of everything in it (96 is 100 % in
# Windows, 192 is 200 %). More options: tests/win/bench.sh
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); . "$REPO/tests/win/bench.sh"
PART=${PART:-leave}
bench_new window
bench_settings Garden Holiday
bench_rc ui_last/window_w=${W:-1700} ui_last/window_h=${H:-1000} ${DPI:+screen_dpi_overwrite=$DPI} \
  "lua/probe/part=$PART"
bench_install lightroom,panel,layout       # not "names": they are written into darktable's own folder
bench_photos drawn
PROBE=probe_window.lua
[ "$PART" != close ] || { PROBE=probe_close.lua; bench_rc 'write_sidecar_files=after edit'; }
bench_run "$REPO/tests/$PROBE"
