# Feature Specification: The Lightroom Window

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-01

**Status**: Built (verified in throwaway darktable; final WSL install/size checks and owner install pending)

**Input**: User description: "Step 1 of docs/lightroom-roadmap.md, 'The Lightroom window': make darktable's window look and work like Lightroom 10's. Dark colors, compact sliders, a strip of icons at the right edge of the Edit panel, a bar of buttons under the photo and under the grid, a Filter button instead of darktable's own bars, a '…' menu, file names and stars in the grid, and Lightroom's keys. darktable's own bars must come back by themselves if the plugin doesn't run."

**Owner's decisions (2027-01-01, on the review page)**: icons at the right edge; dark colors, like Lightroom; Lightroom's keys; start with step 1. Color Calibration comes back folded at the bottom, with step 2.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Switch tools with the icons at the right edge (Priority: P1)

Someone who knows Lightroom opens a photo in Edit. At the right edge, next to the sliders, they see Lightroom's icons. One click opens Crop, Remove or Masking in place of the sliders, and the Edit icon brings the sliders back.

**Why this priority**: the pages of all later steps open in this strip, and editing is the main task.

**Independent Test**: open a photo in Edit, press every icon once and then again.

**Acceptance Scenarios**:

1. **Given** a photo in Edit, **When** it opens, **Then** the icons are at the right edge in the order of the table below, and Edit is highlighted.
2. **Given** the sliders are shown, **When** the user presses Crop, **Then** the crop tool opens, the sliders are out of the way and Crop is highlighted.
3. **Given** a tool is open, **When** the user presses the Edit icon, or the tool's icon again, **Then** the sliders are back as they were.
4. **Given** a photo in Edit, **When** the user presses Info, **Then** the Info panel opens, and pressing Info again closes it.
5. **Given** Geometry is open, **When** the user wants to straighten a building automatically, **Then** darktable's perspective tool is one click away.

---

### User Story 2 - Use the buttons under the photo (Priority: P1)

Under the photo and under the grid there is one bar with Lightroom's buttons: views, filter, sort order, stars, color label, reject, copy and paste settings, zoom. The bar shows the stars, label and flag of the current photo.

**Why this priority**: darktable's own bars can only disappear when everything useful in them has a new place.

**Independent Test**: use every button in both views while darktable's own bars are still visible.

**Acceptance Scenarios**:

1. **Given** three selected photos in Library, **When** the user presses the fourth star, **Then** all three get four stars and the bar shows four.
2. **Given** a photo in Edit, **When** the user rates it with the key 3, **Then** the bar shows three stars within a second.
3. **Given** two selected photos, **When** the user presses Compare, **Then** they are shown next to each other. A click on one of them frames it, and stars, label and Copy settings go to that photo. Grid brings the grid back.
4. **Given** the filter is closed, **When** the user presses Filter, **Then** darktable's filter and sort bar opens, and the same button closes it.
5. **Given** a filter hides some photos, **When** the filter bar is closed, **Then** the button shows that a filter is on.
6. **Given** an edited photo, **When** the user presses Copy settings, picks another photo and presses Paste, **Then** that photo has the same edits.

---

### User Story 3 - A dark window with nothing else in it (Priority: P1)

darktable opens and looks like Lightroom: dark, compact, and without darktable's logo, view switch, filter bar and settings icons. If someone needs them, one switch brings them back. If this setup ever fails to start, they come back by themselves.

**Why this priority**: this is what makes it look like Lightroom, but it must never leave someone without the buttons they need.

**Independent Test**: compare a screenshot of each view with the tables below. Then break the setup on purpose, start darktable and wait.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** Library or Edit opens, **Then** everything visible is in the tables below.
2. **Given** the clean window, **When** the user chooses "Show all darktable panels", **Then** darktable's bars and panels are all there, and the same switch hides them again.
3. **Given** the setup can't start, because a file is missing or broken, **When** darktable starts, **Then** its own bars are visible in both views within 15 seconds, without the user doing anything.
4. **Given** the setup is turned off while darktable runs, **When** the user goes on working, **Then** darktable's bars are back in every view they open.

---

### User Story 4 - Use Lightroom's keys (Priority: P2)

The keys do what they do in Lightroom: H removes, M opens Masking, B, L and R start a new mask, F shows the photo on the full screen, Space zooms.

**Why this priority**: people who know Lightroom use the keys without thinking, but everything also works with the mouse.

**Independent Test**: press every key in the key table.

