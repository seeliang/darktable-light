# Feature Specification: Remove

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Heal and Clone are built. Remove with AI is waiting for the owner

**Input**: Step 7 of [the roadmap](../../docs/lightroom-roadmap.md): an own Remove page with Heal and Clone, and painting over something that AI then removes.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Heal and Clone (Priority: P1)

**Remove** (H) opens a page like Lightroom's: Heal or Clone, brush or circle, size, soft edge, opacity. The brush is ready at once.

**Independent Test**: paint over something, go to another photo and back.

**Acceptance Scenarios**:

1. **Given** the Remove page, **When** the user paints on the photo, **Then** the place is covered with another part of it, and the brush is ready for the next one.
2. **Given** some spots, **When** the user presses **Edit spots**, **Then** they can be moved, and a right-click deletes one.
3. **Given** spots, **When** the user presses **Done**, **Then** no outline stays on the photo.
4. **Given** the Remove page, **When** it's only looked at, **Then** the photo isn't changed.

### User Story 2 - Remove with AI (Priority: P2)

Paint over something and it's gone, as in Lightroom.

**Status**: put off by the owner on 2027-01-02. It needs a free AI model of 208 MB that has to be downloaded first.

## Requirements *(mandatory)*

- **FR-001**: darktable's own module, with all its controls, isn't visible.
- **FR-002**: The original file isn't touched, and every step can be undone.

## Success Criteria *(mandatory)*

- **SC-001**: A speck of dust is gone with one key and one click.
