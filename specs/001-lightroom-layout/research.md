# Research: Lightroom Layout

Tested on 2026-12-31 in a throwaway darktable 5.8.0 (own settings, copies of 2 raw photos, 2400 x 1500 window), or read in the 5.8.0 source. Each item says which.

## R1. Panel order and side

- **Decision**: the installer writes `plugins/<view>/[0/]<panel>_position` and `_visible`. A negative position moves a panel to the other side.
- **Rationale**: tested. Library showed exactly the order in the spec, with Info on the right and Albums and Deleted on the left. A Lua plugin can change `visible`, but `position` is read-only to it.
- **Limits**: in Edit, every movable panel stays in the left column. Equal or neighbouring numbers mix with darktable's own panels when all are shown (snapshots landed between Albums and Deleted), so our numbers must stay clear of darktable's.
- **Alternatives**: changing the position inside our plugins only covers our own panels.

## R2. One switch for all panels

- **Decision**: a small Lua plugin, `lua/lightroom/layout.lua`, sets `visible` on a fixed list per view.
- **Rationale**: tested. 8 panels in Library and 11 in Edit switched in 1 to 2 seconds, in both directions, without a restart. darktable saves the state itself.
- **Alternatives**: a second settings file needs a restart (fails FR-007). darktable's own right-click menu does one panel at a time.

## R3. Panels that ignore the hide setting

- **Timeline**: darktable switches it back on whenever the photo grid opens (`views/lighttable.c`). **Decision**: hide the bottom strip in Library instead, and keep the filmstrip in Edit. Tested. F6 shows it.
- **Masking panel**: reports itself as visible, but takes no space in its default setting. **Decision**: leave it alone.

## R4. Crop, Remove and Masking don't fit

- **Finding**: tested. The right column's top part doesn't scroll. With today's Basic section open, our panel fills the column and the module list is off the screen.
- **Decision**: a tool row with Crop, Remove, Masking and Geometry at the top of our panel. Pressing one folds our sections and opens the tool below. Leaving the tool opens the sections again.
- **Rationale**: tested by hand from a script. With the sections folded, crop fits completely on screen.
- **Alternatives**: a plain module list below the panel is only reachable after folding sections by hand (fails SC-003).

## R5. Masks need their own adjustment

- **Finding**: in darktable a mask limits the whole module. A mask on the normal exposure module would also limit the photo's base exposure to the mask.
- **Decision**: Masking creates a second copy of the module, or opens the one that is there.
- **Rationale**: tested. The copy starts at 0 and the base exposure keeps its value.
- **Risk**: tested. After a copy is made, darktable's default target becomes the newest copy. Our sliders use the default target, so Exposure would move the mask. The panel now always addresses the first copy (tested for Exposure and Vibrance, with a second copy present). Same check for color balance rgb, which Vibrance, Saturation and Color Grading use.

- **Update (2026-12-31)**: each mask is a copy of color balance rgb instead of exposure, because that one module can do all six sliders. Tested: a new copy leaves the photo unchanged, and power luminance = contrast = EV / 12.44 is an exact gain. Subtract is not possible for a plugin: no action selects the group a new shape goes into.

## R6. Module list

- **Decision**: replace the 8 tabs with one tab, "tools": crop, retouch, rotate and perspective, exposure, color balance rgb. No quick access panel.
- **Rationale**: tested. darktable's "active modules" button stays next to it and lists every module in use, also hidden ones (read in the source).
- **Compatibility**: today's 8 tabs stay available as a second preset, "lightroom-like (all modules)".

## R7. Undo and before/after with panels hidden

- Undo works while history and snapshots are hidden (tested). Before/after uses darktable's own key and doesn't need the snapshots panel (assumed).

## R8. Keys

- G already opens the grid, D opens Edit and C crops. E is a full-size preview today. Ctrl+1 to Ctrl+6 have to be checked against darktable's defaults and by a real key press, which scripts can't do.

## R9. One click on a thumbnail

