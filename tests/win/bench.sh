# Shared by the test scripts (source it): a throw-away darktable with its own settings and
# cache and an in-memory library, in %TEMP%\dtl-test-NAME. It is deleted at the end; your own
# darktable and photos aren't touched.
#
#   bench_new NAME           an empty settings folder
#   bench_settings ALBUM...  darktable's own presets, default keys, your language; these albums
#   bench_rc LINE...         add settings (the last line of a key wins)
#   bench_install PARTS      run the real installer
#   bench_lua FILE...        copy single plugins instead
#   bench_photos drawn | FOLDER FILE...    drawn photos, or copies of these (Windows folder)
#   bench_run PROBE.lua      start darktable with this probe and serve it, until it writes DONE
#
# What a probe can do, with files in its settings folder:
#   shot_NAME                take a picture of the window; done_NAME appears when it's ready
#   tap_NAME                 a click ("X Y"), a drag ("X Y X2 Y2") or a key ("key CODE N"), see
#                            win/tap.ps1; tapped_NAME appears when it's done
#   probe.txt                its results. First line BEGAN: a crash before it is darktable's own.
#                            Last line DONE; or AGAIN if it quits darktable and wants to be
#                            started once more with the same settings (start.txt counts);
#                            or CLOSE, which is the same, but the window is closed with its X
#                            (CLOSE 2: that takes two clicks)
#
# OUT=folder for pictures and logs, LIMIT=seconds per start, WATCH=1 writes crash.txt (where in
# darktable a crash happened), DEBUG="undo masks" writes more into the log (darktable's -d),
# RC=lines added to darktablerc after installing. An error in a plugin fails the test, unless
# BREAK is set (run-window-probe.sh).
DT_EXE=${DT_EXE:-$(wslpath -w "$(cd "$REPO/scripts" && python3 -B -c 'import apply; print(apply.find_darktable()[0])')/bin/darktable.exe")}
OUT=${OUT:-$(mktemp -d)}; mkdir -p "$OUT"
cd /mnt/c                                            # cmd.exe can't start in a WSL folder
PID=

bench_new() {
  T_WIN="$(cmd.exe /c 'echo %TEMP%' 2>/dev/null | tr -d '\r')\\dtl-test-$1"; T=$(wslpath "$T_WIN")
  USER_CFG=$(wslpath "$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')\\darktable")
  rm -rf "$T"; mkdir -p "$T"/{config/lua/lightroom,cache,img,win}
  cp "$REPO"/tests/win/*.ps1 "$T/win/"
  trap bench_end EXIT; trap 'exit 1' TERM INT
}
bench_end() { bench_stop; for _ in $(seq 16); do rm -rf "$T" 2>/dev/null && break; sleep 0.5; done; }
ps1() { timeout -k 2 25 powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\win\\$1" "${@:2}" </dev/null; }

bench_settings() {
  cp "$USER_CFG/data.db" "$T/config/"
  python3 - "$T/config/data.db" "$@" <<'P'
import sqlite3, sys
d = sqlite3.connect(sys.argv[1])
d.execute("delete from tags")
d.executemany("insert into tags (name) values (?)", [("Collections|" + n,) for n in sys.argv[2:]])
d.commit()
P
  cp "$USER_CFG/shortcutsrc.defaults" "$T/config/shortcutsrc"
  [ ! -f "$USER_CFG/darktablerc-common" ] || cp "$USER_CFG/darktablerc-common" "$T/config/"
  # act_on: the photo you selected, not the one under this computer's real mouse
  bench_rc write_sidecar_files=never ui_last/maximized=FALSE plugins/lighttable/act_on=false
}
bench_rc() { printf '%s\n' "$@" >> "$T/config/darktablerc"; }
bench_install() {
  python3 -B "$REPO/scripts/apply.py" "$T/config" --only "$1" > "$T/install.txt" || { cat "$T/install.txt"; exit 1; }
  [ -z "${RC:-}" ] || bench_rc "$RC"
}
bench_lua() {
  for f in "$@"; do cp "$REPO/lua/lightroom/$f" "$T/config/lua/lightroom/"; done
  for d in lib icons; do [ ! -d "$REPO/lua/lightroom/$d" ] || cp -r "$REPO/lua/lightroom/$d" "$T/config/lua/lightroom/"; done
}
bench_photos() {
  if [ "$1" = drawn ]; then ps1 draw.ps1 "$T_WIN\\img"; return; fi
  for f in "${@:2}"; do cmd.exe /c copy /y "$1\\$f" "$T_WIN\\img\\" >/dev/null </dev/null || { echo "could not copy $f"; exit 1; }; done
}

bench_open() { timeout -k 2 10 tasklist.exe /FI "PID eq $PID" </dev/null | grep -qi darktable; }
bench_stop() {
  [ -n "$PID" ] || return 0
  ! bench_open || timeout -k 2 10 taskkill.exe /F /PID "$PID" >/dev/null 2>&1 </dev/null || true
  PID=; sleep 1
}
bench_start() {
  local more='' d; for d in ${DEBUG:-}; do more+=",'-d','$d'"; done
  rm -f "$T"/{pid,exit,out,err}.txt "$T"/config/{shot,done,tap,tapped}_*
  powershell.exe -NoProfile -Command "\$p = Start-Process -FilePath '$DT_EXE' -PassThru -RedirectStandardError '$T_WIN\err.txt' -RedirectStandardOutput '$T_WIN\out.txt' -ArgumentList @('-d','lua'$more,'--configdir','$T_WIN\\config','--cachedir','$T_WIN\\cache','--library',':memory:','--disable-opencl','--luacmd','${LUACMD:-require(''lightroom/probe'')}','$T_WIN\\${OPEN:-img}'); \$null = \$p.Handle; \$p.Id | Out-File -Encoding ascii '$T_WIN\pid.txt'; \$p.WaitForExit(); '0x{0:x}' -f \$p.ExitCode | Out-File -Encoding ascii '$T_WIN\exit.txt'" >/dev/null 2>&1 </dev/null &
  for _ in $(seq 60); do [ -s "$T/pid.txt" ] && break; sleep 0.25; done
  PID=$(tr -d '\r\n' < "$T/pid.txt")
  if [ -n "${WATCH:-}" ]; then   # see tests/crash-watch.ps1
    cp "$REPO/tests/crash-watch.ps1" "$T/win/"
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$T_WIN\\win\\crash-watch.ps1" "$PID" "$T_WIN\\crash.txt" >/dev/null 2>&1 </dev/null &
  fi
}
bench_log() { cat "$T/out.txt" "$T/err.txt" > "$OUT/$1.log" 2>/dev/null || true; }
bench_shot() { ps1 shot.ps1 "$PID" "$T_WIN\\$1.png" || true; cp "$T/$1.png" "$T/$1"-w*.png "$T/$1"-w.txt "$OUT/" 2>/dev/null || true; }

# serves one start. Sets STATE: done, again, close, closed (by itself), hangs (at the start), slow
bench_serve() {
  local i=0 end=$((SECONDS + ${LIMIT:-100})) f n X Y X2 Y2
  STATE=slow
  while [ $SECONDS -lt $end ]; do
    for f in "$T"/config/shot_*; do
      n=${f##*/shot_}; [ -e "$f" ] && [ ! -e "$T/config/done_$n" ] || continue
      bench_shot "$n"; touch "$T/config/done_$n"
    done
    for f in "$T"/config/tap_*; do
      n=${f##*/tap_}; case $n in '*'|*.tmp) continue;; esac; [ ! -e "$T/config/tapped_$n" ] || continue
      read -r X Y X2 Y2 < "$f" || true
      ps1 tap.ps1 "$PID" "$X" "$Y" $X2 $Y2 || true; touch "$T/config/tapped_$n"
    done
    case $(tail -n 1 "$T/config/probe.txt" 2>/dev/null) in DONE*) STATE=done; return;; AGAIN*) STATE=again; return;; CLOSE*) STATE=close; return;; esac
    if [ $((++i % 8)) = 0 ] && ! bench_open; then sleep 1; STATE=closed; return; fi
    if [ $i -ge 50 ] && [ ! -e "$T/config/probe.txt" ]; then bench_shot hang; STATE=hangs; return; fi
    sleep 0.5
  done
}

