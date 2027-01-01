# Feature Specification: Lightroom Layout

**Feature Branch**: none (work happens on `main`)

**Created**: 2026-12-31

**Status**: Installed 2026-12-31, waiting for the hands-on review

**Input**: User description: "Match Lightroom's panel layout in Library and Edit, and hide or fold everything that isn't in Lightroom"

**Owner's decisions (2026-12-31)**: copy the newer Lightroom app, not Lightroom Classic. In Edit, keep only the darktable tools our own panel can't replace. After the plan review: tool row at the top, the newer app's keys, Calibration hidden, snapshots hidden, history kept, Lightroom features moved instead of hidden, histogram required, one click on a thumbnail as in Lightroom.

**Changed by [the Lightroom window](../002-lightroom-window/spec.md)** (2027-01-01): the tools are icons at the right edge, darktable's bars are hidden, some keys are new, and the *Layout* panel is gone.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Edit a photo with Lightroom's panels (Priority: P1)

Someone who knows Lightroom opens a photo in Edit. On the right they see the histogram, then Light, Color, Effects, Detail, Optics and Geometry, in that order and with the controls they expect. Below that are only the tools the panel can't offer: crop, remove, masking and perspective.

**Why this priority**: editing is the main task, and today the right column shows most controls twice, once in our panel and once in darktable's module list.

**Independent Test**: open a raw photo in Edit and compare the right column with the Edit table below.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** a photo is opened in Edit, **Then** the sections appear in the order Light, Color, Effects, Detail, Optics, Geometry.
2. **Given** Edit is open, **When** the user looks for exposure, **Then** there is exactly one visible exposure control.
3. **Given** Edit is open, **When** the user wants to crop, remove a spot, add a mask or fix perspective, **Then** each tool is visible without searching or changing tabs.
4. **Given** a photo already edited with a hidden darktable module, **When** it is opened, **Then** it looks the same as before, and the user can reach that module to change it.

---

### User Story 2 - Browse and organize like Lightroom (Priority: P2)

In Library the left column shows where photos come from: add photos, all photos and folders, albums, Deleted. The right column shows things about the selected photos: presets, info and keywords. Nothing else competes for attention.

**Why this priority**: Library has the most panels with no Lightroom counterpart, but it is used less than Edit.

**Independent Test**: open Library after a fresh install and compare both columns with the Library table below.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** Library opens, **Then** both columns match the Library table in content, side and order.
2. **Given** Library is open, **When** the user looks for Albums and Deleted, **Then** both are in the left column, under the photo sources.
3. **Given** a photo is open in Edit, **When** the user looks for Albums and Deleted, **Then** they are in the left column there too.

---

### User Story 3 - Bring darktable's own panels back (Priority: P2)

A user needs a darktable feature that is hidden. One switch shows everything, and the same switch returns to the Lightroom layout.

**Why this priority**: hiding is only acceptable if nothing is lost.

**Independent Test**: use the switch in each view, find a hidden panel, use it, and switch back.

**Acceptance Scenarios**:

1. **Given** the Lightroom layout, **When** the user chooses "Show all darktable panels", **Then** every panel hidden by this feature is visible within 2 seconds, without a restart.
2. **Given** all panels are shown, **When** the user switches back, **Then** the Lightroom layout returns, in content and order.
3. **Given** either state, **When** darktable is restarted, **Then** the same state is kept.

---

### User Story 4 - Use Lightroom's keys (Priority: P3)

The keys that move between views and tools match the newer Lightroom app.

**Why this priority**: useful, but the layout works without it, and today's keys follow Lightroom Classic, which some users know.

**Independent Test**: press each key in the key table and check the result.

**Acceptance Scenarios**:

1. **Given** Library, **When** the user presses E, **Then** the selected photo opens in Edit.
2. **Given** Edit, **When** the user presses G, **Then** the photo grid opens.
3. **Given** Edit, **When** the user presses C, **Then** crop starts.

---

### User Story 5 - Click a photo once (Priority: P1)

One click on a thumbnail picks that photo, as in Lightroom.

**Why this priority**: it is used all the time, and darktable can act on a different photo than the one clicked.

**Independent Test**: click a photo, move the mouse over another one, and rate it.

**Acceptance Scenarios**:

