# Feature Specification: Sliders and Crop

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Built (verified in throwaway darktable)

**Input**: Step 2 of `docs/lightroom-roadmap.md` ("Sliders and Crop"): White balance row (`W`), own Crop page, Upright (`Shift+G`) and Aspect in Geometry, Auto with Vibrance and Saturation, Color Calibration (folded at the bottom), and Temp/Tint color tracks.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - White balance row and eyedropper (`W`) (Priority: P1)

At the top of **Color**, above **Temp (K)** and **Tint**, the user sees Lightroom's White Balance row: a preset dropdown (`As Shot`, `Auto`, `Daylight`, `Cloudy`, `Shade`, `Tungsten`, `Fluorescent`, `Flash`, `Custom`) and an eyedropper button. Pressing **W** in Edit activates the white balance eyedropper.

**Why this priority**: White balance is part of almost every raw edit; today the user has to open darktable's own module to pick a preset or click a neutral spot.

**Independent Test**: Open a raw photo in Edit, switch presets in the dropdown, and press **W** / click the eyedropper.

**Acceptance Scenarios**:

1. **Given** a raw photo in Edit, **When** the user picks `Daylight` in the White Balance dropdown, **Then** `temperature` switches to Daylight and **Temp (K)** / **Tint** update.
2. **Given** the user drags **Temp (K)** or **Tint**, **When** the values no longer match a preset, **Then** the dropdown shows `Custom`.
3. **Given** a photo in Edit, **When** the user presses **W** or clicks the eyedropper icon, **Then** darktable's white balance spot picker turns on; pressing again turns it off.

---

### User Story 2 - Own Crop page (Priority: P1)

Pressing **Crop** (`C`) opens a real Lightroom-style Crop page in place of the sliders (replacing the Step 1 placeholder hint), with aspect ratio presets, lock/flip orientation, a **Straighten** slider, 90° rotate and horizontal/vertical flip buttons, **Reset**, and **Done**.

**Why this priority**: Crop is the most-used tool in the right-edge strip, and currently leaves darktable's full crop module visible below a short hint.

**Independent Test**: Press `C` in Edit, change aspect ratio, straighten, rotate, flip, reset, and press `Enter` or **Done**.

**Acceptance Scenarios**:

1. **Given** a photo in Edit, **When** the user presses **Crop** (`C`), **Then** the Crop page opens in the strip and the crop frame is active on the photo.
2. **Given** the Crop page is open, **When** the user picks an aspect ratio (e.g. `16:9`, `1:1`, `Original`, `Custom`), drags **Straighten**, or clicks Rotate / Flip, **Then** the photo updates and **Reset** restores the uncropped state.
3. **Given** the Crop page is open, **When** the user presses `Enter` or **Done**, **Then** the crop is applied and the Edit sliders return.

---

### User Story 3 - Upright and Aspect in Geometry (`Shift+G`) (Priority: P1)

In **Geometry**, alongside **Rotate**, **Vertical**, and **Horizontal**, the user has **Aspect**, **Constrain crop**, and Lightroom's **Upright** buttons (**Auto**, **Level**, **Vertical**, **Full**, and **Guided** on `Shift+G`).

**Why this priority**: Straightening converging lines in Lightroom takes one click in Geometry without hunting for darktable's `structure/auto` button first.

**Independent Test**: Open a tilted building photo in Edit, open **Geometry**, press **Full** / **Vertical** / **Level** and adjust **Aspect** and **Constrain crop**.

**Acceptance Scenarios**:

1. **Given** a photo in Edit, **When** the user clicks an Upright mode (`Auto`, `Level`, `Vertical`, `Full`), **Then** line detection runs first if needed (`iop/ashift/structure/auto`) and applies the chosen fit automatically.
2. **Given** the user presses **Guided** or `Shift+G`, **When** in Edit, **Then** darktable's guided line-drawing mode turns on so the user can draw guide lines on the photo.
3. **Given** the user drags **Aspect** or toggles **Constrain crop**, **Then** `ashift`'s aspect adjust and automatic cropping update on the photo.

---

### User Story 4 - Color Calibration (Priority: P2)

At the bottom of the Edit sliders (after **Geometry**), **Calibration** is shown folded by default with **Red Hue**, **Red Saturation**, **Green Hue**, **Green Saturation**, **Blue Hue**, and **Blue Saturation** (driving `iop/primaries/*`), per the project owner's 2027-01-01 decision.

**Why this priority**: Restores a Lightroom 10 section that was previously hidden, keeping it folded at the bottom so it does not crowd Basic/Color.

**Independent Test**: Open Edit, confirm `Calibration` is folded below `Geometry`, unfold it, move a primary slider, and run **Reset all sliders**.

