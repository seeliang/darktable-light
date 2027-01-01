# Tasks: Lightroom Layout

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md)

Done means tested in a throwaway darktable. Tasks marked "by hand" need the project owner.

## Library layout and switch (Stories 2, 3)

- [x] T001 Panel rules in `config/layout.conf` and `config/layout-settings.conf`
- [x] T002 `layout` part in `scripts/apply.py`
- [x] T003 [US3] Show-all switch in `lua/lightroom/layout.lua`
- [x] T004 [US2] Labels "Albums" and "Deleted" in `collections.lua` and `deleted.lua`

## Edit (Story 1)

- [x] T005 [US1] Sliders address the first copy of a module in `lua/lightroom/basic_plus.lua`
- [x] T006 [US1] Sections light to geometry, with curve, mixer and grading inside; old section names mapped
- [x] T007 [US1] Tool row: crop, remove, masking, geometry
- [x] T008 [US1] Preset `lightroom-tools`; `lightroom-like` stays available

## One click (Story 5)

- [x] T009 [US5] Actions apply to the selected photo
- [x] T010 [US5] One click opens a photo in Edit

## Names and keys (Story 4)

- [x] T011 [US4] E, D, Ctrl+1 to Ctrl+6 in `config/shortcuts-lightroom.txt`
- [x] T012 Panel names in `config/lightroom-names.txt`

## Checks

- [x] T013 `tests/run-layout-probe.sh` with parts panels and tools
- [x] T014 Existing tests for all three panels pass
- [x] T015 Export of already edited photos is identical before and after
- [x] T016 Installing twice gives the same settings; restoring the backup gives the old ones
- [x] T017 Docs: what is hidden, how to show it, new keys
- [x] T018 Install in the owner's darktable (ask first)
- [x] T019 By hand: real clicks, E, G, D, V, Ctrl+2, crop with a real mouse (owner, 2026-12-31; masking failed, see T021)
- [x] T020 Place of Auto, B&W and Profile, from Adobe's Academy guide "Editing Foundations": B&W next to Auto at the top, Profile right above Light
- [x] T033 Order of the tool icons in the real Lightroom app: Crop, Remove, Masking, as built (source: Lightroom Queen, November 2026). In Lightroom 10 they are icons at the right edge, see the [roadmap](../../docs/lightroom-roadmap.md)

## From the hands-on review

- [x] T021 Masking: few controls in the Edit panel, darktable's mask panel out of sight
- [x] T023 Masking after Lightroom's Masks panel (replaces T021)
- [x] T022 Install T023 in the owner's darktable (2026-12-31 20:25)
- [ ] T024 Masking by hand (owner)
- [x] T027 A tool takes over the column (Crop, Remove, Geometry, with Done); no module list or tabs below the panel; names aligned left; C, R and Q open these tools
- [x] T028 Install T027 in the owner's darktable (2026-12-31)
- [x] T029 While masking, darktable's "Color grading" rows no longer show below the panel
- [x] T034 Panel names: Add photos, All photos, Remove, Geometry; Reset panel at the bottom
- [x] T032 Install T029 and T034 in the owner's darktable (2026-12-31)
- [x] T035 Temp, Tint and Hue for masks (`PART=color`); B&W on its own row (owner)
- [x] T037 Albums: filling the list at the start no longer switches the Library to the first album (`PART=panels`)
- [x] T036 Installed T035 and T037 2026-12-31 22:48
- [x] T030 Color Range and Luminance Range masks (`PART=range`)
- [x] T031 Install T030 in the owner's darktable (2026-12-31)
- [x] T025 Find why darktable sometimes closes when switching photos: the module order panel, after "Show all" and "Hide"
- [x] T026 Install the T025 fix in the owner's darktable (2026-12-31)

## Ready for other people (Constitution, Principle IV)

- [x] T038 `install.cmd` and `undo.cmd`; darktable is found by itself; graphics card settings left out; Python downloaded on request
- [x] T039 Undo puts back only our settings (`darktable-light.json`), so albums keep their tags
- [x] T040 `tests/run-install-test.sh`: install and undo on brand-new settings (14 checks)
- [x] T041 JPG photos show the profile Original instead of a warning; Edit's right column is wide enough for the tool names
- [x] T042 README for new users; the owner's notes moved to `docs/development-log.md`
- [x] T043 License: GPL-3.0 or later, like darktable (owner)
- [x] T045 Downloaded files: the steps avoid Windows' security warning; starting from inside the ZIP gives a clear message
- [ ] T044 Try it on another person's computer

## Asked for on 2027-01-01

- [x] T046 Auto sets Exposure, Contrast, Highlights, Shadows, Whites and Blacks from the photo
- [x] T047 Clicking a photo in Edit's strip doesn't move it to the middle
