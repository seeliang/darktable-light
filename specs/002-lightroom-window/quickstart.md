# Quickstart: check the Lightroom window

Needs WSL, and darktable 5.8.0 on Windows, closed. The scripts use a throwaway darktable with its own settings and drawn photos. Each takes about a minute and prints PASS or FAIL; `OUT=folder` keeps the pictures.

| # | Run | Expect | Covers |
|---|---|---|---|
| 1 | `tests/run-lua-test.sh` | no syntax errors; jobs take turns | FR-026 |
| 2 | `PART=look tests/run-window-probe.sh` | in the pictures only what the spec's tables list | SC-001, FR-006, 011, 013, 020 |
| 3 | `PART=strip tests/run-window-probe.sh` | every icon opens its page or panel and is highlighted | FR-001 to 005, 016 |
| 4 | `PART=bar tests/run-window-probe.sh` | every button works, undo too | FR-007 to 010, 027 |
| 5 | `PART=freeze tests/run-window-probe.sh` | no freeze, every press counts | FR-026 |
| 6 | `PART=leave tests/run-window-probe.sh` | no crash when Edit is closed right after a photo was opened | FR-026 |
| 7 | `PART=guard tests/run-window-probe.sh`, then also with `BREAK=bar`, `BREAK=-basic_plus`, `BREAK=layout`, `BREAK=lib/turns` | darktable's bars are back within 15 seconds in both views | FR-014, SC-003 |
| 8 | `PART=window tests/run-window-probe.sh` | "Show all darktable panels" works and is remembered | FR-015 |
| 9 | `PART=full tests/run-window-probe.sh` | normal window after closing darktable in full screen | FR-017 |
| 10 | `PART=keys tests/run-window-probe.sh`, and with `PART=edit_keys` | the keys without Ctrl, Shift and Alt work; all lines are kept | FR-018, 028, SC-006 |
| 11 | `PART=size` with `W=1366 H=768 DPI=96`, `W=1920 H=962 DPI=144` (a common laptop), `W=1920 H=1040 DPI=96`, `W=3800 H=2000 DPI=192` | in the pictures all buttons are there; Light and Color fit together | FR-012, 024, SC-004 |
| 12 | `tests/run-install-test.sh`, and with `OLD=c81d0be`; `python3 tests/settings_test.py` | same result twice, same as an upgrade, undo brings everything back, and the right settings on small screens | FR-021, 022, 024, SC-007 |
| 13 | `PART=close tests/run-window-probe.sh` (about five minutes) | darktable is closed 17 times at different moments. Each time it ends properly and keeps its settings and the last edit | FR-026 |
| 14 | by hand: the keys with Ctrl, Shift and Alt from the spec's table | as in the table | FR-018 |

The first feature: `tests/run-layout-probe.sh drawn` with `PART=panels`, `tools`, `mask`, `brush`, `linear`, `range`, `color`, and with `PROBE=switch PART=click`.
