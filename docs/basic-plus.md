# "lightroom basic+" panel

A Lua panel for darktable 5.8 that puts Lightroom's develop controls in one place, with Lightroom's names and order. Script: [`lua/lightroom/basic_plus.lua`](../lua/lightroom/basic_plus.lua). The design was reviewed beforehand in Lavish ([`.lavish/basic-plus-design.html`](../.lavish/basic-plus-design.html)).

**Status:** v1. Tested in a separate darktable 5.8.0 instance with `tests/run-probe.sh`:
- every action path resolves (59 of 59);
- sliders push to darktable;
- modules that were off switch on;
- the panel appears in the right column.

It hasn't been used yet in the real darktable setup.

## Where it is

darkroom, **right column**: under the histogram, the module tabs and the module search box, above the module list. Click the panel header to collapse the whole panel.

```
┌ histogram ───────────────┐
│ module tabs · search     │
├ ▾ lightroom basic+ ──────┤
│ [auto] [reset panel]     │
│ ☑ one section at a time  │
│ ▾ basic                  │
│   temp (K)       5078    │
│   …                      │
│ ▸ tone curve             │
│ ▸ hsl / color            │
│ ▸ color grading          │
├──────────────────────────┤
│ darktable modules …      │
```

**Right is the default**, in the script and in this setup (`config/panel.conf`). *One section at a time* is off, so several sections can be open, but the right column's top slot doesn't scroll. With all four open, the module list disappears and the panel's bottom gets cut off, so keep one to three open there. The setup starts with only basic open.