1. **Given** Library, **When** the user clicks photo A, moves over photo B and presses 3, **Then** photo A gets 3 stars.
2. **Given** Edit, **When** the user clicks another photo in the strip once, **Then** it opens.
3. **Given** Edit, **When** the user Ctrl+clicks photos in the strip, **Then** they are selected and the open photo stays open.

### Edge Cases

- **Photo edited with hidden modules:** the edit still applies. Modules in use on the open photo stay reachable even while the rest are hidden.
- **Masking:** in darktable a mask belongs to one adjustment, not to the photo. Masking follows Lightroom's Masks panel: several masks, Add, overlay, Size, Feather, and Exposure, Contrast, Highlights, Shadows, Temp, Tint, Hue, Saturation and Vibrance per mask, Color Range and Luminance Range (owner's reviews, 2026-12-31). Subtract, Whites, Blacks, Texture, Clarity, Dehaze and Sharpness per mask, and subject, sky, people and object masks are known gaps (research.md, R15).
- **User already rearranged their panels:** installing saves the old layout first, and undo brings it back.
- **A panel is unavailable** (left out of that darktable version, or its plugin is off): the rest of the layout still applies, without an error.
- **A new darktable version adds a panel:** it shows as darktable intends until it is added to this table.
- **Small screens:** if the sections don't fit, the user can still reach all of them.
- **Other views** (map, print, slideshow, tethering): not changed by this feature.

## Requirements *(mandatory)*

### Layout: Edit

| Place | Lightroom | Shown as | Contents, in order |
|---|---|---|---|
| Left 1 | Albums | folded | our collections panel, renamed Albums |
| Left 2 | Deleted | folded | our Deleted panel |
| Left 3 | Versions | folded | duplicate manager |
| Left 4 | Info | folded | image information |
| Left 5 | Keywords | folded | tagging |
| Left 6 | History | folded | history |
| Left 7 | Denoise | folded | neural restore |
| Left 8 | Export / share | folded | export |
| Right 1 | Histogram | visible | histogram |
| Right 2 | Auto, B&W, Profile | visible | Auto, black & white, tone mapper |
| Right 3 | Light | open | Exposure, Contrast, Highlights, Shadows, Whites, Blacks, tone curve |
| Right 4 | Color | folded | Temp, Tint, Vibrance, Saturation, Color Mixer, Color Grading |
| Right 5 | Effects | folded | Texture, Clarity, Dehaze, Vignette, Grain |
| Right 6 | Detail | folded | Sharpening, Noise Reduction |
| Right 7 | Optics | folded | Remove chromatic aberration, lens correction |
| Right 8 | Geometry | folded | Rotate, Vertical, Horizontal |
| Right 9 | Crop, Remove, Masking | visible | darktable's crop, spot removal, perspective, and adjustments that accept masks |
| Bottom | Filmstrip | visible | filmstrip |

Versions, Info, Keywords, History and Export are on the right or at the top in Lightroom. darktable keeps these panels in the left column in Edit, so they are folded there.

**Hidden in Edit:** navigation preview, snapshots, color picker, module order, darktable's module tabs and search, and our Calibration section, which wasn't among the Edit sections found for the newer Lightroom. (2027-01-01: Lightroom 10 has it. Bringing it back is on the [roadmap](../../docs/lightroom-roadmap.md).)

Before/after and undo must keep working while snapshots are hidden.

### Layout: Library

| Place | Lightroom | Shown as | Contents |
|---|---|---|---|
| Left 1 | Add photos | visible | import |
| Left 2 | All Photos, Recently Added, By Date, Local folders | visible | darktable's collections panel |
| Left 3 | Albums | visible | our collections panel, renamed Albums |
| Left 4 | Deleted | visible | our Deleted panel |
| Right 1 | Presets | folded | styles |
| Right 2 | Info | folded | image information |
| Right 3 | Keywords | folded | tagging |
| Right 4 | Export / share | folded | export |
| Right 5 | (Denoise, HDR merge, rotate, open in another editor) | folded | neural restore, actions on selection, external editors |
| Top | Search and filter bar | visible | darktable's filter bar |
| Bottom | View buttons, stars, flags, filmstrip | visible | darktable's toolbar |

**Hidden in Library:** selection, history stack, metadata editor, geotagging, collection filters, recently used collections, timeline, scripts. Our editing panel never shows here.

### Keys

| Key | Lightroom | Today |
|---|---|---|
| E | Edit | full-size preview |
| G | photo grid | same |
| D | single photo (detail) | opens Edit |
| C | crop | also crops; R was added for Classic |
| Ctrl+1 to Ctrl+6 | open Light to Geometry | to be checked for conflicts |

