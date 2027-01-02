# Quickstart: check Sliders and Crop

Needs WSL with darktable 5.8.0 closed.

| Check | Command | Expect |
|---|---|---|
| Fast offline & syntax | `tests/run.sh fast` | no Lua syntax errors; `turns` and `settings` pass |
| Section order & tools | `tests/run.sh tools` | `section order` includes `calibration` |
| Auto (with Vibrance & Saturation) | `tests/run.sh auto` | measures lightness & saturation, sets sliders gently, idempotent, undoes cleanly |
| Visual inspection | `tests/run.sh look` | `Temp (K)` and `Tint` color tracks visible; `Calibration` folded at bottom |
| Full automated suite | `tests/run.sh all` | all automated tests pass |