# keeps the log, and reports errors of our plugins in it
bench_errors() {
  bench_log darktable-$1
  [ -n "${BREAK:-}" ] || grep "LUA ERROR" "$OUT/darktable-$1.log" | sort | uniq -c | head -5 | sed 's/^ */FAIL	in the log: /' || true
}

bench_run() {
  local start=1 try=1 code
  cp "$1" "$T/config/lua/lightroom/probe.lua"
  mkdir -p "$T/config/lua/lightroom/lib"; cp "$REPO/tests/win/probe_tools.lua" "$T/config/lua/lightroom/lib/"
  while :; do
    echo $start > "$T/config/start.txt"; rm -f "$T/config/probe.txt"
    bench_start; bench_serve
    code=$(cat "$T/exit.txt" 2>/dev/null | tr -d '\r\n' || true)   # no such file while it still runs
    # darktable 5.8 sometimes crashes while it starts, also with its default settings: then once
    # more. But only as long as the test hasn't begun
    if [ ! -s "$T/config/probe.txt" ] && [ $try -lt 3 ] && { [[ $code =~ ^0xc0000(374|005|409)$ ]] || [ $STATE = hangs ]; }; then
      echo "(darktable stopped before the test began: ${code:-it hangs}. Trying again)"
      bench_log stopped-$try
      try=$((try + 1)); bench_stop; continue
    fi
    grep -v '^BEGAN\|^DONE\|^AGAIN\|^CLOSE' "$T/config/probe.txt" 2>/dev/null || true
    case $STATE in
      again|close)
        if [ $STATE = close ]; then
          code=$(tail -n 1 "$T/config/probe.txt" | tr -dc 0-9)
          for _ in $(seq ${code:-1}); do timeout -k 2 10 taskkill.exe /PID "$PID" >/dev/null 2>&1 </dev/null || true; sleep 1; done
        fi
        for _ in $(seq 40); do bench_open || break; sleep 0.5; done
        if bench_open; then echo "FAIL	darktable didn't quit"; break; fi
        for _ in $(seq 10); do [ -s "$T/exit.txt" ] && break; sleep 0.3; done
        code=$(tr -d '\r\n' < "$T/exit.txt" 2>/dev/null || true)
        if [ "$code" != 0x0 ]; then
          echo "FAIL	darktable ended with ${code:-?} when it was closed, so it didn't save its settings"
          cp "$T/crash.txt" "$OUT/crash-$start.txt" 2>/dev/null || true
        fi
        bench_errors $start
        start=$((start + 1)); PID=; continue;;
      closed) echo "FAIL	darktable closed by itself, exit code $code";;
      hangs) echo "FAIL	darktable hangs at startup";;
      slow) echo "FAIL	not finished in time";;
    esac
    bench_errors $start
    [ -s "$T/config/probe.txt" ] || { echo "FAIL	no output; end of darktable's log:"; tail -15 "$OUT/darktable-$start.log"; }
    break
  done
  [ ! -e "$T/crash.txt" ] || cp "$T/crash.txt" "$OUT/"
  echo "pictures and log: $OUT"
}
