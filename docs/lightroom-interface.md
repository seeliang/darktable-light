# Lightroom-style interface

What darktable looks like after `install.cmd`, which keys it has, and how to change that. It follows the **newer Lightroom app**, not Lightroom Classic.

## The window

| Place | Library | Edit |
|---|---|---|
| **Left** | Add photos, [Photos](collections-export.md) (all, recent, by date and folder, albums), Deleted | Photos, Deleted, Denoise, Export. History opens here when you press its icon |
| **Right** | Presets, Info, Keywords, Export, Denoise, Actions on selection | Histogram and sliders. At the right edge the icons: Edit, Versions, Crop, Remove, Masking, "…", Keywords, Info, History |
| **Under the photos** | Grid, Compare, Detail; Filter, sort order; stars, color label, pick, reject; Copy, Paste; stacks; smaller and larger photos; Edit, "…" | Grid, Compare, Detail; Filter; stars, color label, pick, reject; Copy, Paste; Fit / 100%; filmstrip |

- **The buttons change** the selected photos in the Library, and the open photo in Edit. In **Compare**, click on one of the photos first: it gets a frame, and the buttons change that one. *Edit* opens it, or the first photo if you haven't clicked on one. The Library shows the grid afterwards.
- **The same star or label again** takes it off.
- **Filter** opens darktable's filter bar above the photos. The button stays lit while a filter hides photos.
- **Under each photo** are its file name and stars. New photos have no star; darktable gives them one.
- **One click** in Edit's filmstrip opens a photo, after darktable's double-click delay. Ctrl+click selects several. Preferences > lua options > *one click opens a photo in Edit* turns that off.
- **The filmstrip stays put:** it only scrolls when the open photo would be out of view.

