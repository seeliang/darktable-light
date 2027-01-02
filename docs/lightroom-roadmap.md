# Lightroom layout and features: the full list and the plan

What the newer Lightroom app has, what this setup has today, and what comes next. Compared with Lightroom 10.1 (December 2026) on 2027-01-01. Lightroom 10 changed the layout in November: its tools are now strips of icons at the left and right edge.

**84 items: 60 work today, 8 are still open, 4 aren't planned, 12 aren't possible.** What is open needs a decision or a download first.

![The goal for Edit](images/goal-edit.png)

*The goal for steps 1, 2 and 4, as it was drawn before they were built. The photos in it are drawings. [The Library](images/goal-library.png)*

## The plan

| Step | What you get | Size | How sure |
|---|---|---|---|
| **1. The Lightroom window** ✓ | Dark colors, compact sliders, the icon strip, buttons under the photo, a Filter button instead of darktable's bars, Lightroom's keys | Medium | Done: [specification](../specs/002-lightroom-window/spec.md) |
| **2. Sliders and Crop** ✓ | White balance row, Upright, Aspect, own Crop page, Auto with Vibrance and Saturation, Color Calibration | Large | Done: [specification](../specs/003-sliders-and-crop/spec.md) |
| **3. Presets and versions** ✓ | Presets in Edit, your own preset for new photos, versions with names, Favorites, a choice when copying settings | Medium | Done: [specification](../specs/004-presets-and-versions/spec.md) |
| **4. Library** ✓ | Photos panel with albums as a list, Back and Forward, search, target album, pick flag, stacks, Info you can edit, Keywords | Large | Done: [specification](../specs/005-library/spec.md) |
| **5. Masks with one click** | Subject, Sky, Background | Large | The trial worked: a plugin can run the AI and put its mask on the photo ([specification](../specs/008-select-subject/spec.md)). It needs a download and waits for the owner |
| **6. Extras** ✓ | Glow, Defringe, Point Color, a curve graph, adjusting directly on the photo, Amount for masks, HDR merge. *Edit in Photoshop* was built and taken out again: out of scope. Panorama waits: it needs the free program Hugin | Small pieces | Done: [specification](../specs/006-extras/spec.md) |
| **7. Remove and clean-up** | Own Remove page with Heal and Clone ✓. Paint over something and AI removes it | Large | The page is done: [specification](../specs/007-remove/spec.md). The AI needs a download of 208 MB and waits for the owner |

- **Why the window comes first:** the pages of steps 2, 3, 4 and 7 open in the icon strip. Built earlier, they'd have to be moved later.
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
| Strip of icons at the right edge: Edit, Presets, Versions, Crop, Remove, Masking, Keywords, Info | Yes, in Edit (with Favorites) | – | Starts below the histogram; in Lightroom it runs the full height |
| Strip of icons at the left edge: Add Photos, Photos, Filter | Fixed panels | Open question | It would stand inside darktable's column and not make it narrower, so it adds little. The other icons there are Adobe's services |
| Buttons under the photo: grid, compare, detail, stars, labels, flags, sort order, thumbnail size, copy settings, zoom | Yes | – | In Lightroom they are below the filmstrip, here they can only be above it |
| Nothing else on the screen | Yes | – | "Show all darktable panels" brings darktable's own things back |
| "…" menu | Yes | – |  |
| Histogram, clipping warning (J) | Yes | – |  |
| Full screen photo (F) | Yes | – |  |
| Second window | Yes, in the "…" menu | – | It shows the open photo, not the grid |
| Top bar: search, back and forward, export | Yes, in other places: Ctrl+F, arrows in the Photos panel, Export panel | – |  |
| Eye button that turns a section off while you hold it | No | Not possible | A plugin only hears that a button was clicked, not that it's held down |
| Light and Dusk colors, other workspaces | No | Not planned | One layout, done well |

### Library

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Add Photos | Yes, with darktable's import window | – |  |
| Photos panel: All Photos, Recently Added, Recent Edits, By Date | Yes | – | The last 30 days. Dates open as a list below |
| Local: the folders on this computer | Yes, *Folders* in the Photos panel | – |  |
| Albums as a list with counts | Yes, one click opens an album | – | No folders for albums |
| Add to a chosen album with one key (T) | Yes | – |  |
| Album covers, dragging photos onto an album | No | Not possible | A plugin can't draw pictures in a list or receive dragged photos |
| Deleted, emptied after a while | Yes, after 30 days | – |  |
| Search (Ctrl+F) | Yes, in the Filter bar | – | By name, folder, title, caption, keyword and camera. Not "dog on a beach" |
| Filter by stars, label, camera, date | Yes | – | The Filter button opens darktable's bar above the photos |
| Square grid | Yes | – |  |
| Photo grid with different widths | No | Not possible | darktable only draws squares |
| Compare and Survey: photos side by side | Yes | – |  |
| Stars and color labels | Yes | – |  |
| Reject flag | Yes | – |  |
| Pick flag (Z, U) | Yes, under the photos and as *Picked* in the Photos panel | – | Kept as a keyword. It doesn't show on the thumbnail |
| File name and stars under the thumbnails | Yes | – |  |
| Stacks (Ctrl+G, Ctrl+Shift+G) | Yes, with a button under the photos | – | darktable's groups. Its own sign on the photo opens just that stack |
| Keywords and Info at the right | Yes. In Edit you can also change title, caption and copyright | – |  |
| Edit title, caption and copyright | Yes, on the Info page (I) | – |  |
| People, Assisted Culling, automatic stacks, tethering, map | No, or in a hidden darktable view | Not planned |  |
| Videos | No | Not possible | darktable is for photos only |
| Cloud, shared albums, Activity, Community, Learn | No | Not possible | Adobe's online services |

