# Research: Presets and Versions (darktable 5.8)

Verified in throwaway darktable 5.8.0:

- **Styles (`dt.styles`)**:
  - `dt.styles.create(photo, name, desc)`, `dt.styles.apply(style, photo)`, `dt.styles.delete(style)` all work.
  - Built-in camera styles (534 of 535 in a default DB) are prefixed with `_l10n_darktable|`; filtering out `^_l10n_darktable|` and `^__lr_` leaves only user presets.
- **Versions (`image:duplicate()`, `image.version_name`)**:
  - `photo:duplicate()` creates a new database image with the same `path` and `filename` and incremented `duplicate_index`.
  - `photo.version_name` is readable and writable as a string.
- **Import preset**:
  - `dt.register_event(id, "post-import-image", fn)` registers cleanly and receives the imported `image`.
- **Real original (`\`)**:
  - Saving current edits to temp style `__lr_orig_tmp`, calling `photo:reset()`, `dt.gui.libs.snapshots.take_snapshot()`, re-applying `__lr_orig_tmp`, and deleting `__lr_orig_tmp` leaves `exposure = 2.0` intact while Snapshot 1 holds the true unedited original (`snaps[1]:select()` + `lib/snapshots/toggle last snapshot` toggles cleanly).
- **Selective copy**:
  - `views/thumbtable/copy history parts` (darkroom) and `lib/copy_history/selective copy...` (lighttable) open darktable's selective-copy dialog.
