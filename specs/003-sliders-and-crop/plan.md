# Implementation Plan: Sliders and Crop

**Branch**: none (`main`) | **Date**: 2027-01-02 | **Spec**: [spec.md](./spec.md)

## Summary

Extends `lua/lightroom/basic_plus.lua`, `config/hide-darktable.css`, and `config/shortcuts-lightroom.txt` with Step 2 of `docs/lightroom-roadmap.md`: Color Calibration (folded at the bottom), Auto with Vibrance and Saturation, Temp/Tint color tracks, and (after WSL darktable 5.8 action-path verification) the White Balance row (`W`), dedicated Crop page, and Upright + Aspect (`Shift+G`).

## Technical Context

**Language/Version**: Lua 5.4 (darktable's), GTK 3 CSS, Python 3 for `apply.py`

**Primary Dependencies**: darktable 5.8.0

**Testing**: `tests/run.sh fast`, `tests/run.sh tools`, `tests/run.sh auto`, `tests/run.sh look`

**Target Platform**: Windows (via WSL test runner)

## Constitution Check

| Question | Answer |
|---|---|
| I. Same content and position as Lightroom? | Yes: Calibration folded at the bottom of Edit, White Balance row at the top of Color, Crop in the Crop page, Upright + Aspect in Geometry, matching Lightroom 10. |
| II. Anything visible that isn't in Lightroom? | No. Crop's darktable module stays out of the way once the Crop page drives its controls (or remains hidden/folded per `research.md`). |
| III. Can a plugin do it? | Yes: Lua (`basic_plus.lua`), CSS (`hide-darktable.css`), and shortcuts (`shortcuts-lightroom.txt`). US4–US6 use already-verified paths; US1–US3 paths are verified on WSL before implementation. |
| IV. Works on another computer? | Yes: no personal paths or machine-specific settings; uses standard darktable 5.8 action paths and CSS. |

Gate: passes.

## Project Structure

```text
lua/lightroom/basic_plus.lua     US4 Calibration, US5 Auto color, US6 Temp/Tint widget names; then US1–US3
config/hide-darktable.css        US6 #lr_temp and #lr_tint gradient bars
config/shortcuts-lightroom.txt   (Phase B) W eyedropper, Shift+G Guided Upright
tests/probe_layout.lua           Update section order check for calibration
tests/probe_auto.lua             Track vibrance & saturation in Auto probe
```

## Order of work

1. **Phase A (verified paths — implement now):**
   - US4: Color Calibration (`CALIB` on `iop/primaries/*`, folded after `geometry`, included in `reset_panel()`).
   - US5: Auto with Vibrance & Saturation (`measure()` saturation percentiles, `auto_steps()` gentle Vibrance/Saturation, toast + tooltip).
   - US6: Temp & Tint color tracks (`css_name` in `basic_plus.lua`, `#lr_temp` / `#lr_tint` in `config/hide-darktable.css`).
   - Update `tests/probe_layout.lua` and `tests/probe_auto.lua`.
2. **Phase B (WSL path discovery, then implement):**
   - Run a small WSL probe to verify exact darktable 5.8 `dt.gui.action` paths for US1–US3 (listed in `research.md`).
   - Implement US1 (White Balance row + `W`), US2 (dedicated Crop page), and US3 (Upright + Aspect + `Shift+G`).
   - Add probe assertions in `tests/probe_window.lua` / `tests/probe_layout.lua` and verify with `tests/run.sh all` and `tests/run.sh auto`.

## Risks

| Risk | Handling |
|---|---|
| Auto oversaturates vivid photos | Cap Vibrance when `s90 > 0.72` and gently pull Saturation down if `s90 > 0.85`; skip both when `monochrome` is on |
| CSS gradient obscures slider text | Keep gradient to a 3px bottom strip (`background-position: bottom; background-size: 100% 3px`) |
| `iop/crop/*` or `iop/temperature/*` paths differ across locales/versions | Verify untranslated action paths on WSL darktable 5.8 before implementing US1–US3 |
