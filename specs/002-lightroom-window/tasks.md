# Tasks: The Lightroom Window

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/ui.md](./contracts/ui.md)

Done means built and tested in a throwaway darktable; it comes to `main` in small commits. Tasks marked "by hand" need the project owner.

## Setup

- [x] T001 [P] Icons in `lua/lightroom/icons/*.svg`: the strip, the bar, stars, five label colors
- [x] T002 [P] Test bench `tests/run-window-probe.sh` with drawn photos, pictures of lists, a retry after darktable's random start crash; `tests/run-layout-probe.sh` stops its darktable reliably

## Foundation: jobs take turns (blocks all stories)

- [x] T003 `lua/lightroom/lib/turns.lua`: `job`, `nap`, `outside`, `alone`, and the pause after a photo opens
- [x] T004 All jobs and callbacks of `lua/lightroom/basic_plus.lua` take turns; Auto lets others in while it measures
- [x] T005 [P] The same in `lua/lightroom/layout.lua`, `collections.lua` and `deleted.lua`
- [x] T006 `scripts/apply.py` copies and removes `lib` and `icons`; the first feature's tests pass

## Story 1: Icons at the right edge (P1)

**Test on its own**: open a photo in Edit, press every icon twice.

- [x] T007 [US1] Strip in `lua/lightroom/basic_plus.lua`: icons in the spec's order, one page at a time, highlight; title of the panel invisible (`config/hide-darktable.css`)
- [x] T008 [US1] Pages for Crop, Remove, Masking and Perspective with name, hint and Done; Perspective is opened from Geometry
- [x] T009 [US1] Versions, Keywords, Info and History open their panel; states `hidden` and `off` in `config/layout.conf` and `scripts/apply.py`
- [x] T010 [US1] Page "…": show all panels, preferences, reset, one section at a time, vectorscope, second window

## Story 2: The bar (P1)

**Test on its own**: every button in both views, with darktable's bars still visible.

- [x] T011 [US2] `lua/lightroom/bar.lua`: groups, view buttons, Filter, sort order, stars, label, reject
- [x] T012 [US2] Copy settings, Paste, zoom, filmstrip, thumbnail size, Edit
- [x] T013 [US2] The bar follows the photo, the view and the filter (data-model.md, Bar state)
- [x] T014 [US2] Freeze test in `tests/probe_window.lua`: 60 rounds of star and label next to the busy panel, and quick presses

## Story 3: A dark window with nothing else in it (P1)

**Test on its own**: a picture of each view; then a broken setup.

- [x] T015 [P] [US3] `config/theme.conf`: dark theme, compact; colors in `config/hide-darktable.css`
- [x] T016 [US3] darktable's bars hidden in `config/layout-settings.conf` for every way of showing photos; its buttons under the photo, title icons and hints in `config/hide-darktable.css`
- [x] T017 [US3] `lua/lightroom/layout.lua` switches bars and panels together, keeps the choice, has no panel of its own; hidden panels are folded and invisible (data-model.md, Window state and Panel rule)
- [x] T018 [US3] "…" in the Library's bar
- [x] T019 [US3] `lua/lightroom/guard.lua`; test with each plugin broken in turn, and one switched off while darktable runs

## Story 4: Lightroom's keys (P2)

**Test on its own**: every key in the spec's table.

- [x] T020 [US4] Actions in `basic_plus.lua` and `layout.lua` as in contracts/ui.md; full screen with its state undone at the next start (data-model.md, Full screen)
- [x] T021 [US4] `config/shortcuts-lightroom.txt`: new keys, darktable's clashing ones off, our old ones dropped
- [x] T022 [US4] Check that darktable keeps every line of ours after a clean close (a test can't press keys with Ctrl, Shift or Alt)

## Story 5: Names and stars in the grid (P3)

- [x] T023 [US5] Overlay settings in `config/layout-settings.conf`

## Finish

- [ ] T024 Undo removes everything; `tests/run-install-test.sh` covers the new files, theme and keys; upgrade from the version before
- [ ] T025 Pictures at 1366 x 768, 1920 x 1080 and a large window; Light and Color fit together; time of the start before and after
- [x] T026 All tests of the first feature, adapted to the new window
- [ ] T027 Docs: `README.md`, `docs/lightroom-interface.md` (hidden things, keys and their new places), `docs/basic-plus.md`, roadmap, log, notes
- [ ] T028 Install in the owner's darktable after a backup
- [ ] T029 By hand: keys, buttons, a day of normal use (owner)

## Order

- T003 to T006 come first. Stories 1 and 2 don't depend on each other. Story 3 needs both, because hiding darktable's bars is only safe when ours work. Story 4 needs Story 1 for the mask keys. Story 5 is independent.
- `[P]` tasks touch different files and can be done in any order.
- First useful version: Stories 1 to 3 together.
