# Feature Specification: Extras

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Built, except panorama

**Input**: Step 6 of [the roadmap](../../docs/lightroom-roadmap.md): Glow, Defringe, Point Color, a curve graph, adjusting directly on the photo, Amount for masks, Edit in Photoshop with the edits, HDR merge, panorama.

Small pieces that don't depend on each other. Each one is tested and pushed on its own.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The missing sliders (Priority: P1)

**Glow** in Effects, **Defringe** in Optics and **Amount** for a mask, where Lightroom has them.

**Independent Test**: move each slider and look at the photo; 0 (Amount: 100) changes nothing.

**Acceptance Scenarios**:

1. **Given** a photo with a bright sky, **When** the user moves **Glow** to 60, **Then** the bright part glows and the dark part stays as it was.
2. **Given** a mask with Exposure +2, **When** the user moves **Amount** to 40, **Then** the change is weaker and Exposure still says +2.

### User Story 2 - Edit in Photoshop (Priority: P1)

**Ctrl+Shift+E** opens the photo, with its edits, in Photoshop or another program. The result is in the library beside the original.

**Independent Test**: open a photo in another program, change and save it there, and look at the grid.

**Acceptance Scenarios**:

1. **Given** an edited raw, **When** the user presses **Ctrl+Shift+E**, **Then** the program opens a 16-bit TIFF that looks like the edited photo, and the original file isn't touched.
2. **Given** the copy is open, **When** the user saves it, **Then** darktable shows the saved picture without being asked.
3. **Given** no such program, **Then** a message says where to choose one.
4. **Given** a name such as `Zürich 100% & Söhne.jpg`, **Then** all of this works too.

### User Story 3 - Curve graph, and changes on the photo (Priority: P2)

Buttons in Curve and Color Mixer open darktable's curve, or let the user point at the photo and turn the mouse wheel. **Point Color** selects one color with a small box.

**Independent Test**: turn the wheel over the sky and compare the values of darktable's sliders before and after.

### User Story 4 - HDR merge (Priority: P3)

**Ctrl+H** makes one photo out of several exposures.

### Edge Cases

- A tool that is only looked at must not change the photo or stay switched on.
- The other program is still open when darktable closes.
- Two copies of the same photo.
- The preset for new photos must not be applied to a copy that has the edits in its pixels.

## Requirements *(mandatory)*

- **FR-001**: Every slider stands where Lightroom has it, and 0 means no change.
- **FR-002**: The original file is never written to.
- **FR-003**: Keys are Lightroom's: Ctrl+Shift+E, Ctrl+H. What darktable had on them stays reachable.
- **FR-004**: The program is found by itself, or chosen once in darktable's preferences.

## Success Criteria *(mandatory)*

- **SC-001**: From an edited photo to the other program with one key, and no window to fill in.
- **SC-002**: No piece leaves an error in darktable's log.

## Assumptions

- Lightroom's Glow also has Halation and Streak; darktable has nothing like them.
- Panorama needs the free program Hugin. It waits until the owner wants to install it.
- The eye button that turns a section off while it's held down isn't possible: a plugin only hears that a button was clicked.
