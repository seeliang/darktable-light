#!/usr/bin/env bash
# Single entry point for all tests in darktable-light.
#   tests/run.sh --help
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)

usage() {
  cat <<'EOF'
Usage: tests/run.sh TEST [TEST...]
       tests/run.sh TEST [FOLDER PHOTO...]   (for layout, panels, auto, basic_plus)

Groups:
  fast         settings + lua (no darktable window)
  all          all automated tests below (skips opt-in tests)

Offline / syntax:
  settings     installer screen-size & settings test (Python, works without WSL)
  lua          Lua syntax check, lost names + turns.lua scheduler test (WSL + darktable Lua)

Automated darktable tests (WSL, darktable closed):
  window       strip, bar, compare, window, guard, freeze, leave, full, keys, edit_keys
  layout       panels, tools, mask, brush, linear, range, color, switch
  panels       collections, deleted
  pages        Favorites and Presets, extras, onphoto, reset, eye, remove, versions, geometry, crop, paste, info, presets, dialogs, editor
  install      install.cmd, upgrade (with OLD=<ref>), undo.cmd

Opt-in / skipped in 'all' (run by name):
  look         screenshots of Library and Edit for visual review
  size         screenshots at another window size (use W, H, DPI)
  close        17x close stress test (~5 min)
  auto         Auto button on photos (auto_stress for photo-switching stress)
  basic_plus   every slider and switch; requires FOLDER PHOTO (real RAW photo)

Options (env vars):
  OUT=DIR      save screenshots and logs here
  BREAK=NAME   for guard: break plugin NAME (or -NAME to delete it)
  W= H= DPI=   window size and DPI (96 = 100%, 192 = 200%)
  OLD=REF      for install: test upgrading from git ref OLD
  RC=LINES     extra darktablerc lines; RC_COMMON= for darktablerc-common
  WATCH=1      attach crash-watch.ps1 (writes crash.txt on access violation)
  DEBUG=FLAGS  darktable -d flags (e.g. "undo masks")
  LIMIT=SEC    seconds per darktable start
EOF
}

if [ $# -eq 0 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
  usage
  exit 0
fi

is_known() {
  case "$1" in
    fast|all|settings|lua|install|auto|auto_stress|basic_plus|\
    look|size|strip|bar|compare|window|guard|freeze|leave|full|keys|edit_keys|close|\
    panels|tools|mask|brush|linear|range|color|switch|\
    collections|deleted|pages|extras|onphoto|reset|eye|remove|versions|geometry|crop|paste|info|presets|dialogs|editor) return 0 ;;
    *) return 1 ;;
  esac
}

require_wsl() {
  if ! command -v wslpath >/dev/null 2>&1 || ! command -v cmd.exe >/dev/null 2>&1; then
    echo "FAIL	'$1' requires WSL with Windows cmd.exe / darktable" >&2
    return 1
  fi
}

