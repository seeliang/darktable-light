#!/usr/bin/env bash
# Test a single panel in a throw-away darktable with copies of 3 photos. PROBE=collections
# (default) exports a collection of 2; PROBE=deleted moves, restores and really deletes the copies.
#   tests/run-panel-probe.sh 'G:\My Drive\photos' _DSC9541.ARW _DSC9540.ARW _DSC9539.ARW
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); . "$REPO/tests/win/bench.sh"
PROBE=${PROBE:-collections}
[ $# -gt 0 ] || { echo "usage: $0 FOLDER PHOTO..., or: $0 drawn"; exit 1; }
bench_new "$PROBE"
bench_settings
bench_lua "$PROBE.lua"
bench_rc 'plugins/darkroom/workflow=scene-referred (AgX)' ask_before_delete=false \
  "plugins/lighttable/lightroom_$PROBE/expanded=TRUE" ui_last/window_w=2400 ui_last/window_h=1500 ${PROBE_RC:+"$PROBE_RC"}
python3 -B -c "import sys, pathlib; sys.path.insert(0, '$REPO/scripts'); import apply; c = pathlib.Path('$T/config'); apply.apply_shortcuts(c, apply.Record(c))" >/dev/null
bench_photos "$@"
bench_run "$REPO/tests/${PROBE_FILE:-probe_$PROBE.lua}"
bench_shot screen
echo "files left:"; find "$T/img" -type f -printf '%f %s\n'
