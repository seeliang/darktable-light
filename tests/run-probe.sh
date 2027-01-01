#!/usr/bin/env bash
# Test every slider and switch of lua/lightroom/basic_plus.lua in a throw-away darktable.
#   tests/run-probe.sh 'G:\My Drive\photos' _DSC9540.ARW
# PROBE_RC=$'key=value\nkey=value' adds settings, PROBE_RC_COMMON the same for darktablerc-common
# (the interface language, for example). More options: tests/win/bench.sh
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); . "$REPO/tests/win/bench.sh"
[ $# = 2 ] || { echo "usage: $0 FOLDER PHOTO"; exit 1; }
bench_new basic
bench_settings
bench_lua basic_plus.lua
bench_rc 'plugins/darkroom/workflow=scene-referred (AgX)' plugins/darkroom/histogram/panel_position=right \
  plugins/darkroom/lightroom_basic_plus/expanded=TRUE ui_last/window_x=0 ui_last/window_y=0 \
  ui_last/window_w=3800 ui_last/window_h=2000 ${PROBE_RC:+"$PROBE_RC"}
[ -z "${PROBE_RC_COMMON:-}" ] || printf '%s\n' "$PROBE_RC_COMMON" >> "$T/config/darktablerc-common"
bench_photos "$1" "$2"
LIMIT=${LIMIT:-300} OPEN="img\\$2" bench_run "$REPO/tests/probe_basic_plus.lua"
bench_shot screen
