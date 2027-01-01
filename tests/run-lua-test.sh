#!/usr/bin/env bash
# Every Lua file: no syntax errors. lib/turns.lua: the jobs really take turns (turns_test.lua).
# Uses the Lua that comes with darktable; darktable itself isn't started.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); . "$REPO/tests/win/bench.sh"
bench_new lua
cp -r "$REPO/lua/lightroom" "$T/"; cp "$REPO"/tests/*.lua "$REPO"/tests/win/*.lua "$T/"
files=(); while read -r f; do files+=("$(wslpath -w "$f")"); done < <(find "$T" -name '*.lua')
if ps1 lua.ps1 "${DT_EXE%\\*}" check "${files[@]}" > "$T/check.txt"; then echo "PASS	no syntax errors in ${#files[@]} files"; else grep -v '^ok' "$T/check.txt" | sed 's/^/FAIL	/'; fi
ps1 lua.ps1 "${DT_EXE%\\*}" run "$T_WIN\\turns_test.lua"
