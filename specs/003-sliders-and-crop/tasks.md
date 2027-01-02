# Tasks: Sliders and Crop

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md)

## Phase A: Verified features (US4, US5, US6)

- [x] T001 [US4] Restore `CALIB` (`iop/primaries/*`) in `lua/lightroom/basic_plus.lua`, folded after `geometry`, and include in `reset_panel()`
- [x] T002 [US5] Extend `measure()` and `auto_steps()` in `lua/lightroom/basic_plus.lua` to compute and apply gentle Vibrance and Saturation (skipped in B&W)
- [x] T003 [US6] Add `css_name` (`lr_temp`, `lr_tint`) in `lua/lightroom/basic_plus.lua` and `#lr_temp` / `#lr_tint` bottom gradient bars in `config/hide-darktable.css`
- [x] T004 Update `tests/probe_layout.lua` (`section order` includes `calibration`) and `tests/probe_auto.lua` (logs vibrance & saturation)
- [x] T005 Run `tests/run.sh fast`, `tests/run.sh tools`, `tests/run.sh auto`, and `tests/run.sh look` on WSL to verify Phase A

## Phase B: WSL path discovery + US1, US2, US3

- [x] T006 Verify `iop/temperature/*`, `iop/crop/*`, `iop/flip/*`, and `iop/ashift/*` action paths on WSL darktable 5.8 (`research.md`)
- [x] T007 [US1] Add White Balance preset dropdown + eyedropper button in `Color`, plus `W` shortcut in `config/shortcuts-lightroom.txt`
- [x] T008 [US2] Build dedicated Crop page in `lua/lightroom/basic_plus.lua` (aspect ratio, orientation flip, Straighten, Rotate 90°, Flip H/V, Reset, Done)
- [x] T009 [US3] Add `Aspect`, `Constrain crop`, and Upright buttons (`Auto`, `Level`, `Vertical`, `Full`, `Guided` on `Shift+G`) to `Geometry`
- [x] T010 Add automated assertions for US1–US3 in `tests/probe_window.lua` / `tests/probe_layout.lua` and run `tests/run.sh tools strip edit_keys look`
- [x] T011 Update `docs/basic-plus.md`, `docs/lightroom-roadmap.md`, `docs/lightroom-interface.md`, and `docs/development-log.md`
