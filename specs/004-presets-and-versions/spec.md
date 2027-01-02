# Feature Specification: Presets and Versions

**Feature Branch**: none (work happens on `main`)

**Created**: 2027-01-02

**Status**: Built (verified in throwaway darktable)

**Input**: Step 3 of `docs/lightroom-roadmap.md` ("Presets and versions"): Presets in Edit (`Shift+P`) + import preset for new photos, Versions with names (`Shift+V`, `Ctrl+Shift+S`), Favorites page, and Copy settings choice (`Copy…`). The real original (`\`) was taken out again, see story 5.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Presets in Edit (`Shift+P`) and import preset (Priority: P1)

In Edit's right-edge strip, **Presets** (`Shift+P`) opens a page of the user's presets (darktable's built-in `_l10n_darktable|` camera styles are filtered out so the list stays clean). The user can filter, apply, create, or delete presets, and choose an **Apply to new photos** preset that runs automatically on import (`post-import-image`).

**Independent Test**: Open Presets (`Shift+P`), create a preset from an edited photo, apply it to another photo, delete it, and verify import-preset preference saves.

### User Story 2 - Versions with names (`Shift+V`, `Ctrl+Shift+S`) (Priority: P1)

In Edit's right-edge strip, **Versions** (`Shift+V`) opens a dedicated Versions page listing all versions (duplicates) of the current photo with their names (`photo.version_name`). The user can switch between versions, create a named version (`Ctrl+Shift+S`), rename the current version, or delete a version (when more than one exists).

**Independent Test**: Open Versions (`Shift+V`), create `"Warm"`, verify `version_name == "Warm"`, rename to `"Warm 2"`, and delete it.

### User Story 3 - Favorites (Priority: P2)

At the top of Edit's right-edge strip, **Favorites** opens a customizable page of the user's most-used sliders (defaulting to `exposure`, `contrast`, `highlights`, `shadows`, `temp (K)`, `vibrance`, `sharpening`), with an **Add / Remove** selector persisted in `lua/lightroom_basic_plus/favorites`.

**Independent Test**: Open Favorites, verify default sliders sync and drive darktable, and add/remove a slider.

### User Story 4 - Choice when copying settings (Priority: P2)

In the bottom bar ([bar.lua](../../lua/lightroom/bar.lua)), a **Copy…** button sits next to **Copy settings** and **Paste**, opening darktable's selective-copy dialog (`views/thumbtable/copy history parts` in Edit, `lib/copy_history/selective copy...` in Library).

**Independent Test**: Verify `Copy…` button is present in the bar and triggers the selective-copy action.

**Added on 2027-01-02, wanted by the owner:** plain **Copy** and **Paste** leave each photo its own crop, straightening and perspective. With **Copy…** they can be chosen.

### User Story 5 - Show the real original (`\`) (taken out)

**`\`** should show the photo without any edits. The way that was built reset the photo for a moment and then put the edits back, which could lose them ([research](./research.md)). Until there is a safe way, `\` works as before: it shows the photo as it was when you opened it.

## Requirements *(mandatory)*

- **FR-001 (Presets):** `presets` page in `basic_plus.lua` / `lib/presets.lua` with filter, Apply, Create, Delete, and `import_style` on `post-import-image`, bound to `Shift+P`.
- **FR-002 (Versions):** `versions` page listing `path` + `filename` duplicates sorted by `duplicate_index`, switch, New version (`Ctrl+Shift+S`), Rename, Delete, bound to `Shift+V`.
- **FR-003 (Favorites):** `favorites` page with persisted slider list (`lua/lightroom_basic_plus/favorites`) synced and polled like normal sections.
- **FR-004 (Selective copy):** `Copy…` button in `bar.lua`.
- **FR-005 (Paste without the crop):** `lib/paste.lua`. darktable pastes in the background; then each photo gets its own *crop* and *rotate and perspective* step back, or a switched-off one, by way of a style.
- **FR-005 (Before and after):** `\` never changes the photo.

## Success Criteria *(mandatory)*

- **SC-001**: `tests/run.sh fast` passes with zero syntax or scheduler errors.
- **SC-002**: `tests/run.sh strip bar keys edit_keys tools look` passes with zero `FAIL`s and zero `LUA ERROR`s.