**Acceptance Scenarios**:

1. **Given** a photo in Edit, **When** the user presses L, **Then** Masking opens and a new linear gradient is ready to be drawn.
2. **Given** Library or Edit, **When** the user presses F, **Then** only the photo is on the screen, and F again brings everything back.
3. **Given** the user types a name into a text field, **When** the text contains M or H, **Then** the letters are typed and nothing else happens.
4. **Given** a key that did something else in darktable, **When** the user looks for that function, **Then** the documentation says where it went.

---

### User Story 5 - Read names and stars in the grid (Priority: P3)

Under each photo in the grid are its file name and its stars.

**Why this priority**: useful for sorting photos, but nothing depends on it.

**Independent Test**: open Library with rated and unrated photos.

**Acceptance Scenarios**:

1. **Given** Library, **When** the grid opens, **Then** every photo shows its file name and stars without pointing at it.

### Edge Cases

- **No photo selected, or none clicked in Compare:** the buttons change nothing and say what to do first. Stars show as empty.
- **Several photos selected:** the bar shows the first one's stars, label and flag; a press applies to all of them.
- **A small or enlarged screen:** the buttons fit from a window 1280 pixels wide (1920 at 150 %), and the icons grow with the size set in Windows (100 % to 200 %). On a screen lower than 1000 pixels, one section of sliders is open at a time, so that all of them can be reached. Lower than 800, the histogram is lower too, so that the buttons of Masking stay on the screen.
- **darktable is closed while the photo fills the screen:** the next start is normal, with all panels.
- **darktable crashes:** the next start is normal.
- **darktable is closed while it is still starting, or while a photo loads:** it closes, and the settings are saved.
- **The X of the window, with one large photo open in Library:** it goes back to the grid, and a second click closes darktable. That is darktable's own way, and a plugin can't change it.
- **Buttons pressed quickly one after the other,** or while photos are being drawn: every press counts, and darktable doesn't freeze.
- **darktable's plugin system is turned off:** nothing of this setup runs, also not the part that brings the bars back. darktable's own key Ctrl+H does.
- **"Show all darktable panels" is on when darktable closes:** it is still on at the next start.
- **The user goes to Library while a tool is open:** the tool closes, as it does now.
- **Pressing a tool's key in Library:** nothing happens there, and no photo changes.
- **The previous version is installed:** its *Layout* panel and its old keys disappear, and undo still goes back to how darktable was before the first install.
- **Other views** (map, print, slideshow, tethering): darktable's bars stay there, because the user needs them to come back.

## Requirements *(mandatory)*

### Window: Edit

| Place | Lightroom 10 | Here |
|---|---|---|
| Right, top | Histogram | the same |
| Right edge, from the top | Favorites, Edit; Presets, Versions; Crop, Remove, Masking; "…"; at the bottom Keywords, Info | Edit, Versions; Crop, Remove, Masking; "…"; Keywords, Info, History |
| Right | the page of the active icon | the same |
| Under the photo | view buttons, sort order, stars, label, flags, copy settings, Fit and 100%, filmstrip button | Grid, Compare, Detail; Filter; stars, label, reject; Copy settings, Paste; zoom; filmstrip button |
| Bottom | filmstrip | the same |
| Left | Photos panel | Albums, Deleted, Denoise and Export, folded. Versions, Keywords, Info and History appear here when their icon is pressed |

### Window: Library

| Place | Lightroom 10 | Here |
|---|---|---|
| Left | Photos panel | as before: Add Photos, darktable's folder list, Albums, Deleted |
| Right | the page of the active icon | as before: Presets, Info, Keywords, Export and the rest, folded |
| Under the grid | the same bar as in Edit | Grid, Compare, Detail; Filter, sort order; stars, label, reject; Copy settings, Paste; smaller and larger thumbnails; Edit, "…" |
| Thumbnails | file name and stars | the same |

**Hidden in both views:** darktable's logo and version, the view switch, the filter and sort bar (until Filter is pressed), the settings icons at the top right, darktable's hints and status line, its buttons under the photo, its messages about its own modules at the top of the photo, the file type on the photos ("JPEG"), the two icons on every panel title, and our own *Layout* panel.

**The "…" menu:** Show all darktable panels, darktable's preferences. In Edit also: reset the sliders, one section at a time, vectorscope, second window. While all darktable panels are shown, "…" in the Library switches straight back.

**New photos** have no star, as in Lightroom; darktable gives them one. Photos already in the Library keep theirs.

### Keys

