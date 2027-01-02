# "lightroom basic+" panel

A Lua panel for darktable 5.8 that puts Lightroom's develop controls in one place, with Lightroom's names and order. Script: [`lua/lightroom/basic_plus.lua`](../lua/lightroom/basic_plus.lua). The design was reviewed beforehand in Lavish ([`.lavish/basic-plus-design.html`](../.lavish/basic-plus-design.html)).

"basic+" is its internal name (files, settings, shortcuts).

**Status:** v4 (2027-01-01), with Lightroom's icons at the right edge. Tests: `tests/run.sh basic_plus` (every slider and switch), `tests/run.sh tools mask brush linear range color`, and `tests/run.sh strip`.

## Where it is

Edit view, **right column**, under the histogram.

```
┌ histogram ─────────────────────────────┐
│ [Auto]                      │ Edit     │
│ ☐ B&W                       │ Versions │
│ Profile               AgX   │          │
│ ▾ Light   exposure … blacks │ Crop     │
│     ▸ Curve                 │ Remove   │
│ ▸ Color   (mixer, grading)  │ Masking  │
│ ▸ Effects                   │          │
│ ▸ Detail                    │ …        │
│ ▸ Optics                    │          │
│ ▸ Geometry                  │ Keywords │
│                             │ Info     │
│                             │ History  │
├────────────────────────────────────────┤
│ the open tool                          │
```

The icons at the right edge work like Lightroom's. Each shows its name and key when you point at it.