Delete and V keep what they do now. R stays as a second key for crop.

### Functional Requirements

- **FR-001**: Edit MUST show the panels in the Edit table, with that content, side and order.
- **FR-002**: Library MUST show the panels in the Library table, with that content, side and order.
- **FR-003**: Panels listed as hidden MUST NOT be visible after a fresh install.
- **FR-004**: No adjustment may be visible twice in Edit, except the masking adjustments, which MUST be recognizable as such.
- **FR-005**: Section and control names MUST be Lightroom's names from the tables.
- **FR-006**: Every darktable module in use on the open photo MUST be reachable from Edit while the Lightroom layout is on.
- **FR-007**: Users MUST be able to show all hidden panels, and return to the Lightroom layout, with one action in both Library and Edit.
- **FR-008**: The chosen state MUST survive a restart.
- **FR-009**: The feature MUST NOT change any photo's edits, ratings, tags or files.
- **FR-010**: Albums MUST contain the collections users already made, with no action from them.
- **FR-011**: Installing MUST save the previous layout, and undo MUST restore it.
- **FR-012**: The keys in the key table MUST work, and any darktable key they replace MUST be documented.
- **FR-013**: The docs MUST list every hidden panel and how to show it.
- **FR-015**: In Library, ratings, labels, delete and copy MUST apply to the selected photos, not to the one under the mouse.
- **FR-016**: In Edit, one click in the strip MUST open that photo, and Ctrl+click MUST select without opening.
- **FR-017**: The histogram MUST be visible at the top right in Edit.
- **FR-014**: If a panel can't be placed where the table says, it MUST go to the closest possible place, and the difference MUST be recorded here with its reason.

### Plugin review (Constitution, Principle III)

| Part | Plugin? | Status |
|---|---|---|
| Regroup our panel into Lightroom's sections | yes, our own | same technique already in use |
| Hide panels | yes | tested; the timeline needs another route (see research.md) |
| Reorder panels, move panels to the other side in Library | yes, with darktable settings | tested |
| Reduce the module list to the missing tools | yes, darktable's module layout preset | tested |
| Keep modules in use reachable | yes, but only after "Show all darktable panels" (1 click), because the "active modules" button is hidden with the module tabs. **Differs from FR-006; owner agreed 2026-12-31** | not tested |
| One switch for all panels | yes, our own | tested, 1 to 2 seconds per view |
| Act on the clicked photo | yes, a darktable setting | read in the source; needs a real click to confirm |
| One click opens a photo in Edit | yes, our own | tested with simulated selections; needs a real click to confirm |
| Put History, Info, Keywords or Versions on the right in Edit | no | darktable limit |
| Crop, Remove and Masking buttons | yes, our own | tested |
| Place darktable's modules between our sections | no | darktable limit |
| Merge Library and Edit into one view | no | darktable limit |

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a screenshot of each view after a fresh install, 100% of the visible side panels appear in the tables above.
- **SC-002**: The six editing sections are in Lightroom's order, with no adjustment shown twice outside masking.
- **SC-003**: Crop, remove, masking and perspective are each reachable in one click or key press from an open photo.
- **SC-004**: Any hidden panel can be shown in at most 2 actions, without a restart.
- **SC-005**: For 10 already edited photos, exports before and after installing look identical.
- **SC-006**: The project owner, using only Lightroom knowledge, finds 10 named controls without help.

## Assumptions

- "Lightroom" is the current desktop app. Adobe's search results confirm the section order Light to Geometry and the keys E, G, D, C and Ctrl+1 to Ctrl+6. Other published guides confirm most of the contents of the sections.
- **Order of the tool icons:** Lightroom 10 shows Favorites, Edit, Presets, Versions, Crop, Remove, Masking (Lightroom Queen, November 2026), so Crop, Remove, Masking is right. Adobe's Academy guide "Editing Foundations" confirms the rest: B&W next to Auto at the top, Profile right above Light. The owner wants B&W on its own row, below Auto.
- Lens Blur, generative remove and one-click sky or subject masks are not part of this feature. They are known gaps.
- Renaming our panel's sections doesn't change what the sliders do.
- Tone mapper is darktable's nearest match for Profile, so it stays visible.
- Easy installation for other users is a separate feature. This one must only avoid making it harder.
