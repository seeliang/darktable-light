# Lightroom layout and features: the full list and the plan

What the newer Lightroom app has, what this setup has today, and what comes next. Compared with Lightroom 10.1 (December 2026) on 2027-01-01. Lightroom 10 changed the layout in November: its tools are now strips of icons at the left and right edge.

**84 items: 33 work with step 1, 36 are planned, 4 aren't planned, 11 aren't possible.** 6 of those that work also get an addition, such as a button. Of these 42 changes, 13 were already tried in a test copy of darktable and worked, at least their main part.

![The goal for Edit](images/goal-edit.png)

*The goal for steps 1, 2 and 4, in a test copy of darktable 5.8. The photos in it are drawings, and most new buttons don't do anything yet. [The Library](images/goal-library.png)*

## The plan

| Step | What you get | Size | How sure |
|---|---|---|---|
| **1. The Lightroom window** | Dark colors, compact sliders, the icon strip, buttons under the photo, a Filter button instead of darktable's bars, Lightroom's keys | Medium | [Specification](../specs/002-lightroom-window/spec.md). Built and tested, being added in small commits |
| **2. Sliders and Crop** | White balance row, Upright, Aspect, own Crop page, Auto with Vibrance and Saturation, Color Calibration | Large | White balance, Upright, Aspect and Crop are tested |
| **3. Presets and versions** | Presets in Edit, your own preset for new photos, versions with names, Favorites, a choice when copying settings, the real original with `\` | Medium | Presets and version names are tested. The original needs a trial |
| **4. Library** | Photos panel with albums as a list, search, target album, pick flag, stacks, Info you can edit, Keywords | Large | Date filters and the Info fields are tested |
| **5. Masks with one click** | Subject, Sky, Background | Large | Trial first. A plugin can run the AI (tested), but putting its mask on the photo hasn't been tried |
| **6. Extras** | Glow, Defringe, Point Color, a curve graph, adjusting directly on the photo, Amount for masks, Edit in Photoshop with your edits, HDR merge, panorama | Small pieces | Glow is tested |
| **7. Remove and clean-up** | Own Remove page with Heal and Clone. Paint over something and AI removes it | Large | Trial first. Healing and the AI worked on a drawing |

- **Why the window comes first:** the pages of steps 2, 3, 4 and 7 open in the icon strip. Built earlier, they'd have to be moved later.
- **Remove and clean-up is last** because the project owner asked for that. Until then the Remove button opens darktable's tool, as it does now.
- **Steps 5 and 7 need a download:** free AI models, 208 MB for the one that removes things. Everything runs on the computer, without internet after that.
- **Each step** gets its own specification and plan, is tested in a separate darktable, installed after a backup, and can be used without the later steps.

**Decided by the project owner** on 2027-01-01: icons at the right edge, dark colors, Lightroom's keys. Color Calibration comes back with step 2, folded, at the bottom: the app has it since Lightroom 10.

## The full list

**Tested** means that a plugin did the main part of it in a test copy of darktable 5.8.0 on Windows. Everything else was only looked up in darktable's source code.

### The window

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Dark colors | Yes | – |  |
| Compact sliders | Yes | – |  |
| Strip of icons at the right edge: Edit, Presets, Versions, Crop, Remove, Masking, Keywords, Info | Yes, in Edit, without Presets | Step 3 | Adds Presets. It starts below the histogram; in Lightroom it runs the full height |
| Strip of icons at the left edge: Add Photos, Photos, Filter | Fixed panels | Step 4 | Built like the right one. The other icons there are Adobe's services |
| Buttons under the photo: grid, compare, detail, stars, labels, flags, sort order, thumbnail size, copy settings, zoom | Yes | – | In Lightroom they are below the filmstrip, here they can only be above it |
| Nothing else on the screen | Yes | – | "Show all darktable panels" brings darktable's own things back |
| "…" menu | Yes | – |  |
| Histogram, clipping warning (J) | Yes | – |  |
| Full screen photo (F) | Yes | – |  |
| Second window | Yes, in the "…" menu | – | It shows the open photo, not the grid |
| Top bar: search, back and forward, export | No | Step 4 | Its place is tested, the search isn't |
| Eye button that turns a section off for a moment | No | Step 6 | Only for sections that don't share a darktable module |
| Light and Dusk colors, other workspaces | No | Not planned | One layout, done well |

### Library

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Add Photos | Yes, with darktable's import window | – |  |
| Photos panel: All Photos, Recently Added, Recent Edits, By Date | darktable's folder list | Step 4, tested | Date filters tested |
| Local: the folders on this computer | Yes, as *Film roll* | Step 4 | Moves into the Photos panel |
| Albums as a list with counts, and folders for albums | A drop-down and six buttons | Step 4 | One click would open an album |
| Add to a chosen album with one key (T) | No | Step 4 |  |
| Album covers, dragging photos onto an album | No | Not possible | A plugin can't draw pictures in a list or receive dragged photos |
| Deleted, emptied after a while | Yes, after 30 days | – |  |
| Search | No | Step 4 | By name, title and keyword. Not "dog on a beach" |
| Filter by stars, label, camera, date | Yes | – | The Filter button opens darktable's bar above the photos |
| Square grid | Yes | – |  |
| Photo grid with different widths | No | Not possible | darktable only draws squares |
| Compare and Survey: photos side by side | Yes | – |  |
| Stars and color labels | Yes | – |  |
| Reject flag | Yes | – |  |
| Pick flag | No, darktable has none | Step 4 | As a keyword. It won't show on the thumbnail |
| File name and stars under the thumbnails | Yes | – |  |
| Stacks | darktable's groups, same key (Ctrl+G) | Step 4 | Adds a button to open and close them |
| Keywords and Info at the right | Right in Library, left in Edit | Step 4 | Own pages in the icon strip |
| Edit title, caption and copyright | No | Step 4, tested |  |
| People, Assisted Culling, automatic stacks, tethering, map | No, or in a hidden darktable view | Not planned |  |
| Videos | No | Not possible | darktable is for photos only |
| Cloud, shared albums, Activity, Community, Learn | No | Not possible | Adobe's online services |

### Edit: sliders

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Auto | Sets six Light sliders | Step 2 | Adds Vibrance and Saturation |
| B&W | Yes | – |  |
| Profile, with pictures | A short list without pictures | Not possible | A plugin can't show live previews |
| Light: Exposure, Contrast, Highlights, Shadows, Whites, Blacks | Yes | – |  |
| Curve | Four sliders, no graph | Step 6 | A button that opens darktable's curve below the panel |
| White balance: As Shot, Auto, Daylight…, eyedropper | No | Step 2, tested |  |
| Temp, Tint, Vibrance, Saturation | Yes | Step 2, tested | Adds the blue-yellow and green-magenta tracks |
| Color Mixer | Yes | – |  |
| Color Grading | Yes, with sliders | – | Color wheels aren't possible in a plugin |
| Point Color | No | Step 6 | Through a color range mask |
| Change a color or tone directly on the photo | Only in darktable's own tools | Step 6 | A button turns darktable's tool on: point at the photo and turn the mouse wheel |
| Texture, Clarity, Dehaze, Vignette, Grain | Yes | – |  |
| Glow | No | Step 6, tested | Bloom and Diffusion. No Halation or Streak |
| Sharpening, Noise Reduction | Yes, with fewer sliders | – |  |
| AI Denoise, Super Resolution | darktable's *Denoise* panel, needs a download | Step 5 | darktable's AI starts on an AMD card (tested); its speed isn't measured yet |
| Lens correction, chromatic aberration | Yes | – |  |
| Defringe | No | Step 6 |  |
| Geometry: Rotate, Vertical, Horizontal | Yes | – |  |
| Upright: Level, Vertical, Full | Only in darktable's own tool | Step 2, tested | One press straightened a tilted building completely |
| Upright: Guided | Only in darktable's own tool | Step 2 | You draw the lines on the photo |
| Geometry: Aspect | No | Step 2, tested |  |
| Geometry: Distortion, Projection, Scale, Offset | No | Not planned | Only Scale has a counterpart in darktable |
| Color Calibration | Built, but hidden | Step 2 | In Lightroom since November 2026, so it can come back |
| Lens Blur | No | Step 5 | Only if the AI trial goes well |
| HDR editing | No | Not possible |  |

### Edit: tools

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Crop: shape, flip, straighten, rotate | darktable's tool, below the panel | Step 2, tested | Own page |
| Remove: heal, clone, size, feather, opacity | darktable's tool, with many extra controls | Step 7, tested | Own page. You drag the spot it copies from; Lightroom picks one by itself |
| Remove with AI: paint over something and it's gone | No | Step 7, tested | Trial first. The AI is tested; painting the area and putting the result back aren't |
| Distraction, dust, blemish and reflection removal, Eye Correction, Expand, Prompt to Edit | No | Not possible | Needs Adobe's AI |
| Masks: Brush, Linear, Radial, Color Range, Luminance Range | Yes, waiting for your check | – |  |
| Masks: Subject, Sky, Background | No | Step 5 | Trial first. A plugin can run the AI (tested); putting its mask on the photo hasn't been tried |
| Masks: Objects, People, Depth | No | Step 5 | Only if the trial goes well |
| Mask sliders for Light and Color | Nine sliders | Step 6 | Adds Amount and Color Grading |
| Mask sliders: Whites, Blacks, Curve, Texture, Clarity, Dehaze, Sharpness | No | Not possible | [Why](../specs/001-lightroom-layout/research.md) |
| Subtract and Intersect | No | Not possible | A plugin can't choose what a shape is subtracted from |

### Presets, versions, sharing

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Presets in Edit | Only in Library | Step 3, tested | No preview when you point at one |
| Your own preset for every new photo | No | Step 3 | darktable tells a plugin when a photo is added |
| Presets made for Lightroom, Adobe's film presets | No | Not possible | darktable can't read them |
| Favorites: your own set of sliders | No | Step 3 |  |
| Versions with names | darktable's duplicates, without names | Step 3, tested |  |
| Show the original (`\`) | Shows the photo as it was when you opened it | Step 3 | The real original needs a trial |
| Copy and paste settings | Yes | Step 3, tested | Adds a choice of settings |
| Undo, reset, history | Yes | – |  |
| Export | Yes, and a whole album to JPG | – |  |
| Drag a photo into another program as a small JPG | Drags the original file | Not possible | A plugin can't change what is dragged |
| Watermark on export, Content Credentials | No | Not planned | darktable has a *watermark* tool, under "Show all darktable panels" |
| Edit in Photoshop | Yes, in Library, but it opens the original without your edits | Step 6 | Lightroom opens a copy with your edits. Adds Lightroom's key |
| HDR merge | Hidden under *Actions on selection* | Step 6 | Adds Lightroom's key |
| Panorama merge | No | Step 6 | Needs the free program Hugin |

## Keys

[All keys that work today](lightroom-interface.md#keyboard-shortcuts-configshortcuts-lightroomtxt). Still to come:

| Key | Lightroom | Today | With |
|---|---|---|---|
| W | white balance eyedropper | shows the photo large | step 2 |
| Shift+G | Guided Upright | – | step 2 |
| Shift+P, Shift+V | Presets, Versions | – | step 3 |
| Ctrl+Shift+S | new version | Ctrl+' does it | step 3 |
| Z, U | pick, unflag | Z zooms | step 4 |
| T | add to the target album | – | step 4 |
| Ctrl+F, Ctrl+K | search, add a keyword | – | step 4 |
| Ctrl+Shift+E | Edit in Photoshop | Export | step 6 |
| Ctrl+H, Ctrl+M | HDR merge, panorama | Ctrl+H shows darktable's top bar | step 6 |

## What the tests showed

- **Upright:** first find the lines, then press Vertical, Full or Level. A tilted building came out straight.
- **White balance:** As Shot, a fixed temperature and the eyedropper all worked on a raw.
- **Own bars:** a plugin can put panels in the top bar, above and below the photo, and at the bottom of both columns. The [project rules](../.specify/memory/constitution.md) still say "only in the left column or at the top of the right column"; correcting that needs the owner's approval.
- **Healing:** one click covered a red ball in the sky but left a colored shadow, because darktable copies from right beside the spot. After dragging that second circle away, the ball was gone without a trace.
- **AI:** since 5.8 a plugin can run AI models inside darktable. The free model [LaMa](https://huggingface.co/Carve/LaMa-ONNX) (Apache 2.0, 208 MB) removed a signpost in 1.4 seconds, after 8 seconds of loading, on a Ryzen 7 5800X. On the RX 9060 XT darktable's AI started, but this model stopped with an error.

| Before | After: the signpost removed by AI, inside darktable |
|---|---|
| ![A signpost in front of mountains](images/remove-before.png) | ![The same picture without the signpost](images/remove-after.png) |

## Sources

- [What's new in Lightroom, November 2026](https://www.lightroomqueen.com/whats-new-in-lightroom-2026-11/) and [December 2026](https://www.lightroomqueen.com/whats-new-in-lightroom-2026-12/), Lightroom Queen
- [Keyboard shortcuts for the Lightroom app](https://www.lightroomqueen.com/downloads/shortcuts/lightroomcc-shortcuts.pdf), Lightroom Queen
- [Lightroom 10: Glow, Vectorscope, tethering](https://www.newsshooter.com/2026/11/10/adobe-releases-lightroom-classic-16-0-and-lightroom-10-0-glow-vectorscope-ai-depth-masks-and-tethering-on-lightroom-desktop/), Newsshooter
- [The new workspaces](https://blog.thomasfitzgeraldphotography.com/blog/2026/11/lightroom-desktop-gets-the-option-to-use-the-lightroom-classic-layout), Thomas Fitzgerald
- darktable 5.8.0's source code and tests in a separate darktable