- **Library**: one click already selects, but keys and buttons act on the photo under the mouse. **Decision**: the setting `plugins/lighttable/act_on=false`.
- **Strip in Edit**: one click only selects, a double click opens (`src/dtgtk/thumbtable.c`). **Decision**: `layout.lua` opens the photo. A click sends 3 selection events at once, Ctrl+click sends 1, which is how it tells them apart. Can be switched off in preferences.
- darktable waits for the double-click time (about half a second) before it reports a single click, so opening has that delay.

## R10. Startup crash in test copies

- Test copies sometimes die at startup with heap corruption (0xc0000374). It also happens with none of this repo's panels loaded. The reason was found later: [R14 of the next feature](../002-lightroom-window/research.md).

## R11. One tool in the column (2026-12-31)

- **Finding**: darktable's module list always shows one page, and only a module's "show" action turns the page ("focus" doesn't).
- **Decision**: one page per tool, and a first page with one unneeded module (external raster masks) that `config/hide-darktable.css` makes invisible, so the list looks empty.
- **Keys**: plugin keys apply in every view. Enter stays on `iop/crop;focus;off`, or it would stop selecting photos in the Library. The panel closes the crop tool when crop loses the focus.

## R12. Color and Luminance Range (2026-12-31)

- **Decision**: a parametric channel in the mask, hue (`iop/blend/shapes/hz`) or luminance (`Jz`), and darktable's own area picker (`iop/blend/pickers/set range`).
- **Findings**: the picker only answers while such a channel is there, which is how the panel recognizes these masks. Turning *edit on canvas* on stops the picker.
- **Grain**: a range alone breaks up into speckles at Exposure -2. Blur alone stays patchy; feathering radius 50 with blur 5 is clean. The Feather slider sets both.
- **Limits**: no action sets the width of the range, so there is no Refine slider. Hue ignores how strong a color is, so near-gray areas can be partly included.

- **Masking (2026-12-31)**: a copy keeps working while its row is on a page that isn't shown, as long as it gets the focus after the page is turned. So the panel turns to the empty page, then focuses the mask.

## R13. Freeze with photos on Google Drive (2026-12-31)

- darktable locked up on *Delete* of a mask. Thread stacks: the window waits in `dt_dev_pixelpipe_stop_and_lock_all` for the image processing, which waited in `dt_imageio_open_rawspeed` for a raw file on `G:`. One photo there couldn't be read within 40 s.
- Not caused by the panel, and a plugin can't prevent it. Photos have to be on the computer: see docs/backup-google-drive.md.

## R14. Temp, Tint and Hue for masks (2026-12-31)

- **Finding**: Lightroom has Temp, Tint, Hue, Saturation and Colorize for masks (search results from Adobe's masking help). Ours had Saturation and Vibrance.
- **Decision**: *hue shift* for Hue. For Temp and Tint the power stage of color balance rgb: with the white fulcrum at 10 EV its hue and chroma are a gain per color channel, like white balance. Brightness changes by 3 % at most at Temp 80 mired; the color shift is 15 to 25 % off in very dark and very bright areas.
- **Steps**: computed from daylight colors with darktable's own matrices. In the (r, g) plane one Temp step is (0.85e-4, 0.85e-4), 0.8 mired; one Tint step is (0, -0.8e-4), 0.0002 Duv toward magenta.
- **Rounding**: darktable rounds hue and chroma, worth up to 1 step. The panel remembers what was asked for, otherwise dragging Tint would move Temp.

## R15. Subtract and the missing mask sliders (2027-01-01)

Read in darktable's 5.8 source, not tried.

- **Subtract**: a start layout for masks (`plugins/darkroom/masks/default_group_preset`) could subtract everything outside an inner group. But a click on an empty spot of the photo makes the outer group the target for new shapes, and a plugin can neither see nor change the target. Add would then subtract.
- **Texture, Clarity, Dehaze, Sharpness per mask**: they are other modules, which would need the same mask. Reusing a mask (link, copy or raster) is only in a popup menu, which a plugin can't use.
- **Whites, Blacks**: color balance rgb has one pair of tone ranges, already used by Highlights and Shadows. Whites would do nearly the same as Highlights.
- **What would change this**: a darktable action to select a mask group and one to link another module's mask, both small additions to darktable itself.