run_one() {
  local name="$1"; shift
  local multi="${RUN_MULTI:-0}"
  echo "=== $name ==="

  if [ "$name" = "settings" ]; then
    python3 "$REPO/tests/settings_test.py"
    return $?
  fi

  require_wsl "$name" || return 1

  if [ "$name" = "install" ]; then
    (
      if [ "$multi" = "1" ]; then export OUT="$BASE_OUT/$name"; fi
      "$REPO/tests/win/install.sh"
    )
    return $?
  fi

  (
    if [ "$multi" = "1" ]; then export OUT="$BASE_OUT/$name"; fi
    . "$REPO/tests/win/bench.sh"

    case "$name" in
      lua)
        bench_new lua
        cp -r "$REPO/lua/lightroom" "$T/"
        cp "$REPO"/tests/*.lua "$REPO"/tests/win/*.lua "$T/"
        files=(); while read -r f; do files+=("$(wslpath -w "$f")"); done < <(find "$T" -name '*.lua')
        if ps1 lua.ps1 "${DT_EXE%\\*}" check "${files[@]}" > "$T/check.txt"; then
          echo "PASS	no syntax errors in ${#files[@]} files"
        else
          grep -v '^ok' "$T/check.txt" | sed 's/^/FAIL	/'
          exit 1
        fi
        printf '%s\n' "${files[@]}" > "$T/files.txt"
        c=0
        WSLENV=${WSLENV:+$WSLENV:}NAMES_FILES NAMES_FILES="$T_WIN\\files.txt" ps1 lua.ps1 "${DT_EXE%\\*}" run "$T_WIN\\names_test.lua" || c=1
        ps1 lua.ps1 "${DT_EXE%\\*}" run "$T_WIN\\turns_test.lua" || c=1
        ps1 lua.ps1 "${DT_EXE%\\*}" run "$T_WIN\\preset_test.lua" || c=1
        exit $c
        ;;

      look|size|strip|bar|compare|window|guard|freeze|leave|full|keys|edit_keys|close|pages|extras|onphoto|reset|eye|remove|versions|geometry|crop|paste|info|presets|dialogs|editor)
        bench_new window
        bench_settings Garden Holiday
        BREAK=${BREAK:-}
        bench_rc ui_last/window_w=${W:-1700} ui_last/window_h=${H:-1000} ${DPI:+screen_dpi_overwrite=$DPI} \
          "lua/probe/part=$name" "lua/probe/broken=$BREAK" \
          lua/probe/star_x=${STAR_X:-661} lua/probe/star_y=${STAR_Y:-975}
        bench_install lightroom,panel,layout
        case $BREAK in
          '') ;;
          -*) rm "$T/config/lua/lightroom/${BREAK#-}.lua" ;;
          *) echo 'error("broken on purpose")' > "$T/config/lua/lightroom/$BREAK.lua" ;;
        esac
        cp "$REPO/config/shortcuts-lightroom.txt" "$T/config/"
        bench_photos drawn
        if [ "$name" = editor ]; then
          cp "$T/img/lake-1.jpg" "$T/img/Zürich 100% & Söhne.jpg"; ps1 program.ps1 "$T_WIN\\config"
        fi
        PROBE=probe_window.lua
        case $name in pages|extras|onphoto|reset|eye|remove|versions|geometry|crop|paste|info|presets|dialogs|editor) PROBE=probe_pages.lua;; esac
        case $name in versions|presets|eye) bench_rc 'write_sidecar_files=after edit';; esac
        [ "$name" != close ] || { PROBE=probe_close.lua; bench_rc 'write_sidecar_files=after edit'; }
        bench_run "$REPO/tests/$PROBE"
        ;;

      panels|tools|mask|brush|linear|range|color|switch)
        bench_new layout
        bench_settings "aa test" "bb test"
        bench_rc ui_last/window_w=2400 ui_last/window_h=1500 "lua/probe/part=$name"
        bench_install lightroom,panel,layout
        echo "F12=views/darkroom/undo" >> "$T/config/shortcutsrc"
        if [ $# -gt 0 ]; then bench_photos "$@"; else bench_photos drawn; fi
        bench_run "$REPO/tests/probe_layout.lua"
        ;;

      collections|deleted)
        bench_new "$name"
        bench_settings
        bench_rc 'plugins/darkroom/workflow=scene-referred (AgX)' ask_before_delete=false \
          "plugins/lighttable/lightroom_$name/expanded=TRUE" ui_last/window_w=2400 ui_last/window_h=1500 \
          "lua/probe/part=$name"
        bench_install lightroom,panel,layout
        if [ $# -gt 0 ]; then bench_photos "$@"; else bench_photos drawn; fi
        bench_run "$REPO/tests/probe_panels.lua"
        rc=$?
        bench_shot screen
        return $rc
        ;;

      auto|auto_stress)
        bench_new auto
        bench_settings "aa test" "bb test"
        part=auto
        [ "$name" != auto_stress ] || part=stress
        [ -z "${PART:-}" ] || part=$PART
        bench_rc ui_last/window_w=2400 ui_last/window_h=1500 "lua/probe/part=$part"
        bench_install lightroom,panel,layout
        echo "F12=views/darkroom/undo" >> "$T/config/shortcutsrc"
        if [ $# -gt 0 ]; then bench_photos "$@"; else bench_photos drawn; fi
        bench_run "$REPO/tests/probe_auto.lua"
        ;;

      basic_plus)
        [ $# -eq 2 ] || { echo "usage: $0 basic_plus FOLDER PHOTO" >&2; exit 1; }
        bench_new basic
        bench_settings
        bench_lua basic_plus.lua
        rc_extra=${RC:-${PROBE_RC:-}}
        rc_common=${RC_COMMON:-${PROBE_RC_COMMON:-}}
        bench_rc 'plugins/darkroom/workflow=scene-referred (AgX)' plugins/darkroom/histogram/panel_position=right \
          plugins/darkroom/lightroom_basic_plus/expanded=TRUE ui_last/window_x=0 ui_last/window_y=0 \
          ui_last/window_w=3800 ui_last/window_h=2000 ${rc_extra:+"$rc_extra"}
        [ -z "$rc_common" ] || printf '%s\n' "$rc_common" >> "$T/config/darktablerc-common"
        bench_photos "$1" "$2"
        LIMIT=${LIMIT:-300} OPEN="img\\$2" bench_run "$REPO/tests/probe_basic_plus.lua"
        rc=$?
        bench_shot screen
        return $rc
        ;;
    esac
  )
}

tests=()
photo_args=()
used_all=0

if [ "$1" = "basic_plus" ]; then
  tests=("basic_plus")
  photo_args=("${@:2}")
elif [ $# -gt 1 ] && ! is_known "$2"; then
  tests=("$1")
  photo_args=("${@:2}")
else
  for arg in "$@"; do
    case "$arg" in
      fast) tests+=(settings lua) ;;
      all)
        used_all=1
        tests+=(settings lua strip pages extras onphoto reset eye remove versions geometry crop paste info presets dialogs editor bar compare window guard freeze leave full keys edit_keys \
                panels tools mask brush linear range color switch \
                collections deleted install)
        ;;
      *) tests+=("$arg") ;;
    esac
  done
fi

for t in "${tests[@]}"; do
  if ! is_known "$t"; then
    echo "Unknown test: $t (run '$0 --help' for usage)" >&2
    exit 1
  fi
done

RUN_MULTI=0
if [ "${#tests[@]}" -gt 1 ]; then
  RUN_MULTI=1
  BASE_OUT=${OUT:-$(mktemp -d)}
  mkdir -p "$BASE_OUT"
fi

passed=0
failed=0
for t in "${tests[@]}"; do
  if run_one "$t" "${photo_args[@]}"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
  fi
done

if [ "$used_all" = "1" ]; then
  echo ""
  echo "SKIP	opt-in/disabled in 'all': look, size, close (~5 min), auto, basic_plus (needs RAW)"
  echo "	run by name, e.g.: tests/run.sh close  or  tests/run.sh basic_plus FOLDER PHOTO"
fi

if [ "$((passed + failed))" -gt 1 ]; then
  echo ""
  echo "Summary: $passed passed, $failed failed"
  [ -z "${BASE_OUT:-}" ] || echo "Logs and pictures: $BASE_OUT"
fi

[ "$failed" -eq 0 ]
