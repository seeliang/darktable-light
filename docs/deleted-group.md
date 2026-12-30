# Deleted group (30 days)

The **lightroom deleted** panel (`lua/lightroom/deleted.lua`) works like "Recently deleted" on a phone. It's in the Library (right column) and in Edit (left column).

- **Move to Deleted** (key **Delete**): in Edit it takes the open photo and opens the next one; in the Library, the selected photos. **Undo** brings back what was moved last. The photos leave the current view. No file is touched: they get the tag `Deleted|<date>|<stars>` and are marked rejected.
- **Show**, select photos, **Restore selected:** takes them out again; their stars come back. **Back** returns to the previous view.
- **Delete expired:** deletes the photos that have been there 30 days or more, with their `.xmp`, through darktable's own delete. darktable asks first and uses the trash if possible (`send_to_trash`).

The Delete key used to remove photos from darktable's library, and in Edit to delete mask shapes. Right-click a mask shape to remove it instead.

Nothing is deleted without that click; darktable shows a reminder when photos have expired. Change the 30 days in Preferences → lua options.

- **Google Drive:** it works on wherever the photos are, so for photos in the Drive folder this deletes the file on Drive.
- **Other folders:** photos in Deleted are hidden from the view you moved them from. Pick another folder and they show again, marked rejected.
- **Collections:** *Export all to JPG* skips photos in Deleted.
- **Safety check:** darktable's delete prefers the photo under the mouse and can include hidden group members. The panel compares darktable's list with the expired photos first, and deletes nothing if they differ.

Test: `PROBE=deleted tests/run-panel-probe.sh` (throwaway darktable, copies of photos).