**Left panel (option):** the left panel scrolls, so every section can stay open at once; the panel then sits below *image information*. To switch sides: Preferences (⚙ at the right end of the toolbar above the photo) → lua options → *lightroom basic+: panel side*, then restart darktable. For a permanent change, set `placement=left` in `config/panel.conf` and run `apply.py --only panel`. (darktable itself moves any plugin placed in the right column's middle slot over to the left in darkroom; see [Findings](#findings).)

## Install

```bash
python3 scripts/apply.py /mnt/c/Users/<you>/AppData/Local/darktable --only panel   # darktable closed
```

This copies the script to `<config>\lua\lightroom\basic_plus.lua` and sets the keys in [`config/panel.conf`](../config/panel.conf):
- `lua/script_manager/lightroom/basic_plus=TRUE` (start it);
- `plugins/darkroom/lightroom_basic_plus/expanded=TRUE` (panel open);
- `lua/lightroom_basic_plus/placement=right` (the script's default; written so it also undoes an earlier `left`);
- `lua/lightroom_basic_plus/solo_off=TRUE` (several sections can be open) and `open_sections=basic` (start with basic only).

After that it appears in the script manager under the folder **lightroom**, where it can be switched off.

## Using it

- **Folding:** click a section header (▸/▾). With *one section at a time* ticked (the script's default), opening a section folds the others, like Lightroom's solo mode. This setup unticks it, so sections open and close independently. The open sections are remembered.
- **Sliders** use Lightroom's −100…+100 scale, except where darktable's own unit is clearer (temp in K, exposure in EV, colour-grading hue in degrees). Double-click a slider to reset it; right-click to type a value.
- **auto:** runs AgX's *auto tune levels*, which sets Whites and Blacks from the photo. No AI and no internet. It switches the picker on, waits 2.5 s, then switches it off.
- **reset panel**, or the ↺ in the panel header: resets every slider this panel controls back to darktable's default. It doesn't touch crop, lens, denoise or anything else. Ctrl+Z undoes it.
- **History, undo, copy/paste:** each slider moves a real darktable module, so the change is in the history stack, Ctrl+Z undoes it, and Ctrl+C / Ctrl+V and styles copy it.
- **Two-way:** the panel reads darktable's values when an image opens and after every history change. So it follows when you edit the module directly, undo, or paste.

## What each control drives

| Section | Lightroom control | darktable action path | Mapping (`lr` = panel value) |
|---|---|---|---|
| basic | Temp | `iop/temperature/temperature` | K, as in darktable |
| | Tint | `iop/temperature/tint` | tint = 2^(−lr/150); + = magenta |
| | Exposure | `iop/exposure/exposure` | EV, as in darktable (the scene-referred default +0.7 EV shows as 0.70) |
| | Contrast | `iop/agx/curve/contrast` | contrast = base × 2^(lr/100) |
| | Highlights | `iop/contrastntexture/highlights` | lr / 100 |
| | Shadows | `iop/contrastntexture/shadows` | lr / 100 |
| | Whites | `iop/agx/white relative exposure` | base − 3 EV × lr/100 (+ = brighter) |
| | Blacks | `iop/agx/black relative exposure` | base − 5 EV × lr/100 (+ = lifted) |
| | Texture | `iop/contrastntexture/fine details` | 50 % × lr/100 |
| | Clarity | `iop/contrastntexture/medium details` | 50 % × lr/100 |
| | Dehaze | `iop/hazeremoval/strength` | lr / 100 |
| | Vibrance | `iop/colorbalancergb/global vibrance` | 50 % × lr/100 |
| | Saturation | `iop/colorbalancergb/global saturation` | 50 % × lr/100 |
| tone curve | Highlights | tone equalizer `simple/+0 EV`, `simple/-1 EV` | ±1 EV at ±100 |
| | Lights | `simple/-2 EV` | ±1 EV |
| | Darks | `simple/-3 EV`, `simple/-4 EV` | ±1 EV |
| | Shadows | `simple/-5 EV`, `simple/-6 EV` | ±1 EV |
| hsl / color | Hue × 8 | `iop/colorequal/hue/<colour>` | ±30° at ±100 |
| | Saturation × 8 | `iop/colorequal/saturation/<colour>` | ×(1 + lr/100) |
| | Luminance × 8 | `iop/colorequal/brightness/<colour>` | ×(1 + 0.5·lr/100) |
| color grading | Hue | `iop/colorbalancergb/<lift·power·gain·offset>/hue` | degrees |
| | Saturation | `…/chroma` | 100 = top of darktable's own slider range for that wheel (50 / 10 / 20 / 1 %) |
| | Luminance | `…/luminance` | ±100 = ±50 / 25 / 50 / 5 % |
| | Blending | `shadows fall-off` and `highlights fall-off` | fall-off = lr / 50 (50 = darktable's default 1.0) |
| | Balance | `mask middle-gray fulcrum` | fulcrum = 18.45 % × 2^(−lr/50) |

A few notes on the table:
- **Colour names:** Lightroom's aqua and purple are darktable's cyan and lavender.
- **Ranges:** shadows / midtones / highlights / global are color balance rgb's lift / power / gain / offset.
- **`base` (contrast, whites, blacks):** the slider's value when the photo was opened, if it was still at its default. If you had already changed it, the base is darktable's usual default (3.0, 6.5 EV, −10 EV). So 0 in the panel means "what darktable started with", not Lightroom's 0.
- **Modules that are off:** if the module behind a slider is off, the slider shows 0 (blending shows 50). Moving it switches the module on, just like moving the module's own slider.

**Tuning:** every scale is in the tables at the top of the script (`BASIC`, `TONE`, `HSL_PAGES`, `GRADE_RANGES`, `GRADE_FIXED`). Change `k` to make a slider stronger or weaker, then run `apply.py --only panel` again.

## Limits

- **About 150 ms lag.** darktable 5.8's Lua sliders have no change callback, so a background job reads the open section's sliders about 6 times a second and pushes changes. Folded sections aren't read, and nothing runs outside darkroom.
- **No colour wheels or coloured slider tracks.** Lua widgets can't draw them.
- **The tone curve moves exposure zones, not a curve.** The tone equalizer brightens or darkens luminance zones. It's close to Lightroom's parametric curve, but it doesn't change contrast within a zone the same way. The tone equalizer's mask is used as darktable sets it by default.
- **Temp/Tint use the white balance module**, as darktable's own quick panel does. With the modern chromatic adaptation default, that's the module darktable sets to "camera reference". Big changes there can show darktable's "white balance applied twice" warning.
- **Applies to the photo open in darkroom only.** For batches, copy and paste the history, or save a style.
- **Not in v1:** Effects (vignette, grain) and Calibration (shadows tint). They're planned for v2 in [plugins-plan.md](plugins-plan.md).

## Testing

```bash
tests/run-probe.sh 'G:\My Drive\photos\_DSC9540.ARW'
```

The script copies the photo and the panel into `%TEMP%\dtl-test` and starts a second darktable with its own config folder, its own cache, an in-memory library and OpenCL off. So a darktable you already have open isn't touched. Inside it, [`tests/probe_basic_plus.lua`](../tests/probe_basic_plus.lua):
- reads every action path;
- moves 8 panel sliders and checks the darktable values;
- writes `probe.txt`.

The runner then takes a window screenshot (`screen.png`) and closes that darktable. To test other settings, pass extra `darktablerc` lines, e.g. `PROBE_RC=$'lua/lightroom_basic_plus/placement=left\nlua/lightroom_basic_plus/solo_off=TRUE' tests/run-probe.sh …`. Run it again after a darktable update. A changed slider name shows up as `invalid` in the `paths` line.

## Findings

- **Lua sliders don't report changes.** In 5.8 only buttons, combo boxes, check buttons, entries and file choosers have callbacks (`src/lua/widget/*.c`), so the panel has to poll. Lua background jobs run in a thread pool, and `dt.control.sleep` releases the Lua lock, so polling doesn't block other scripts.
- **`dt.gui.action(path, "value", "set", x)`** sets a slider to `x` in the module's internal units: 0.5 means 50 % for sliders shown in percent. With `""` as the last argument it only reads the value. `dt.gui.action(path, "value", "reset", "")` returns 1 if the slider differs from its default. `dt.gui.action("iop/<module>", "enable", "", "")` returns whether the module is on.
- **Action paths** are the module's operation name, then the section, then the slider's untranslated label, matched without regard to case. A section exists only where the module's code declares one. That's why AgX Whites is `iop/agx/white relative exposure` and not `…/exposure range/…`. The same mistake had broken the quick panel's Whites/Blacks entries; they're fixed in `scripts/apply.py`.
- **The right column's middle slot is reserved for modules.** `dt_lib_get_container()` moves any plugin placed there over to the left in darkroom, which is why every Lua plugin ends up on the left. The right column's top slot isn't moved, which is where this panel goes.
- **GtkStack only switches to a page that's already shown**, so the fold state is applied again 300 ms after darktable shows the panel.
