# Photos, albums and group export to JPG

The **Photos** panel (`lua/lightroom/collections.lua`) is at the left of the Library, like Lightroom's. One click shows:

- **All Photos**, **Recently Added** and **Recent Edits** (the last 30 days). Stars and labels don't count as edits.
- **Picked**: photos with the pick flag. **Z** picks, **U** takes the flag off, **X** rejects; the flags are also buttons under the photos.
- **By Date** and **Folders**: a list opens below, to pick from.
- **Deleted**: see [Deleted](deleted-group.md). Photos in there don't show up in the other lists, and aren't counted.
- **An album.** The number is how many photos are in it.

What the grid shows is marked in the list. In Edit the panel is in the left column too; a click there opens the Library.

## Albums

1. Select photos, type a name, click **Create album**.
2. Later: choose a **Target album** once. **T** adds the selected photos to it, and takes them out if they're all in there. In Edit it works on the open photo.
3. Open an album to take photos out (**Remove photo**, no files are deleted) or to **Export all to JPG**.

- **Where the JPGs go:** the folder set in the export panel, by default `darktable_exported` next to the raws. Size, quality (95) and metadata also come from there.
- **An album is a tag**, `Collections|<name>`. A photo can be in several, and the tag is saved in the `.xmp`. The pick flag is one too, `Flags|Picked`.
- **It refuses to export** if the export panel isn't set to JPEG and *file on disk*, or if a filter hides part of the album. darktable would silently skip those photos.

darktable's own *group* (Ctrl+G) is Lightroom's *stack*, not an album.

Tests: `tests/run.sh collections deleted` (throwaway darktable).
