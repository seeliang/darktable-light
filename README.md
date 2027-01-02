# darktable-light

Makes [darktable](https://www.darktable.org) look and work like Adobe Lightroom. darktable is a free photo editor for raw files.

![The Edit view](docs/images/edit.png)

- **Lightroom's window:** dark, with the tool icons at the right edge, and views, filter, stars, labels and copy settings under the photo.
- **Edit panel:** Light, Color, Effects, Detail, Optics and Geometry, with Lightroom's slider names, order and neutral positions.
- **Masking:** brush, linear and radial gradients, color and luminance range, each with its own sliders. **Remove** with Heal and Clone.
- **HDR merge** and **Panorama**: one photo out of several.
- **Photos panel**: recently added, by date, by folder, and albums with *Export all to JPG*. One click opens any of them. **Deleted** keeps photos until you empty it.
- **Lightroom's keys**, such as E, G, C, H, M, F and Shift+A, and one click to open a photo.
- **Everything else in darktable is hidden, not removed.** *Show all darktable panels* brings it back.

It is a set of plugins and settings. The darktable program itself isn't changed, apart from one added language file with Lightroom's names.

Not affiliated with Adobe or the darktable project. Lightroom is a trademark of Adobe.

## You need

- Windows 10 or 11
- [darktable 5.8](https://www.darktable.org/install/). Other versions are refused, because the panels depend on it.
- Only for panoramas: the free program [Hugin](https://hugin.sourceforge.io/download/)

## Install

1. **Start darktable once**, answer the questions on its welcome screen, and close it.
2. On this page choose **Code > Download ZIP**.
3. Right-click the ZIP file and choose **Properties**. Tick **Unblock** at the bottom, then **OK**. This stops Windows from warning you in step 5.
4. Right-click the ZIP file again and choose **Extract All**.
5. In the extracted folder, double-click **`install.cmd`**.
6. Start darktable.

If your computer has no Python, the installer offers to download a small copy from python.org (11 MB) into its own folder. Nothing is installed in Windows.

**Windows shows a security warning?** Windows marks everything that was downloaded, and this project has no paid certificate that would name its publisher. If you skipped *Unblock*, it says "The publisher could not be verified": choose **Run**. If it says "Windows protected your PC": choose **More info**, then **Run anyway**. The installer is plain text, so you can read what it does first: `install.cmd`, `scripts/setup.ps1` and `scripts/apply.py`.

**Names still in darktable's words?** If darktable is in `C:\Program Files`, only an administrator can add the language file. Close darktable, right-click `install.cmd` and choose **Run as administrator**.

**Update:** close darktable and run the new version's `install.cmd`. Running it twice does no harm.

**Your photos and edits aren't changed.** The installer only touches darktable's settings, and saves a copy of them first in `%LOCALAPPDATA%\darktable\backup-<date>-<time>`. Raw photos you haven't edited yet will start with the AgX tone mapper, which gives the Whites and Blacks sliders.

## Undo

Close darktable and double-click **`undo.cmd`**. It puts back every setting as it was before the first install, and removes the panels. Photos, edits, albums and other darktable settings stay as they are.

Don't copy `data.db` back from a backup folder unless it is damaged: it also holds your tags, which albums are made of.

## First steps

![The Library view](docs/images/library.png)

| To | Do this |
|---|---|
| Add photos | **Library**, top left: *Add to library* |
| Edit a photo | Select it and press **E**. **G** goes back to the grid |
| Crop, remove spots, mask | The icons at the right edge, then *Done* |
| Compare before and after | **\\** |
| Export | **Export** panel, or *Export all to JPG* for an album |
| Make a panorama | Select the photos in the Library and press **Ctrl+M**. [It needs Hugin](docs/lightroom-interface.md#hdr-merge-and-panorama) |
| Copy edits to other photos | *Copy* under the photo, then select the others and *Paste* |
| Find a darktable tool that is hidden | **"…"**, then *Show all darktable panels* |
| Change darktable's preferences | **"…"**, then *Darktable's preferences* |

Point at a button to see its name and key. All keys, and where darktable's own went: [docs/lightroom-interface.md](docs/lightroom-interface.md#keyboard-shortcuts-configshortcuts-lightroomtxt).

## What is different from Lightroom

- **Auto** measures the photo and sets Exposure, Contrast, Highlights, Shadows, Whites and Blacks. It has no AI, so results differ from Lightroom's. On JPGs it sets only Exposure, Highlights and Shadows.
- **Masks:** no Subtract, and no one-click subject, sky or people. A mask has no Whites, Blacks, Curve, Texture, Clarity, Dehaze or Sharpness.
- **No** generative remove, no Lens Blur, and no *Edit in Photoshop*. Heal and Clone copy from right beside the spot until you choose another place.
- Library and Edit are two views, so switching takes a moment.
- History opens at the left in Edit.
- In Compare, click on a photo before you give it stars.

What is missing and what comes next: [the roadmap](docs/lightroom-roadmap.md). Slider by slider: [docs/lightroom-gaps.md](docs/lightroom-gaps.md).

## If something goes wrong

| Problem | Try |
|---|---|
| "Please extract the ZIP file first" | You started `install.cmd` from inside the ZIP. Extract it, then start it from the new folder |
| "darktable is open" | Close darktable and wait a few seconds: it can take a moment to finish |
| darktable closes or hangs while it starts | Start it again. darktable 5.8.0 did this now and then in our tests, also without this setup |
| The X of the window doesn't close darktable | While one large photo is open in the Library, the first click only goes back to the grid. Click the X again |
| darktable looks like darktable again | A part of this setup didn't start, so darktable's own bars came back. Run `install.cmd` again with darktable closed |
| The Edit panel is cut off at the bottom | It doesn't scroll. Press **/** to hide the filmstrip or Ctrl+Shift+H to hide the histogram, or turn on **"…"** > *One section at a time* |
| Photos open slowly | Keep them on this computer. Files in a cloud folder are downloaded first; make the folder available offline |
| darktable is slow in general | Check that it uses your graphics card: preferences > processing > OpenCL |

## More

| Topic | Page |
|---|---|
| The Edit panel and masking | [docs/basic-plus.md](docs/basic-plus.md) |
| Photos panel, albums, export | [docs/collections-export.md](docs/collections-export.md) |
| Deleted photos | [docs/deleted-group.md](docs/deleted-group.md) |
| The window, keys, names, what is hidden | [docs/lightroom-interface.md](docs/lightroom-interface.md) |
| Where each Lightroom slider is in darktable | [docs/lightroom-controls.md](docs/lightroom-controls.md) |
| Backing up photos | [docs/backup-google-drive.md](docs/backup-google-drive.md) |
| AMD graphics cards | [docs/gpu-amd.md](docs/gpu-amd.md) |

## Changing it

The panels are Lua plugins in `lua/lightroom/`, the settings are in `config/`, and `scripts/apply.py` installs them (`--help` shows its options, such as single parts). Tested on Windows 11 with darktable 5.8.0; the tests in `tests/` run from WSL in a separate darktable with its own settings.

- [Project rules](.specify/memory/constitution.md), and the specifications of [the layout](specs/001-lightroom-layout/spec.md) and [the window](specs/002-lightroom-window/spec.md)
- [Notes on darktable 5.8](docs/darktable-notes.md)
- [Development log](docs/development-log.md)

## License

[GPL-3.0](LICENSE) or later, the same as darktable. It comes without any warranty.
