# Feature Specification: Reset under the mouse, and an eye for each section

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Built

**Input**: The owner: "could we have reset when hover as lightroom?" and, for an on/off switch for each section, "sure".

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Reset under the mouse (Priority: P1)

The mouse is over a slider's name: the name turns into the word "Reset". A click sets the slider back. The mouse is over a section's name: an arrow shows up at its right end. A click sets the whole section back.

**Independent Test**: change Exposure, Contrast and Tint. Click on *Exposure*, then on the arrow beside *Light*.

**Acceptance Scenarios**:

1. **Given** changed sliders, **When** the user clicks on a slider's name, **Then** only that slider is at its neutral value again.
2. **Given** changes in *Light* and *Color*, **When** the user clicks on the arrow beside *Light*, **Then** everything in *Light* is neutral, with its curve, and *Color* is as it was.
3. **Given** the mouse is somewhere else, **When** the user looks at the panel, **Then** all names are there, no arrow is visible, and the panel has the size it had before.
4. **Given** a section was reset, **When** the user presses **Ctrl+Z**, **Then** it's back.
5. **Given** the page of a mask, *Crop*, *Remove* or *Favorites*, **When** the mouse is over a slider's name there, **Then** it works the same way.

### User Story 2 - See the photo without a section (Priority: P2)

An eye beside the arrow switches a section's edits off, and on again with its values.

**Independent Test**: change *Light* and *Color*, press the eye of *Light* twice.

**Acceptance Scenarios**:

1. **Given** edits in *Light*, **When** the user clicks on its eye, **Then** the photo looks as if *Light* had no edits, and the eye stays visible, crossed out.
2. **Given** *Light* is off, **When** the user clicks on the eye again, **Then** every value is back.
3. **Given** *Light* is off, **When** the user opens another photo, or closes darktable, and comes back, **Then** it's still off and can be switched on again.
4. **Given** *Light* is off, **When** the user moves one of its sliders, **Then** *Light* comes back, with the new value.
5. **Given** *Light* is off, **When** the user presses **Auto** or a reset, **Then** it comes back first.

### Edge Cases

- The white balance goes back to *As shot*, and Exposure to the photo's own start value, as with *Reset all sliders*.
- While a section is off, its sliders show 0.
- *Curve*, *Color Mixer* and *Color Grading* go with the section they are in.
- darktable's style file is missing: the sliders have darktable's own names, and there is no reset.

## Requirements *(mandatory)*

- **FR-001**: Neutral means Lightroom's neutral. For some modules darktable's own start value has a visible effect.
- **FR-002**: Nothing is added to the panel's height or width.
- **FR-003**: Only the letters of the name are for the reset. The slider's line, its handle, also right under the name, and its number work as before. (Changed on 2027-01-02, after the owner: "the reset is blocking the slide", and "lightroom hover 'white' the wording become reset".)

## Success Criteria *(mandatory)*

- **SC-001**: One click sets back a slider or a section, without a menu.

## Assumptions

- In Lightroom you can also hold the eye down. A plugin only hears about a whole click.
- Adobe's help pages can't be read by a program, so the look follows the owner's description.