| Key | What it does | Before |
|---|---|---|
| H | Remove (Q stays) | darktable's list of keys |
| Shift+A | Auto (Ctrl+U stays) | – |
| M | Masking | darktable's map |
| B, L, R | new brush, linear or radial mask, in Edit | R: Crop, which keeps C |
| Shift+C, Shift+I | new color or luminance range mask, in Edit | – |
| O | mask overlay in Masking, otherwise the guides | guides |
| [ and ] | smaller or larger brush, mask or spot, in Edit | rotated the photo; Ctrl+[ and Ctrl+] still do |
| G | the grid, from Edit, Detail and Compare | only changed from Edit to the Library |
| E | in Edit: back to the sliders. In Library: open the photo in Edit, as before | back to Library, which keeps G |
| F | only the photo, on the full screen | large preview, which keeps D |
| Space | zoom, in Edit (Z stays until step 4) | next photo, now the right arrow |
| Right, left arrow | next, previous photo, in Edit (Backspace stays) | moved the enlarged photo; drag it with the mouse instead |
| Ctrl+7 | Geometry section | Ctrl+6, now free |
| P | left column on and off | darktable's print view |
| I, K | Info, Keywords | I: file details in the grid |
| Ctrl+Alt+F | second window, in Edit | – |
| Alt+C | Compare (N stays) | – |
| / | filmstrip (F6 stays) | – |
| Shift+E | Export (Ctrl+Shift+E stays) | – |
| Ctrl+R | reset the edits (Ctrl+Shift+R stays) | a comparison mode |
| Ctrl+A, Ctrl+C, Ctrl+V | in Library: select all, copy and paste settings | nothing: the first feature broke them by hiding darktable's panels for them |

### Functional Requirements

**The strip and its pages**

- **FR-001**: Edit MUST show the icons of the Edit table at its right edge, in that order, each with its name when pointed at.
- **FR-002**: One click on an icon MUST open its page; the icon of the open page MUST be highlighted. Edit, or the same icon again, MUST bring the sliders back.
- **FR-003**: Versions, Keywords, Info and History MUST open and close their panel with their icon.
- **FR-004**: A tool's page MUST name the tool and offer Done.
- **FR-005**: darktable's perspective tool MUST be reachable from the Geometry section with one click.

**The bar**

- **FR-006**: Both views MUST show the bar of the tables, from the start, without the user changing views first.
- **FR-007**: The bar MUST show the view that is open and the stars, color label and reject flag of the current photo, and follow every change within one second.
- **FR-008**: Stars, label, reject, Copy settings and Paste MUST apply to the selected photos in Library, and to the open photo in Edit.
- **FR-009**: The Filter button MUST open and close darktable's filter and sort bar, and MUST be highlighted while a filter hides photos.
- **FR-010**: Undo MUST work for stars, labels and pasted settings, as it does with the keys.
- **FR-026**: No button or key may freeze or crash darktable, however quickly they are pressed. Closing darktable MUST work at any moment, and MUST save its settings and the last edit.
- **FR-027**: The sort button MUST open a list of the sort orders.

**Nothing else on the screen**

- **FR-011**: Both views MUST use Lightroom's dark colors: nearly black around the photos, dark gray columns and bars.
- **FR-012**: At least a quarter more sliders MUST fit in the same height than before.
- **FR-013**: Everything listed as hidden MUST be invisible after an install, and the photo MUST get the space.
- **FR-014**: If the setup doesn't start, or is turned off, darktable's bars MUST come back by themselves within 15 seconds, in Library and in Edit.
- **FR-015**: "Show all darktable panels" MUST bring back everything hidden by this feature and by the first one, in the open view, and the same switch MUST hide it again. The choice MUST survive a restart.
- **FR-016**: The "…" menu MUST hold the entries listed above.
- **FR-017**: Full screen MUST end with the key that started it, and closing darktable in that state MUST NOT affect the next start.

**Keys and thumbnails**

- **FR-018**: The keys in the key table MUST work as described, MUST NOT act while the user types text, and MUST do nothing in views where they make no sense.
- **FR-019**: Every darktable key that is replaced MUST be documented with its new place, or with how to do the same thing without a key.
- **FR-028**: Hiding a panel MUST NOT switch off a key the user needs. Ctrl+A, Ctrl+C and Ctrl+V MUST work in Library.
- **FR-020**: Each photo in the grid MUST show its file name and stars.

**Installing**

