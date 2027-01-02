# Photos, albums and group export to JPG

The **Photos** panel (`lua/lightroom/collections.lua`) is at the left of the Library, like Lightroom's. One click shows:

- **All Photos**, **Recently Added** and **Recent Edits** (the last 30 days). Stars and labels don't count as edits.
- **Picked**: photos with the pick flag. **Z** picks, **U** takes the flag off, **X** rejects; the flags are also buttons under the photos.
- **By Date** and **Folders**: a list opens below, to pick from.
- **Deleted**: see [Deleted](deleted-group.md). Photos in there don't show up in the other lists, and aren't counted.
- **An album.** The number is how many photos are in it.

The arrows at the top go **back** to what the grid showed before, and **forward** again, like in Lightroom. They know the last 50 places since darktable was started.

What the grid shows is marked in the list. In Edit the panel is in the left column too; a click there opens the Library.

## Albums

1. Select photos, type a name, click **Create album**.
2. Later: choose a **Target album** once. **T** adds the selected photos to it, and takes them out if they're all in there. In Edit it works on the open photo.
3. Open an album to take photos out (**Remove photo**, no files are deleted) or to **Export all to JPG**.

- **Where the JPGs go:** the folder set in the export panel, by default `darktable_exported` next to the raws. Size, quality (95) and metadata also come from there.
- **An album is a tag**, `Collections|<name>`. A photo can be in several, and the tag is saved in the `.xmp`. The pick flag is one too, `Flags|Picked`.
- **Before you share JPGs:** darktable writes a photo's tags into the JPG as keywords unless you tell it not to. So the names of its albums and "Picked" are in there, and so is the place where it was taken, if the photo has one. A plugin can't keep single tags out. To leave them out, right-click the title of the **Export** panel, choose *preferences…*, and switch off *tags* and *geo tags*.
- **It refuses to export** if the export panel isn't set to JPEG and *file on disk*, or if a filter or a closed stack hides part of the album. darktable would silently skip those photos.

## Stacks

A stack is several photos that take one place in the grid, for example a burst. Select them and press the stack button under the photos, or **Ctrl+G**. With one photo or none selected, the button opens or closes all stacks. **Ctrl+Shift+G** takes a stack apart. It's what darktable calls a *group*: a raw and its JPG are in one from the start, and so are versions of a photo.

Tests: `tests/run.sh collections deleted` (throwaway darktable).
