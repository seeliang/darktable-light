# Feature Specification: The Library

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Planned

**Input**: Step 4 of [the roadmap](../../docs/lightroom-roadmap.md): a Photos panel with albums as a list, search, a target album, a pick flag, stacks, Info you can edit, and Keywords. [The goal as a picture](../../docs/images/goal-library.png).

Each story below is a piece of its own: it is built, tested, pushed and installed before the next one starts.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Photos and albums with one click (Priority: P1)

At the left of the Library is one **Photos** panel, as in Lightroom: **All Photos**, **Recently Added**, **Recent Edits**, **By Date**, **Folders**, and below them the **albums** as a list with the number of photos in each. One click shows those photos. It replaces darktable's folder list and today's drop-down with its Show and Back buttons.

**Why this priority**: it is the first thing you see in the Library, and opening an album takes two or three clicks today.

**Independent Test**: click each entry and compare the photos in the grid with what is in the library.

**Acceptance Scenarios**:

1. **Given** the Library, **When** the user clicks an album, **Then** the grid shows its photos and the album is marked in the list.
2. **Given** an open album, **When** the user clicks **All Photos**, **Then** every photo is shown, except deleted ones.
3. **Given** photos from today and from last year, **When** the user clicks **Recently Added**, **Then** only those added in the last 30 days are shown.
4. **Given** the Library, **When** the user clicks **By Date** or **Folders**, **Then** a list of dates or folders with counts opens below, to pick from.
5. **Given** selected photos, **When** the user types a name and presses **Create album**, **Then** the album is in the list with the right number.
6. **Given** Edit, **When** the user clicks an album, **Then** the Library opens with it.
7. **Given** albums made before this change, **When** the new version starts, **Then** they are all in the list.

### User Story 2 - Target album and pick flag (Priority: P1)

**T** adds the selected or open photo to a chosen album, and takes it out again if it's in there. **Z** marks a photo as picked and **U** takes the mark off. **Picked** is an entry in the Photos panel.

**Why this priority**: going through new photos with the keyboard is what these keys are for, and darktable has no pick flag.

**Independent Test**: press T, Z and U in the grid and in Edit, and look at the album and at **Picked**.

**Acceptance Scenarios**:

1. **Given** a target album, **When** the user presses **T** twice, **Then** the photo is added, then taken out, and a message says so each time.
2. **Given** no target album, **When** the user presses **T**, **Then** a message says how to choose one. Nothing else happens.
3. **Given** several selected photos, **When** the user presses **Z**, **Then** all of them are in **Picked**.
4. **Given** a rejected photo, **When** the user presses **Z**, **Then** it isn't rejected any more, as in Lightroom.

### User Story 3 - Search (Priority: P2)

**Ctrl+F** opens the Filter bar above the photos, where Lightroom has its search too. Its search box finds photos by file name, folder, title, caption, keyword and camera while you type.

**Independent Test**: search for a part of a file name, of a title and of a keyword.

**Acceptance Scenarios**:

1. **Given** a photo with the keyword "beach", **When** the user types `bea`, **Then** the photo is shown.
2. **Given** a search, **When** the user empties the box, **Then** the photos from before are back.
3. **Given** a search without a result, **Then** the grid is empty.

### User Story 4 - Info and Keywords (Priority: P2)

In Edit, **Info** (I) and **Keywords** (K) are pages in the strip at the right, like Crop. Title, caption and copyright can be changed in Info. Keywords shows the photo's keywords; a click removes one, and typing adds one.

**Independent Test**: change each field, go to another photo and back, and compare with darktable's own panel.

**Acceptance Scenarios**:

1. **Given** the Info page, **When** the user changes the title and goes to the next photo, **Then** the title is saved with the first photo, and the second shows its own.
2. **Given** the Keywords page, **When** the user types `sea, sky` and presses Enter, **Then** the photo has both keywords.

### User Story 5 - Stacks (Priority: P3)

A button in the bar puts the selected photos in a stack. With one photo or none selected, it opens and closes the stacks in the grid.

**Independent Test**: stack three photos, close the stacks, and count the photos in the grid.

### Edge Cases

- **Thousands of photos**: the panel must not go through the whole library to show a list or a number.
- **Two hundred albums**: the list stays usable; the panel scrolls.
- **A filter is on** (stars, label): the numbers in the list are the album's, not the filtered ones. The Filter button is lit, as today.
- **An album is renamed or deleted in darktable's own panel**: the list follows when the Library is opened again.
- **Names with letters such as é or 中**, and the characters `|`, `,`, `%` and `*`, which mean something to darktable.
- **Deleted photos** ([Deleted](../../docs/deleted-group.md)) don't show up anywhere else.
- **Undo** in Edit: nothing here may empty Edit's list of steps.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: One Photos panel at the left replaces darktable's list of folders and the Albums panel, in the Library.
- **FR-002**: The open entry is marked. That also holds when darktable starts again.
- **FR-003**: Albums stay darktable tags, `Collections|<name>`, so nothing has to be converted and they are saved with the photos.
- **FR-004**: The pick flag is a tag too. It doesn't show on the thumbnail, which a plugin can't change; the bar's flag is lit for a picked photo.
- **FR-005**: Every change can be taken back with the same key or button. Nothing here deletes a file.
- **FR-006**: "Show all darktable panels" still shows darktable's own panels for all of this.
- **FR-007**: The keys are Lightroom's: T, Z, U, Ctrl+F, Ctrl+K, I, K. A key that darktable uses for something else is switched off only if Lightroom uses it too.

### Key Entities

- **Album**: a name and its photos.
- **Target album**: the one **T** works with. Remembered.
- **Pick**: a mark on a photo, besides its stars and label.

## Success Criteria *(mandatory)*

- **SC-001**: Any album opens with one click.
- **SC-002**: With 20,000 photos and 50 albums the panel is ready within half a second, and darktable starts no more than half a second later than without it.
- **SC-003**: Every photo of today's albums is in the same album after the update.
- **SC-004**: Going through 20 new photos, picking some and putting others into an album, needs no mouse.
- **SC-005**: No story leaves an error in darktable's log or changes an edit.

## Assumptions

- "Recently" means 30 days, for added and for edited photos. Lightroom groups them by day instead; darktable's list can't.
- Folders for albums aren't part of this step. An album with `|` in its name from darktable's own panel is shown with its full name.
- Album covers and dragging photos onto an album aren't possible for a plugin.
- The strip of icons at the left edge comes after these five pieces, if it's still wanted then.
