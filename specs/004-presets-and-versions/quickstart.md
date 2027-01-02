# Quickstart: check Presets and Versions

Needs WSL with darktable 5.8.0 closed.

| Check | Command | Expect |
|---|---|---|
| Fast offline & syntax | `tests/run.sh fast` | no Lua syntax errors; `turns` and `settings` pass |
| Strip, Presets, Versions, Favorites, Original | `tests/run.sh strip` | all pages open, create/apply/delete preset, create/rename/delete version, favorites sync, `\` snapshots original |
| Bar (`Copy…`) | `tests/run.sh bar` | `Copy…` button present and all bar checks pass |
| Keys & visual check | `tests/run.sh keys edit_keys look` | all keys pass and screenshots show updated strip & bar |
