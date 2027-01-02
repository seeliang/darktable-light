# Feature Specification: Extras

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Built, except panorama

**Input**: Step 6 of [the roadmap](../../docs/lightroom-roadmap.md): Glow, Defringe, Point Color, a curve graph, adjusting directly on the photo, Amount for masks, HDR merge, panorama. Edit in Photoshop was part of it until the owner took it out.

Small pieces that don't depend on each other. Each one is tested and pushed on its own.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The missing sliders (Priority: P1)

**Glow** in Effects, **Defringe** in Optics and **Amount** for a mask, where Lightroom has them.

**Independent Test**: move each slider and look at the photo; 0 (Amount: 100) changes nothing.

**Acceptance Scenarios**:

1. **Given** a photo with a bright sky, **When** the user moves **Glow** to 60, **Then** the bright part glows and the dark part stays as it was.
2. **Given** a mask with Exposure +2, **When** the user moves **Amount** to 40, **Then** the change is weaker and Exposure still says +2.

### User Story 2 - Edit in Photoshop (taken out)

It was built, and taken out on 2027-01-02: the owner decided that working in other programs is out of scope. The code is in the git history, `lua/lightroom/lib/editor.lua`.

### User Story 3 - Curve graph, and changes on the photo (Priority: P2)

Buttons in Curve and Color Mixer open darktable's curve, or let the user point at the photo and turn the mouse wheel. **Point Color** selects one color with a small box.

**Independent Test**: turn the wheel over the sky and compare the values of darktable's sliders before and after.

### User Story 4 - HDR merge (Priority: P3)

**Ctrl+H** makes one photo out of several exposures.

### Edge Cases

- A tool that is only looked at must not change the photo or stay switched on.

## Requirements *(mandatory)*

- **FR-001**: Every slider stands where Lightroom has it, and 0 means no change.
- **FR-002**: The original file is never written to.
- **FR-003**: Keys are Lightroom's: Ctrl+H. What darktable had on them stays reachable.

## Success Criteria *(mandatory)*

- **SC-001**: No piece leaves an error in darktable's log.

## Assumptions

- Lightroom's Glow also has Halation and Streak; darktable has nothing like them.
- Panorama needs the free program Hugin. It waits until the owner wants to install it.
- The eye button that turns a section off while it's held down isn't possible: a plugin only hears that a button was clicked.
