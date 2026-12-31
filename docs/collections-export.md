# Albums and group export to JPG

Lightroom: put photos in an album, select all, export. In darktable the **Albums** panel (`lua/lightroom/collections.lua`) does the same. It's in the left column, in the Library and in Edit. In Edit it works on the open photo, and exporting switches to the Library by itself.

1. Select photos, type a name, click **Create album**.
2. Later: select more photos and click **Add photo** (or **Remove photo**; no files are deleted).
3. **Export all to JPG** shows the album, selects every photo in it and starts darktable's export.

**Show** displays only the album; **Back** returns to what was there before.

- **Where the JPGs go:** the folder set in the export module, by default `darktable_exported` next to the raws. Size, quality (95) and metadata also come from that module.
- **An album is a tag**, `Collections|<name>`. A photo can be in several, and the tag is saved in the `.xmp`.
- **It refuses to export** if the export module isn't set to JPEG and *file on disk*, or if a filter in the top bar hides part of the album (darktable would silently skip those photos).

Without the panel: Ctrl+A selects everything shown, Ctrl+Shift+E exports it. darktable's own *group* (Ctrl+G) is Lightroom's *stack*, not a collection.

Test: `tests/run-panel-probe.sh` (throwaway darktable; 2 of 3 photos collected, exactly those 2 exported).