- **Edit** shows the sliders. **Crop** and **Remove** have their own pages in the same place. *Done*, or the icon again, brings the sliders back.
- **Info**: title, caption and copyright, which are saved a second after you stop typing, and how the photo was taken.
- **Keywords**: Enter adds what you typed, with a comma between several. A click takes one off. *All keywords…* opens darktable's own panel in the left column.
- **History** opens and closes darktable's panel, at the top of the left column. A plugin can't move it to the right.
- **"…"** has *Show all darktable panels*, *Edit in Photoshop* (or [another program](lightroom-interface.md#edit-in-another-program)), *Darktable's preferences*, *Reset all sliders*, *Vectorscope or histogram*, *Second window* and *One section at a time*.
- **Geometry** has a button for darktable's perspective tool, which straightens buildings by itself.
- **Curve > Graph** opens darktable's tone curve below the page: click on the line and drag it. It comes on top of the four Curve sliders. In a small window only its upper half fits: turn the mouse wheel over the title, or hide the photos below with **/**.
- **Curve > On the photo** and **Color Mixer > On the photo**: point at the photo and turn the mouse wheel. The tone or the color under the mouse gets lighter or darker, or changes its hue, saturation or brightness. Lightroom drags up and down instead.
- **Color Mixer > Point Color** starts a mask with a color range. Drag a small box over the color, then use the mask's sliders.

**Remove** (H) takes things out of the photo by covering them with another part of it:

- **Heal** fits that part to the colors around the spot, **Clone** copies it exactly.
- **Brush** is ready at once: paint over what should go. With **Circle**, click on it. Both go on until you right-click. `[`, `]` or the mouse wheel change the size, Shift + wheel the soft edge.
- darktable copies from right beside the spot. If that leaves a trace, press **Edit spots** and drag the second outline to a better place; Lightroom finds one by itself. There a click on a spot also lets you change its **Opacity**, and a right-click deletes it. If *Opacity* stays gray after the first click, click beside the spot and on it again.
- The photo itself stays as it is, and **Reset** deletes all spots.

**Masking** replaces the sliders with a Masks panel, like Lightroom:

```
│ [ +  Create new mask ]             │  Brush, Linear / Radial gradient, Color / Luminance range
│ [ ●  Mask 1 ]                      │  click a mask to work on it
│ [ Mask 2 ]                         │
│ [ Add to mask 1 ]                  │  another shape in the same mask
│ ☐ Show overlay                     │  yellow, on a gray photo
│ Size, Feather                      │  the shape being drawn or picked on the photo
│ Amount                             │  all changes of this mask together, 0 to 100
│ Light: Exposure, Contrast, Highlights, Shadows
│ Color: Temp, Tint, Hue, Saturation, Vibrance
│ [Invert] [Delete] [Done]           │
```

- **Color range** selects everything of one color, **Luminance range** everything of one brightness. Drag a box over it on the photo; a bigger box selects more. **Pick from photo** picks again, or stops picking. Feather smooths the selection along the edges in the photo (default 50). Lightroom's Refine slider has no match: darktable doesn't let a plugin set the width of the range. *Add* joins areas; Lightroom's Intersect isn't available.
- Pick a shape, then draw on the photo. The brush keeps painting until you right-click. Scroll also changes the size, Shift+scroll the soft edge.
- **Temp and Tint** of a mask work like white balance: Temp 100 is about 5500 K balanced for 9800 K, Tint 100 is clearly magenta. The strength is our choice; Adobe doesn't publish Lightroom's.
- The Light and Color sliders wait until the mask has a shape. Size and Feather are gray when no shape is picked: click one on the photo.
- **Not like Lightroom:** no Subtract, no subject, sky, people or object masks, no names or small pictures for masks. Per mask there is no Whites, Blacks, Curve, Colorize, Texture, Clarity, Dehaze, Sharpness or Noise reduction. At most 8 masks per photo.
- **Why no Subtract:** darktable can subtract, but a plugin can't choose which group the next shape goes into. After reopening a photo, Add would have subtracted.
- **How it works:** each mask is its own copy of darktable's *color balance rgb* module, marked by a white fulcrum of 10 EV, which changes nothing by itself. Exposure sets power luminance and contrast together, which is an exact gain (`mask` in `basic_plus.lua`). The sliders in the sections always change the whole photo, never a mask.
- **darktable's own mask panel** is made invisible by the style file ([`config/hide-darktable.css`](../config/hide-darktable.css)), because darktable's mask buttons only work while it's open. *Show all darktable panels* shows it.

**Calibration** is no longer in the panel, because it isn't among the newer Lightroom's Edit sections. Photos that use it keep their look; the *rgb primaries* module is in the *lightroom-like* preset.

**Left panel (option):** the left panel scrolls, so every section can stay open at once; the panel then sits below *Export*. To switch sides: "…" > *Darktable's preferences* → lua options → *lightroom basic+: panel side*, then restart darktable. For a permanent change, set `placement=left` in `config/panel.conf` and run `apply.py --only panel`. (darktable itself moves any plugin placed in the right column's middle slot over to the left in darkroom; see [Findings](#findings).)

## Install

It is part of a normal install (see the [README](../README.md)). Only the panels: `python scripts/apply.py --only panel`, with darktable closed.

This copies the script to `<config>\lua\lightroom\basic_plus.lua` and sets the keys in [`config/panel.conf`](../config/panel.conf):
- `lua/script_manager/lightroom/basic_plus=TRUE` (start it);
- `plugins/darkroom/lightroom_basic_plus/expanded=TRUE` (panel open);
- `lua/lightroom_basic_plus/placement=right` (the script's default; written so it also undoes an earlier `left`);
- `lua/lightroom_basic_plus/max_rows=20` (Light and Color fit together);
- `lua/lightroom_basic_plus/solo_off=TRUE` (several sections can be open) and `open_sections=light` (start with Light only). An update keeps what you have changed yourself. On a screen lower than 1000 pixels (without Windows' scaling) the first install turns *One section at a time* on instead, because otherwise the last sections would be out of reach. Lower than 800 pixels, such as 1920 × 1080 at 150 %, it also makes the histogram a little lower. Ctrl+scroll over the histogram changes its height.

After that it appears in the script manager under the folder **lightroom**, where it can be switched off.

## Using it

- **Folding:** click a section header (▸/▾), or press Ctrl+1 to Ctrl+5 and Ctrl+7. With "…" > *One section at a time* ticked, opening a section folds the others, like Lightroom's Single-Panel Mode. The open sections are remembered.
- **Sliders** use Lightroom's −100…+100 scale, except where darktable's own unit is clearer (temp in K, exposure in EV, colour-grading hue in degrees). Right-click to type a value.
- **Reset, as in Lightroom:** point at a slider's name and it lights up with an arrow; a click sets the slider back. Point at a section's name, and a click on the arrow at its right end sets back the whole section, with the sections inside it. Ctrl+Z undoes it. It also works for masks, Crop, Remove and Favorites.
- **The eye** beside that arrow shows the photo without the section's edits. Click again and they are back. While a section is off, its eye is crossed out and always visible, also when you come back to the photo later. An export leaves those edits out too. Moving one of its sliders brings the section back.
- **auto:** measures the photo and sets the Light and Color sliders: Exposure, Contrast, Highlights, Shadows, Whites, Blacks, Vibrance and Saturation. No AI and no internet. About 3 seconds.
  - A plugin can't read pixels, so it exports a 240-pixel copy to the temporary folder, reads its brightness and saturation and deletes it. It does this 2 to 5 times, because it checks the effect of each step.
  - Exposure moves the middle of the photo 70% of the way to a normal brightness, so a night photo stays dark. Highlights go down only near white; Shadows go up only near black. Vibrance and Saturation are gentle (and skipped in B&W).
  - It starts from 0 every time, so pressing it again gives the same result. It replaces your own values for these sliders. Ctrl+Z goes back, usually in 2 presses.
  - It leaves out Contrast, Whites and Blacks when no AgX or filmic is on, as for JPGs.
  - Opening another photo while it runs stops it. The first photo keeps what was set so far.
  - Test: `tests/run.sh auto FOLDER PHOTO...`, and `tests/run.sh auto_stress` for switching photos while it runs.
- **B&W** (key **V**): switches darktable's *monochrome* module. Colour edits stay stored and come back when it's off. With it on, the HSL section's luminance sliders lighten or darken single colours, like Lightroom's B&W Mix. The module's own panel has a colour filter for more control.
- **Profile**: darktable's counterpart to Lightroom's *Profile*. A tone mapper fits the scene's brightness range into what the screen can show. **Exactly one should be on**: two squeeze the range twice, which gives a flat, greyish photo with muddy highlights. Picking **AgX** or **filmic** switches that one on and the other off, along with sigmoid and base curve. A toast lists what was switched off, and Ctrl+Z undoes it. Contrast, Whites, Blacks and auto drive whichever is active. The switch shows **⚠ pick one** when a photo has none or several on, and a toast says so when such a photo opens. Filmic keeps the photo's own filmic settings (for your Sony photos, the camera style's), so Whites / Blacks may not start at 0 there.
- **Labels** are shown in sentence case (*Exposure*, *Tone curve*), matching darktable's sentence-case languages (`en@truecase`, `en@lightroom`; see [lightroom-interface.md](lightroom-interface.md)). darktable translates Lua labels that match its own strings, so without this some labels came out capitalized and others not.
- **Following darktable:** the panel re-reads darktable after every edit, so darktable's own sliders, Ctrl+Z and styles show up in the panel. A panel slider you're still dragging isn't overwritten.
- **"…" > Reset all sliders** sets every slider in the panel to **Lightroom's neutral**. That means 0 for most sliders, 50 for midpoint / feather / blending, darktable's starting value for exposure / contrast / whites / blacks, and as-shot white balance. Some darktable module defaults would leave a visible effect (vignette −50 %, grain 25 %, dehaze 0.2, sharpening 0.5), so the panel doesn't use them. The module switches, crop and grain size are left alone. Ctrl+Z undoes it.
- **Folding on the right:** the right column's top part doesn't scroll, so the panel caps how many slider rows are open at once (20: Light and Color fit together). If opening a section goes over the cap, the section opened longest ago folds and a short message says so. Change the cap in Preferences → lua options → *most slider rows open at once* (0 = no limit). On the left side there's no cap, because the left panel scrolls.
- **Module switches** (Optics): plain checkboxes that switch the *lens correction* and *chromatic aberrations* modules on or off, like Lightroom's checkboxes.
- **History, undo, copy/paste:** each slider moves a real darktable module, so the change is in the history stack, Ctrl+Z undoes it, and Ctrl+C / Ctrl+V and styles copy it. Pasting leaves each photo its own crop, straightening and perspective, as in Lightroom.
- **Two-way:** the panel reads darktable's values when an image opens and after every history change. So it follows when you edit the module directly, undo, or paste.

## What each control drives

| Section | Lightroom control | darktable action path | Mapping (`lr` = panel value) |
|---|---|---|---|
| light, color, effects | Temp | `iop/temperature/temperature` | K, as in darktable |
| | Tint | `iop/temperature/tint` | tint = 2^(−lr/150); + = magenta |
| | Exposure | `iop/exposure/exposure` | EV, relative: 0 = darktable's starting exposure for the photo (+0.7 EV for raws), like Lightroom's 0 |
| | Tone mapper | *agx* or *filmic rgb* on, the other (and *sigmoid*, *base curve*) off | switch; ⚠ when none or several are on |
| | Contrast | `iop/agx/curve/contrast`, or `iop/filmicrgb/contrast` with filmic | contrast = base × 2^(lr/100) |
| | Highlights | `iop/contrastntexture/highlights` | lr / 100 |
| | Shadows | `iop/contrastntexture/shadows` | lr / 100 |
| | Whites | `iop/agx/white relative exposure` (filmic: `iop/filmicrgb/white relative exposure`) | base − 3 EV × lr/100 (+ = brighter) |
| | Blacks | `iop/agx/black relative exposure` (filmic: `iop/filmicrgb/black relative exposure`) | base − 5 EV × lr/100 (+ = lifted) |
| | Texture | `iop/contrastntexture/fine details` | 50 % × lr/100 |
| | Clarity | `iop/contrastntexture/medium details` | 50 % × lr/100 |
| | Dehaze | `iop/hazeremoval/strength` | lr / 100 |
| | Vibrance | `iop/colorbalancergb/global vibrance` | 50 % × lr/100 |
| | Saturation | `iop/colorbalancergb/global saturation` | 50 % × lr/100 |
| curve (in light) | Highlights | tone equalizer `simple/+0 EV`, `simple/-1 EV` | ±1 EV at ±100 |
| | Lights | `simple/-2 EV` | ±1 EV |
| | Darks | `simple/-3 EV`, `simple/-4 EV` | ±1 EV |
| | Shadows | `simple/-5 EV`, `simple/-6 EV` | ±1 EV |
| color mixer (in color) | Hue × 8 | `iop/colorequal/hue/<colour>` | ±30° at ±100 |
| | Saturation × 8 | `iop/colorequal/saturation/<colour>` | ×(1 + lr/100) |
| | Luminance × 8 | `iop/colorequal/brightness/<colour>` | ×(1 + 0.5·lr/100) |
| color grading (in color) | Hue | `iop/colorbalancergb/<lift·power·gain·offset>/hue` | degrees |
| | Saturation | `…/chroma` | 100 = top of darktable's own slider range for that wheel (50 / 10 / 20 / 1 %) |
| | Luminance | `…/luminance` | ±100 = ±50 / 25 / 50 / 5 % |
| | Blending | `shadows fall-off` and `highlights fall-off` | fall-off = lr / 50 (50 = darktable's default 1.0) |
| | Balance | `mask middle-gray fulcrum` | fulcrum = 18.45 % × 2^(−lr/50) |
| detail | Sharpening (amount) | `iop/sharpen/amount` | lr / 100 (Lightroom's default 40 → 0.40) |
| | Radius | `iop/sharpen/radius` | px, as in darktable |
| | Masking | `iop/sharpen/threshold` | lr / 10 |
| | Noise reduction (luminance) | `iop/denoiseprofile/strength` | lr / 50 (50 = darktable's default 1.0) |
| optics | Enable profile corrections | *lens correction* module on/off | checkbox |
| | Remove chromatic aberration | *chromatic aberrations* (`cacorrectrgb`) on/off | checkbox |
| | Defringe | `iop/cacorrectrgb/strength`, in the same module as *Remove chromatic aberration* | lr / 50 (25 = darktable's default 0.5) |
| geometry | Rotate | `iop/ashift/rotation` | degrees, same sign as darktable shows (stored with factor −1) |
| | Vertical / Horizontal | `iop/ashift/lens shift (vertical)` / `(horizontal)` | ±100 → ±1.0, darktable's own slider range |
| effects | Glow | `iop/bloom/strength`, and a threshold of 75 % so that only bright parts glow | lr / 2 |
| | Glow size | `iop/bloom/size` | darktable's own number |
| | Vignette amount | `iop/vignette/brightness` | lr / 100 (− = darker); also sets the vignette's saturation to 0 |
| | Midpoint | `iop/vignette/fall-off start` | 1.6 × lr % (50 → darktable's default 80 %) |
| | Roundness | `iop/vignette/shape` | shape = 2^(−lr/100) (− = squarer); approximate |
| | Feather | `iop/vignette/fall-off radius` | lr % (50 = darktable's default) |
| | Grain amount | `iop/grain/strength` | lr % |
| | Grain size | `iop/grain/coarseness` | 100 × 2^(6·lr/100) ISO (0 → 100, 100 → 6400) |

A few notes on the table:
- **Colour names:** Lightroom's aqua and purple are darktable's cyan and lavender.
- **Ranges:** shadows / midtones / highlights / global are color balance rgb's lift / power / gain / offset.
- **`base` (contrast, whites, blacks):** the slider's value when the photo was opened, if it was still at its default. If you had already changed it, the base is darktable's usual default (3.0, 6.5 EV, −10 EV; for Exposure 0.7 EV with a raw and 0 with a JPG). So 0 in the panel means "what darktable started with", not Lightroom's 0.
- **Modules that are off:** if the module behind a slider is off, the slider shows 0 (blending shows 50). Moving it switches the module on, just like moving the module's own slider.

**Tuning:** every scale is in the tables at the top of the script (`BASIC`, `TONE`, `HSL_PAGES`, `GRADE_RANGES`, `GRADE_FIXED`, `DETAIL`, `LENS`, `EFFECTS`, `CALIB`). Change `k` to make a slider stronger or weaker, then run `apply.py --only panel` again.

## Limits

- **About 150 ms lag.** darktable 5.8's Lua sliders have no change callback, so a background job reads the open section's sliders about 6 times a second and pushes changes. Folded sections aren't read, and nothing runs outside darkroom.
- **No colour wheels or coloured slider tracks.** Lua widgets can't draw them.
- **The tone curve moves exposure zones, not a curve.** The tone equalizer brightens or darkens luminance zones. It's close to Lightroom's parametric curve, but it doesn't change contrast within a zone the same way. The tone equalizer's mask is used as darktable sets it by default.
- **Temp/Tint use the white balance module**, as darktable's own quick panel does. With the modern chromatic adaptation default, that's the module darktable sets to "camera reference". Big changes there can show darktable's "white balance applied twice" warning.
- **Applies to the photo open in darkroom only.** For batches, copy and paste the history, or save a style.
- **Not included:**
  - Lightroom's *Shadows* tint in Calibration. The closest control is color balance rgb's shadows lift, which the color grading section already uses.
  - Grain *Roughness*, Detail's colour noise slider and sharpening *Detail*. darktable has no matching slider.
  - Transform's Aspect / Scale / Offset, and Upright. Use darktable's *rotate and perspective* module.
- **Grain size and module state:** moving grain size switches grain on at darktable's default amount (25 %). Set grain amount first.
- **Vertical / Horizontal direction:** may be reversed compared with Lightroom. They follow darktable's lens shift sign.

## Testing

```bash
tests/run.sh basic_plus 'G:\My Drive\photos' _DSC9540.ARW
```

The script copies the photo and the panel into `%TEMP%\dtl-test-basic` and starts a second darktable with its own config folder, its own cache, an in-memory library and OpenCL off. So a darktable you already have open isn't touched. Inside it, [`tests/probe_basic_plus.lua`](../tests/probe_basic_plus.lua):
- reads every action path;
- moves 8 panel sliders and checks the darktable values;
- writes `probe.txt`.

The runner then takes a window screenshot (`screen.png`) and closes that darktable. To test other settings, pass extra `darktablerc` lines, e.g. `RC=$'lua/lightroom_basic_plus/placement=left\nlua/lightroom_basic_plus/solo_off=TRUE' tests/run.sh basic_plus …`. Keys that darktable 5.8 keeps in `darktablerc-common` (such as the interface language) go in `RC_COMMON` instead. Run it again after a darktable update. A changed slider name shows up as `invalid` in the `paths` line.

## Findings

- **Lua sliders don't report changes.** In 5.8 only buttons, combo boxes, check buttons, entries and file choosers have callbacks (`src/lua/widget/*.c`), so the panel has to poll. Lua background jobs run in a thread pool, and `dt.control.sleep` releases the Lua lock, so polling doesn't block other scripts.
- **`dt.gui.action(path, "value", "set", x)`** sets a slider to `x` in the module's internal units: 0.5 means 50 % for sliders shown in percent. With `""` as the last argument it only reads the value. `dt.gui.action(path, "value", "reset", "")` returns 1 if the slider differs from its default. `dt.gui.action("iop/<module>", "enable", "", "")` returns whether the module is on.
- **Action paths** are the module's operation name, then the section, then the slider's untranslated label, matched without regard to case. A section exists only where the module's code declares one. That's why AgX Whites is `iop/agx/white relative exposure` and not `…/exposure range/…`. The same mistake had broken the quick panel's Whites/Blacks entries; they're fixed in `scripts/apply.py`.
- **The right column's middle slot is reserved for modules.** `dt_lib_get_container()` moves any plugin placed there over to the left in darkroom, which is why every Lua plugin ends up on the left. The right column's top slot isn't moved, which is where this panel goes.
- **`darkroom-image-history-changed` only fires when you leave a photo** (switching photos or leaving the darkroom; `src/views/darkroom.c`), not after each edit. `pixelpipe-processing-complete` fires each time the preview pipe finishes, which happens after every edit, so the panel syncs on that. Before this fix (v1–v2), the panel didn't show edits made outside it until you changed photos.
- **Combo box callbacks run asynchronously**, so a "we're syncing" flag can't filter the panel's own updates. The tone mapper switch compares the new selection with the entry it last showed instead.
- **GtkStack only switches to a page that's already shown**, so the fold state is applied again 300 ms after darktable shows the panel.