**Acceptance Scenarios**:

1. **Given** Edit opens, **When** viewing the section list, **Then** `Calibration` appears after `Geometry` and is folded by default.
2. **Given** `Calibration` is open, **When** the user moves **Red Hue** or **Blue Saturation**, **Then** `iop/primaries/*` updates on the photo and **Reset all sliders** returns all 6 sliders to 0.

---

### User Story 5 - Auto with Vibrance and Saturation (Priority: P2)

Pressing **Auto** (`Shift+A` / `Ctrl+U`) also measures the photo's color saturation from the 240px export and applies gentle **Vibrance** and **Saturation** adjustments alongside the six Light sliders.

**Why this priority**: Matches Lightroom's Auto button, which adjusts Presence/Color as well as Tone.

**Independent Test**: Run `tests/run.sh auto` and check that Auto sets Vibrance/Saturation gently on color photos, skips them in B&W, stays idempotent on a second press, and undoes cleanly.

**Acceptance Scenarios**:

1. **Given** a color photo in Edit, **When** **Auto** runs, **Then** it sets gentle Vibrance (up to +25) and Saturation (within -10..+10) without oversaturating already-vivid photos.
2. **Given** a B&W photo (`monochrome` enabled), **When** **Auto** runs, **Then** Vibrance and Saturation are left untouched.
3. **Given** **Auto** has run once, **When** pressed a second time, **Then** it produces the same values, and Undo returns to the starting state.

---

### User Story 6 - Temp and Tint color tracks (Priority: P3)

**Temp (K)** shows a subtle blue-to-yellow gradient bar along the slider track, and **Tint** shows a subtle green-to-magenta gradient bar, matching Lightroom's Color panel.

**Why this priority**: Visual cue for white balance direction; purely cosmetic CSS layered onto existing sliders.

**Independent Test**: Open **Color** in Edit and inspect `Temp (K)` and `Tint` in a screenshot.

**Acceptance Scenarios**:

1. **Given** **Color** is open in Edit, **When** viewing `Temp (K)` and `Tint`, **Then** a subtle blue→yellow bar sits under `Temp (K)` and a green→magenta bar under `Tint` without obscuring slider labels or handles.

---

### Edge Cases

- **JPG photos and White Balance:** JPGs have no raw white balance presets in the same way as RAWs; the White Balance dropdown should disable or fall back gracefully if `iop/temperature` reports `NaN` or is unavailable.
- **Auto on B&W photos:** `monochrome` runs after `colorequal`/`colorbalancergb`; Auto must skip Vibrance/Saturation when `monochrome` is enabled.
- **Upright on photos with few lines:** `structure/auto` may find no lines; Upright should not hang or error.
- **Crop `Enter` when Crop page is active:** pressing `Enter` must still commit the crop and return to the Edit sliders.
- **Keys (`W`, `Shift+G`):** must do nothing in the Library or when typing in a text field.

## Requirements *(mandatory)*

- **FR-001 (Color Calibration):** `Calibration` section after `Geometry`, folded by default, with Red/Green/Blue Hue (±20° mapped to ±100) and Saturation (0.5x..1.5x mapped to ±100) on `iop/primaries/*`, included in **Reset all sliders**.
- **FR-002 (Auto Color):** `measure()` computes saturation percentiles alongside lightness; `auto_steps()` resets and gently sets `vibrance` and `saturation` unless `monochrome` is on.
- **FR-003 (Temp & Tint Tracks):** `#lr_temp` and `#lr_tint` CSS styling in `config/hide-darktable.css` applied via `widget.name` in `basic_plus.lua`.
- **FR-004 (White Balance Row):** Preset dropdown + eyedropper button in `Color`, plus `W` shortcut (`config/shortcuts-lightroom.txt`).
- **FR-005 (Crop Page):** Dedicated Crop page in `basic_plus.lua` with aspect ratio, orientation flip, Straighten, Rotate 90°, Flip H/V, Reset, Done.
- **FR-006 (Upright & Aspect):** `Aspect`, `Constrain crop`, and Upright buttons (`Auto`, `Level`, `Vertical`, `Full`, `Guided` on `Shift+G`) in `Geometry`.

## Success Criteria *(mandatory)*

- **SC-001**: `tests/run.sh fast` passes with zero syntax or scheduler errors.
- **SC-002**: `tests/run.sh tools` passes with `section order` including `calibration`.
- **SC-003**: `tests/run.sh auto` passes with Vibrance/Saturation measured, logged, idempotent, and cleanly undone.
- **SC-004**: Visual screenshots (`tests/run.sh look`) show Temp/Tint tracks, Color Calibration folded at the bottom, White Balance row, Crop page, and Geometry Upright controls matching Lightroom 10.
