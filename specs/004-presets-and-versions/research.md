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
- **Real original (`\`)**: tried and taken out.
  - Tried: save the edits as a style, `photo:reset()`, take a snapshot, apply the style, delete it. It takes 2 seconds, in which the photo has no edits.
  - Going to the Library in that time made darktable crash (tested). Edits that are only in the style then are lost with it.
  - Styles don't hold the spots of the Remove tool (read in the source), so these would be gone every time.
  - Ctrl+Z afterwards leads to the photo without edits (read in the source).
- **Selective copy**:
  - `views/thumbtable/copy history parts` (darkroom) and `lib/copy_history/selective copy...` (lighttable) open darktable's selective-copy dialog.