- **FR-021**: Installing MUST back up the settings, MUST be safe to run twice, and undo MUST restore colors, thumbnails, keys and bars and remove every added file.
- **FR-022**: The feature MUST NOT change any photo's edits, ratings, keywords or files by being installed or removed.
- **FR-023**: Everything from [the first feature](../001-lightroom-layout/spec.md) that isn't replaced here MUST keep working: one click in the filmstrip, masks, Enter for crop, Albums, Deleted.
- **FR-024**: It MUST work on another computer without changes, in the window sizes and screen scalings listed under Edge Cases.
- **FR-025**: The docs MUST list what is hidden and how to show it.

### Differences from Lightroom, with reasons

| Difference | Reason |
|---|---|
| The strip starts below the histogram; in Lightroom it runs the full height | darktable limit |
| The bar is above the filmstrip; in Lightroom it is below | darktable limit |
| No strip in Library; Edit and "…" are in its bar instead | darktable limit: its panels can't be put next to our icons |
| In Compare, a photo has to be clicked before it gets stars; Lightroom starts with the first one | darktable limit |
| After closing darktable in full screen, its window isn't maximized at the next start | darktable limit: it saves the size when it closes |
| One zoom button instead of Fit and 100% | darktable has one command for both and doesn't tell which one is on |
| Undoing pasted settings in Edit takes Ctrl+Z twice | darktable records two steps |
| Versions, Keywords, Info and History open in the left column | darktable limit for its own panels; own pages at the right come with steps 3 and 4 |
| No Favorites, Presets, pick flag, stack button, search | steps 3 and 4 |
| History, which the newer Lightroom app doesn't have | the owner wants it |
| Filter opens darktable's bar above the photos | own filter page not planned; the button moves to the left edge with step 4 |
| The second window shows the open photo, never the grid | darktable limit |

### Plugin review (Constitution, Principle III)

| Part | Plugin? | Status |
|---|---|---|
| Dark colors, compact sliders | yes, darktable settings and a style file | tested |
| Icon strip | yes, our own | tested |
| Open darktable's panels with an icon | yes, our own | tested |
| Bar in both views, from the start | yes, our own | tested, also in a window 1280 pixels wide |
| Stars, labels, reject from a button | yes, our own | tested in both views. They can freeze darktable unless the plugin's parts take turns; with turns, 60 rounds ran |
| Zoom, thumbnail size, sort list, Compare from a button | yes, our own | tested |
| Copy and paste settings from a button | yes, our own | tested in both views |
| Filter button, and showing that a filter is on | yes, our own | tested |
| Hide darktable's bars | yes, settings and a style file | tested. Switching the bars off one by one kills the keys for stars and labels; making them invisible doesn't |
| Bring them back if the setup fails | yes, a small separate script | tested with five broken parts, and with one switched off |
| Full screen photo with one key | yes, our own | tested in both views |
| Names and stars in the grid | yes, darktable settings | tested, also on Edit's filmstrip |
| Edit in Photoshop | partly: darktable's plugin opens the original file itself and re-imports it, which loses the photo's edits. Lightroom works on a copy | not in this step. An own version comes later |
| Buttons below the filmstrip, strip over the full height | no | darktable limit |

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a screenshot of each view after a fresh install, 100 % of what is visible appears in the tables above.
- **SC-002**: Every tool, and every function of darktable's bars that Lightroom also has, takes one click from the open photo, as in Lightroom.
- **SC-003**: With the setup broken on purpose, darktable's bars are back in both views within 15 seconds in 3 out of 3 starts.
- **SC-004**: Light and Color fit on the screen together, below the histogram, in a window 1080 pixels high.
- **SC-005**: The photo in Edit is at least as large as before.
- **SC-006**: Every key in the table does what the table says.
- **SC-007**: Installing twice gives the same result as once, and after undo the settings are the same as before the first install.
- **SC-008**: Starting darktable takes at most one second longer than before.
- **SC-009**: The project owner finds every icon and button without help.

## Assumptions

- "Lightroom" is the desktop app, version 10.1. The places, names and keys come from the sources listed in [the roadmap](../../docs/lightroom-roadmap.md#sources).
- Detail in Library shows the photo large without leaving Library, which is darktable's quick way to look through photos. Edit opens it for editing.
- Lightroom's left strip, top bar, Photos panel and search are step 4 and not part of this feature.
- darktable keys that Lightroom doesn't have are only taken away where they clash with a key in the table.
- The setup needs darktable 5.8 on Windows with its plugin system on.
