# Feature Specification: Subject, Sky and Background with one click

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Put off by the owner on 2027-01-02, because it needs the download of an AI model. The trial worked ([research](research.md))

**Input**: Step 5 of [the roadmap](../../docs/lightroom-roadmap.md).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Select the sky or the subject (Priority: P1)

**Create new mask** also offers **Subject**, **Sky** and **Background**, like Lightroom. One click makes the mask, and the sliders below change only that part.

**Independent Test**: choose Sky on a landscape and lower Exposure. Only the sky gets darker.

**Acceptance Scenarios**:

1. **Given** a photo with a sky, **When** the user chooses **Sky**, **Then** a mask appears in the list and the overlay covers the sky.
2. **Given** such a mask, **When** the photo is cropped or straightened, **Then** the mask stays in its place.
3. **Given** the model isn't there yet, **When** the user chooses **Subject**, **Then** the panel says what has to be downloaded, how large it is and where it comes from, and does nothing without a yes.

### Edge Cases

- Nothing is found in the photo: a message, and no empty mask.
- The mask's file is missing: darktable shows the photo without the change. The panel says so.
- Settings are copied to another photo: a mask of another photo must not come along.

## Requirements *(mandatory)*

- **FR-001**: Everything runs on the computer. No photo is sent anywhere.
- **FR-002**: Nothing is downloaded without a yes.
- **FR-003**: The mask behaves like the others: Invert, Delete, Amount, sliders.

## Success Criteria *(mandatory)*

- **SC-001**: One click for the mask, no outline to draw.

## Assumptions

- Objects, People and Depth aren't part of this step.
