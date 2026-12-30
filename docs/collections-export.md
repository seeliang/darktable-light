# Collections and group export to JPG

Lightroom: put photos in a collection, select all, export. In darktable the **lightroom collections** panel (`lua/lightroom/collections.lua`) does the same. It's in the Library (right column) and in Edit (left column). In Edit it works on the open photo, and exporting switches to the Library by itself.

1. Select photos, type a name, click **Create collection**.
2. Later: select more photos and click **Add photo** (or **Remove photo**; no files are deleted).
3. **Export all to JPG** shows the collection, selects every photo in it and starts darktable's export.

**Show** displays only the collection; **Back** returns to what was there before.

- **Where the JPGs go:** the folder set in the export module, by default `darktable_exported` next to the raws. Size, quality (95) and metadata also come from that module.
- **A collection is a tag**, `Collections|<name>`. A photo can be in several, and the tag is saved in the `.xmp`.
- **It refuses to export** if the export module isn't set to JPEG and *file on disk*, or if a filter in the top bar hides part of the collection (darktable would silently skip those photos).

Without the panel: Ctrl+A selects everything shown, Ctrl+Shift+E exports it. darktable's own *group* (Ctrl+G) is Lightroom's *stack*, not a collection.

Test: `tests/run-panel-probe.sh` (throwaway darktable; 2 of 3 photos collected, exactly those 2 exported).