### Edit: sliders

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Auto | Sets Light sliders, Vibrance and Saturation | – |  |
| B&W | Yes | – |  |
| Profile, with pictures | A short list without pictures | Not possible | A plugin can't show live previews |
| Light: Exposure, Contrast, Highlights, Shadows, Whites, Blacks | Yes | – |  |
| Curve | Yes, four sliders, and a button for the graph | – | The graph opens below the page |
| White balance: As Shot, Daylight…, eyedropper | Yes (W) | – |  |
| Temp, Tint, Vibrance, Saturation | Yes, with blue-yellow and green-magenta tracks | – |  |
| Color Mixer | Yes | – |  |
| Color Grading | Yes, with sliders | – | Color wheels aren't possible in a plugin |
| Point Color | Yes, in Color Mixer | – | It makes a mask with a color range |
| Change a color or tone directly on the photo | Yes, *On the photo* in Curve and Color Mixer | – | You turn the mouse wheel instead of dragging |
| Texture, Clarity, Dehaze, Vignette, Grain | Yes | – |  |
| Glow | Yes, in Effects | – | No Halation or Streak |
| Sharpening, Noise Reduction | Yes, with fewer sliders | – |  |
| AI Denoise, Super Resolution | darktable's *Denoise* panel, needs a download | Step 5 | darktable's AI starts on an AMD card (tested); its speed isn't measured yet |
| Lens correction, chromatic aberration | Yes | – |  |
| Defringe | Yes, one slider | – | Purple and green can't be set apart |
| Geometry: Rotate, Vertical, Horizontal | Yes | – |  |
| Upright: Level, Vertical, Full | Yes, in Geometry | – |  |
| Upright: Guided | Yes (Shift+G) | – | You draw lines on the photo, then press it again |
| Geometry: Aspect | Yes, with Constrain crop | – |  |
| Geometry: Distortion, Projection, Scale, Offset | No | Not planned | Only Scale has a counterpart in darktable |
| Color Calibration | Yes, folded at the bottom | – |  |
| Lens Blur | No | Step 5 | Only if the AI trial goes well |
| HDR editing | No | Not possible |  |

### Edit: tools

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Crop: shape, flip, straighten, rotate | Yes, own Crop page | – |  |
| Remove: heal, clone, size, feather, opacity | Yes, own Remove page | – | You drag the spot it copies from; Lightroom picks one by itself |
| Remove with AI: paint over something and it's gone | No | Step 7, tested | Trial first. The AI is tested; painting the area and putting the result back aren't |
| Distraction, dust, blemish and reflection removal, Eye Correction, Expand, Prompt to Edit | No | Not possible | Needs Adobe's AI |
| Masks: Brush, Linear, Radial, Color Range, Luminance Range | Yes, waiting for your check | – |  |
| Masks: Subject, Sky, Background | No | Step 5, tested | A mask from a file works, also after cropping. The AI that makes it needs a download |
| Masks: Objects, People, Depth | No | Step 5 | Only if the trial goes well |
| Mask sliders for Light and Color | Nine sliders and Amount | – | No Color Grading. Amount ends at 100, Lightroom's at 200 |
| Mask sliders: Whites, Blacks, Curve, Texture, Clarity, Dehaze, Sharpness | No | Not possible | [Why](../specs/001-lightroom-layout/research.md) |
| Subtract and Intersect | No | Not possible | A plugin can't choose what a shape is subtracted from |

### Presets, versions, sharing

| Lightroom | Here today | Next | Note |
|---|---|---|---|
| Presets in Edit | Yes, in the Presets page | – | No preview when you point at one |
| Your own preset for every new photo | Yes, in Presets > On import | – | Applied automatically on import |
| Presets made for Lightroom, Adobe's film presets | No | Not possible | darktable can't read them |
| Favorites: your own set of sliders | Yes, in the Favorites page | – |  |
| Versions with names | Yes, in the Versions page | – |  |
| Show the original (`\`) | Shows the photo as it was when you opened it | Needs another trial | The first way to show the real original could lose your edits. [What happened](../specs/004-presets-and-versions/research.md) |
| Copy and paste settings | Yes, each photo keeps its own crop. Copy… lets you choose | – |  |
| Undo, reset, history, the eye of a section | Yes. Point at the name of a slider or a section | – | [Specification](../specs/009-reset-and-eye/spec.md) |
| Export | Yes, and a whole album to JPG | – |  |
| Drag a photo into another program as a small JPG | Drags the original file | Not possible | A plugin can't change what is dragged |
| Watermark on export, Content Credentials | No | Not planned | darktable has a *watermark* tool, under "Show all darktable panels" |
| Edit in Photoshop | No | Not planned | Out of scope, decided by the owner on 2027-01-02 |
| HDR merge | Yes (Ctrl+H) | – | Not tried with real raws yet |
| Panorama merge | No | Needs a download | The free program Hugin |

## Keys

[All keys that work today](lightroom-interface.md#keyboard-shortcuts-configshortcuts-lightroomtxt). Still to come:

| Key | Lightroom | Today | With |
|---|---|---|---|
| Ctrl+M | Panorama | – | Hugin |

## What the tests showed

- **Upright:** first find the lines, then press Vertical, Full or Level. A tilted building came out straight.
- **White balance:** As Shot, a fixed temperature and the eyedropper all worked on a raw.
- **Own bars:** a plugin can put panels in the top bar, above and below the photo, and at the bottom of both columns. The [project rules](../.specify/memory/constitution.md) still say "only in the left column or at the top of the right column"; correcting that needs the owner's approval.
- **Healing** (the trial before the Remove page): one click covered a red ball in the sky but left a colored shadow, because darktable copies from right beside the spot. After dragging that second circle away, the ball was gone without a trace.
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