What is different from Lightroom, with reasons: [the window's specification](../specs/002-lightroom-window/spec.md#differences-from-lightroom-with-reasons).

## What is hidden, and how to show it

**"…" > Show all darktable panels** brings everything back, without a restart. The same button hides it again. Library and Edit each remember it. **F9** does the same until you change views, and works even if these plugins don't run.

| Hidden in | What |
|---|---|
| Both views | darktable's logo, view switch, filter and sort bar, settings icons, its buttons and messages around the photo, the triangles at the window's edges, the two icons on each panel's title, the file type on the photos |
| Library | The panels for selecting, history, metadata, geotagging, filters, recent collections and scripts. The timeline: **F6** |
| Edit | Navigation preview, snapshots, color picker, the list of modules |

- **Other views** (map, print, slideshow, tethering) look like darktable. To get there: show all panels in the Library, then use the menu at the top right.
- **More modules in Edit:** show all panels, then choose the preset *lightroom-like* in the menu next to the module tabs. *lightroom-tools* is the short list.
- **Preferences:** "…" > *Darktable's preferences*.
- **If a part of these plugins doesn't start**, darktable's own bars come back by themselves within 15 seconds.
- **Always hidden:** the panel for the order of the modules, because showing and hiding it can crash darktable 5.8.

To change what is hidden, edit `config/layout.conf` and run `install.cmd` again.

## All modules in tabs: preset `lightroom-like`

Not the default since 2026-12-31: `lightroom-tools` is (crop, retouch, rotate and perspective, exposure and color balance rgb).

`apply.py` writes a module-group preset into `data.db` and selects it through `plugins/darkroom/modulegroups_preset`. You can also pick it from the presets menu at the top of the right-hand module panel.

**Quick access panel (Lightroom "Basic")**, in Lightroom's order:

| Lightroom | darktable module / slider |
|---|---|
| Temp / Tint | white balance: temperature, tint |
| Exposure | exposure |
| Contrast | AgX: contrast |
| Highlights / Shadows | contrast & texture: highlights, shadows |
| Whites | AgX: white relative exposure |
| Blacks | AgX: black relative exposure |
| (Auto, for whites/blacks only) | AgX: auto tune levels |
| Texture | contrast & texture: fine details |
| Clarity | contrast & texture: medium details |
| Dehaze | haze removal: strength |
| Vibrance / Saturation | color balance rgb: global vibrance, global saturation |
| Straighten | rotate and perspective: rotation |
| Lens corrections, noise | lens correction, denoise (profiled) |

**Tabs:**

| Tab | Modules |
|---|---|
| basic | white balance, color calibration, exposure, AgX, highlight reconstruction, tone equalizer, contrast & texture, haze removal, color balance rgb |
| tone curve | rgb curve, tone curve, rgb levels, levels, tone equalizer, sigmoid, filmic (for older edits) |
| color mixer (HSL) | color equalizer, color zones, color calibration, monochrome, color harmonizer, primaries, saturation curve |
| color grading | color balance rgb, split-toning, colorize, LUT 3D |
| detail | sharpen, diffuse or sharpen, denoise, raw denoise, astrophoto denoise, hot pixels, contrast & texture |
| lens and crop | lens correction, chromatic aberrations, rotate and perspective, crop, orientation, retouch, liquify, enlarge canvas |
| effects | vignetting, grain, bloom, soften, graduated density, blurs, low light, framing, watermark |
| calibration | color calibration, input/output color profile, demosaic, raw black/white point, highlight reconstruction, negadoctor |

To change the layout, edit `QAP` and `GROUPS` in `scripts/apply.py` and run it again.

- **Module names:** the internal names are the plugin DLL names in `<darktable>\lib\darktable\plugins\lib<name>.dll`.
- **Widget IDs:** quick-panel entries are `module/widget`, or `module/section/widget` for modules that group their sliders into sections, as AgX does (`agx/curve/contrast`). A section exists only where the module's code declares one: AgX Whites/Blacks are `agx/white relative exposure` / `agx/black relative exposure`, and only the auto-tune picker is `agx/exposure range/auto tune levels`. darktable's own presets list some IDs (`strings lib/darktable/plugins/lighttable/libmodulegroups.dll`); for others, check the module's source or run `tests/run.sh basic_plus`.

### Tone mapper: AgX instead of sigmoid

Lightroom's Basic panel has **Whites** and **Blacks**. darktable's default tone mapper, sigmoid, has no equivalent, but **AgX** does: *white relative exposure* and *black relative exposure*. So `config/lightroom.conf` sets `plugins/darkroom/workflow=scene-referred (AgX)`. That's the same as Preferences → processing → *auto-apply pixel workflow defaults*.

- **New edits only:** only photos opened for the first time get AgX. Photos already edited keep sigmoid. To switch one, discard its history in the lighttable (*selected images → discard history*) and open it again; this loses its edits.
- **No sigmoid or filmic in the quick panel:** touching their sliders would turn on a second tone mapper on top of AgX. They're kept in the *tone curve* tab for older edits.
- **Auto tune levels:** AgX's *auto tune levels* sets Whites and Blacks from the photo. The Edit panel's Auto doesn't use it; it measures the photo itself and sets four more sliders.

## Panel behaviour (`config/lightroom.conf`)

| Setting | Effect |
|---|---|
| `darkroom/ui/sidebar_scroll_default=true` | The mouse wheel scrolls the panel and doesn't change the slider under the pointer. |
| `darkroom/ui/single_module=false` | Several modules can be open at once, like Lightroom panels. |

## Histogram (`config/lightroom.conf`)

By default darktable's scope module (top right) shows a **waveform** on a logarithmic scale. This setup switches it to an RGB histogram on a linear scale, with all three channels overlaid, like Lightroom's.

| Setting | Value |
|---|---|
| `plugins/darkroom/histogram/mode` | `histogram` (others: `waveform`, `rgb parade`, `vectorscope`) |
| `plugins/darkroom/histogram/histogram` | `linear` (darktable default `logarithmic`) |
| `plugins/darkroom/histogram/show_red/green/blue` | `true` |

Compared with Lightroom:

- **Switching scopes:** hover over the histogram to get buttons for the scope type, linear/log, and the R/G/B channels. Ctrl+scroll over it changes its height. Ctrl+Shift+H hides it.
- **Drag to adjust:** dragging in the histogram adjusts the **exposure** module. The left part changes the black level and the right part changes exposure. Lightroom's five zones (blacks, shadows, exposure, highlights, whites) don't exist; use the sliders instead.
- **Clipping indicators:** there are no clipping triangles. Press **J** for the clipping overlay on the image, or Shift+O for raw clipping.
- **Exposure info:** shutter, aperture, focal length and ISO are on the Info page (**I**), not under the histogram. darktable's own line with them is under the photo with *Show all darktable panels* (`plugins/darkroom/image_infos_position=bottom`).

## Keyboard shortcuts (`config/shortcuts-lightroom.txt`)

They work as in Lightroom, and never while you type in a text field. Many of them, such as E, G and C, only start to work a few seconds after darktable has opened.

**Everywhere**

| Key | What it does |
|---|---|
| G | The grid, from Edit, Detail or Compare |
| E | Library: open the photo in Edit. Edit: back to the sliders |
| D | Detail: one photo, large (Library) |
| Alt+C, N | Compare the selected photos (Library) |
| F | Only the photo, on the whole screen. F again brings everything back |
| 0 to 5 | Stars |
| 6, 7, 8, 9 | Red, yellow, green, blue label. F1 to F5 also work |
| Z, U, X | Pick, no flag, reject |
| Ctrl+G, Ctrl+Shift+G | Put the selected photos in a stack, take it apart (Library) |
| Ctrl+F | Filter bar with the search box: click in it and type. It finds file names, folders, titles, captions, keywords and cameras. Ctrl+F again closes the bar, and the search stays on |
| T | Add to the [target album](collections-export.md), or take out of it |
| Delete | Move to [Deleted](deleted-group.md) |
| Ctrl+A | Select all photos (Library) |
| Ctrl+C, Ctrl+V | Copy and paste the edits. Each photo keeps its own crop, straightening and perspective |
| Ctrl+Shift+C | Choose which edits to copy. Here the crop can come along |
| Ctrl+Shift+V | Paste the edits |
| Ctrl+Alt+V | Choose which edits to paste |
| Ctrl+' | Virtual copy. Ctrl+D also works |
| Ctrl+[, Ctrl+] | Rotate left, right |
| Ctrl+Z, Ctrl+Shift+Z | Undo, redo. Pasted edits can take Ctrl+Z twice: once for the crops that were kept, once for the edits |
| Ctrl+R, Ctrl+Shift+R | Reset the edits. It asks first, and Ctrl+Z undoes it |
| Shift+E, Ctrl+Shift+E | Export |
| Ctrl+H | HDR merge: one photo out of several exposures (Library) |
| Ctrl+M | Panorama: one wide photo out of several that overlap (Library) |
| Ctrl+Shift+I | Copy photos from a camera or card and add them (Library) |
| P or F7, F8 | Left, right column |
| / or F6 | Filmstrip |
| Tab | All columns and bars |

**In Edit**

| Key | What it does |
|---|---|
| Shift+A, Ctrl+U | Auto |
| V | Black & white |
| C | Crop. Enter applies it |
| W | White balance eyedropper |
| Shift+G | Guided Upright |
| H, Q | Remove |
| M | Masking |
| B, L, R | New brush, linear or radial mask |
| Shift+C, Shift+I | New mask by color or brightness |
| O | While masking: show the mask. Otherwise: guide lines |
| [, ] | Smaller or larger brush, mask or spot |
| Ctrl+1 to Ctrl+5, Ctrl+7 | Open or close Light, Color, Effects, Detail, Optics, Geometry |
| I, K | Info: title, caption, copyright and how the photo was taken. Keywords: type, and Enter adds them; a click takes one off |
| Shift+P, Shift+V | Presets, Versions |
| Ctrl+Shift+S | New named version |
| Space | Fit or 100% |
| Left, right arrow | Previous, next photo. Backspace also goes back |
| \\, Y | Before and after: the photo as it was when you opened it |
| J | Clipping warning |
| Ctrl+Alt+F | The photo in a second window |

**darktable keys that do something else now**

| darktable's key | New place |
|---|---|
| C, E (crop, exposure) | C and the slider in the Edit panel |
| D (Edit), L (Library) | E, G |
| F (large photo) | D, or hold W |
| G (guide lines), O (clipping) | O, J |
| R (reject), X (compare) | X, N |
| Shift+X, Ctrl+X (other ways to compare) | Shift+N, Ctrl+N |
| Ctrl+Shift+V (choose what to paste) | Ctrl+Alt+V |
| [, ] (rotate) | Ctrl+[, Ctrl+] |
| Space (next photo) | Right arrow |
| Arrows (move the enlarged photo) | drag it with the mouse |
| Ctrl+Shift+R (right column) | F8 |
| H (list of keys) | "…" > *Darktable's preferences* > shortcuts |
| M, P, T (map, print, tethering) | "…" > *Show all darktable panels*, then the menu at the top right |
| B (triangles at the edges) | they come with *Show all darktable panels* |
| I (details on the photos) | Info |
| Ctrl+R (compare only selected photos) | a button under the photos, with *Show all darktable panels* |
| V (live view while tethering) | the button in that view |
| Delete (remove from the library) | the *Actions on selection* panel. In Edit, a right-click removes a mask's shape |

**Not possible:** P as Lightroom's pick flag, because darktable has none: use stars. Copying and pasting edits with the mouse: darktable has no menu on the photos.

**For changing them:** darktable puts back every key of its own that is simply deleted. `apply.py` writes `key=disabled;action` instead, one for each `-` line. Commands that only exist in one view can share a key with one of the other view.

## HDR merge and Panorama

**HDR merge** (**Ctrl+H**): select two or more **raw** photos of the same scene with different exposures in the Library. darktable makes one photo out of them, a DNG beside the first one. It lines them up by itself first.

**Panorama** (**Ctrl+M**): select two or more photos in the Library that overlap by about a third.

- It needs the free program [Hugin](https://hugin.sourceforge.io/download/). Install it with its normal settings; it's found by itself. Without it, a message says so.
- The new photo is beside the first one, `<name>-Pano.tif` (16 bit). It is in the albums that all the photos are in. The photos themselves aren't changed.
- The photos go in with their edits. Edit the brightness and color of the wide photo afterwards, rather than of each part.
- Photos that don't overlap enough give a message and no panorama. The bar at the bottom left shows the progress, and its **x** stops it.
- Unlike Lightroom: no preview, no choice of the projection and no Boundary Warp. The empty edges are cut off.

## Plugins (`config/plugins.conf`)

darktable plugins are Lua scripts. About 80 come with the install in `<darktable>\share\darktable\lua-scripts`. Turn them on or off in the **script manager** panel of the lighttable; the on/off state is stored as `lua/script_manager/<folder>/<script>=TRUE` in `darktablerc`.

| Plugin | Why |
|---|---|
| auto_snapshot | Takes a snapshot whenever a photo opens in darkroom, so `\` works as before/after. |
| apply_camera_style (**off** since 2026-12-27) | Starts from a look that matches the camera's JPEG, like Lightroom's default colours. darktable's default is flatter. Switched off because the bundled camera styles switch filmic on but predate AgX, so with the AgX workflow every photo ends up with two tone mappers (found 2026-12-27: 249 of 252 photos). Use basic+'s tone mapper switch to keep one |
| OpenInExplorer | "Show in Explorer". |
| ext_editor (**off** since 2027-01-02) | darktable's panel for Photoshop, GIMP and others. Editing in another program isn't part of this project |

This project's own plugins, in the folder *lightroom*:

| Plugin | What it does |
|---|---|
| lightroom basic+ | The Edit panel: sliders, icons at the right edge, Crop, Remove, Masking. See [basic-plus.md](basic-plus.md) |
| lightroom bar | The buttons under the photos |
| lightroom layout | Full screen, *Show all darktable panels*, one click in the filmstrip |
| lightroom guard | Brings darktable's own bars back if one of the three above doesn't run |
| lightroom collections | [Photos and albums](collections-export.md) |
| lightroom deleted | [Deleted](deleted-group.md) |

Also worth a look:

- **autostyle:** applies a style automatically on import, like Lightroom's import presets.
- **image_path_in_ui:** shows the file path.
- **harmonic_armature_guide:** extra crop guides.

## Lightroom names (`config/names.conf`, `config/lightroom-names.txt`)

darktable's labels come from language files. `scripts/lightroom-names.py` builds an extra English variant, **en@lightroom**: darktable's own `en@truecase` (sentence case, like Lightroom: *Exposure*, not *exposure*) plus these renames:

| darktable | en@lightroom |
|---|---|
| lighttable / darkroom (views) | **Library / Edit** (Lightroom says Develop) |
| haze removal | Dehaze |
| color equalizer | HSL / color |
| color balance rgb | Color grading |
| rotate and perspective | Geometry |
| lens correction | Lens corrections |
| denoise (profiled) | Noise reduction |
| rgb primaries | Calibration |
| import | Add photos |
| collections | Dates and folders |
| retouch | Remove (the deprecated old *spot removal* becomes *Spot removal (old)*) |
| sharpen | Sharpening |
| fall-off start / fall-off radius (vignetting) | Midpoint / Feather |

**Only safe renames:** a string is renamed only if it means the same thing everywhere darktable uses it (checked in the 5.8 source). `vignetting` stays, because the lens correction module uses the same string for its vignetting slider. `coarseness` stays (grain and local contrast), and so do common words like brightness, strength and amount.

**Nothing breaks:** shortcuts, action paths, presets, the module-group preset and the basic+ panel all use darktable's untranslated names. Checked: all 82 panel paths resolve under en@lightroom.

**Install / switch:** `apply.py --only names` builds the file into `share\locale\en@lightroom\` in darktable's program folder and selects it. darktable 5.8 stores the interface language in **`darktablerc-common`**, not `darktablerc`. To go back: Preferences → general → interface language → the default, or *en@truecase* for sentence case without renames. A darktable update can replace `share/locale`, so run `--only names` again afterwards.

## Colors and size

- **Colors:** darktable's theme `darktable-elegant-darker` with closer rows, from `config/theme.conf`. `config/hide-darktable.css` adds Lightroom's nearly black background around the photos, and goes into darktable's `user.css`.
- **Size:** "…" > *Darktable's preferences* > general > font size. The buttons and icons grow with it, and with the size set in Windows.
- **Another theme:** choose it in the same place. The next `install.cmd` sets this one again.
