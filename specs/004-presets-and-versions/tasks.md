# Tasks: Presets and Versions

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md)

- [x] T001 Add `lua/lightroom/icons/favorites.svg` and `lua/lightroom/icons/presets.svg`
- [x] T002 Create `lua/lightroom/lib/presets.lua` (Presets page + import preset, Versions page, Favorites page)
- [x] T003 Wire `lib/presets.lua` into `lua/lightroom/basic_plus.lua` (`TOOLS`, `strip`, `whole_stack`, `sync_open`, `poll_once`, `ACTIONS`)
- [x] T004 Add `Copy…` (`copy_parts`) button to `lua/lightroom/bar.lua`
- [x] T005 Bind `Shift+P`, `Shift+V` and `Ctrl+Shift+S` in `config/shortcuts-lightroom.txt`
- [x] T006 Add automated assertions in `tests/probe_window.lua` and verify with `tests/run.sh fast` and `tests/run.sh strip bar keys edit_keys tools look`
- [x] T007 Update `docs/lightroom-roadmap.md`, `docs/lightroom-interface.md`, `docs/basic-plus.md`, and `docs/development-log.md`
- [x] T008 Paste without the crop: `lib/paste.lua`, `lib/style_file.lua`, keys Ctrl+C, Ctrl+V; test `paste`
