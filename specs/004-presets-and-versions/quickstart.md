# Quickstart: check Presets and Versions

Needs WSL with darktable 5.8.0 closed.

| Check | Command | Expect |
|---|---|---|
| Fast offline & syntax | `tests/run.sh fast` | no Lua syntax errors; `turns` and `settings` pass |
| Presets and Favorites | `tests/run.sh pages` | the pages open; create, apply and delete a preset; the favorite sliders change the photo and follow darktable |
| Versions | `tests/run.sh versions` | a new version starts from the current edits; switch, rename, delete |
| Bar (`Copy…`) | `tests/run.sh bar` | `Copy…` button present and all bar checks pass |
| Keys & visual check | `tests/run.sh keys edit_keys look` | all keys pass and screenshots show updated strip & bar |
