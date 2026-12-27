# Lightroom-style interface

darktable's layout already matches Lightroom's Develop module:

- histogram at the top right;
- editing modules on the right;
- navigator, snapshots and history on the left;
- filmstrip at the bottom.

What differs is how the modules are organised, the keyboard shortcuts, and a few behaviours. This setup changes those. Apply it with `scripts/apply.py --only lightroom,plugins`.

> The panel only appears in the **darkroom** (editing) view. Import a folder, then double-click a photo. The lighttable (library grid) barely changes.

## Module panel: preset `lightroom-like`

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

- **Module names:** the internal names are the plugin DLL names in `I:\darktable\lib\darktable\plugins\lib<name>.dll`.
- **Widget IDs:** quick-panel entries are `module/widget`, or `module/section/widget` for modules that group their sliders into sections, as AgX does (`agx/curve/contrast`). A section exists only where the module's code declares one: AgX Whites/Blacks are `agx/white relative exposure` / `agx/black relative exposure`, and only the auto-tune picker is `agx/exposure range/auto tune levels`. darktable's own presets list some IDs (`strings lib/darktable/plugins/lighttable/libmodulegroups.dll`); for others, check the module's source or run `tests/run-probe.sh`.

### Tone mapper: AgX instead of sigmoid

Lightroom's Basic panel has **Whites** and **Blacks**. darktable's default tone mapper, sigmoid, has no equivalent, but **AgX** does: *white relative exposure* and *black relative exposure*. So `config/lightroom.conf` sets `plugins/darkroom/workflow=scene-referred (AgX)`. That's the same as Preferences → processing → *auto-apply pixel workflow defaults*.

- **New edits only:** only photos opened for the first time get AgX. Photos already edited keep sigmoid. To switch one, discard its history in the lighttable (*selected images → discard history*) and open it again; this loses its edits.
- **No sigmoid or filmic in the quick panel:** touching their sliders would turn on a second tone mapper on top of AgX. They're kept in the *tone curve* tab for older edits.
- **Auto tune levels:** AgX's *auto tune levels* sets Whites and Blacks from the photo. It's the nearest thing to Lightroom's Auto, but covers only those two.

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

- **Switching scopes:** hover over the histogram to get buttons for the scope type, linear/log, and the R/G/B channels. Ctrl+scroll over it changes its height.
- **Drag to adjust:** dragging in the histogram adjusts the **exposure** module. The left part changes the black level and the right part changes exposure. Lightroom's five zones (blacks, shadows, exposure, highlights, whites) don't exist; use the sliders instead.
- **Clipping indicators:** there are no clipping triangles. Press **J** for the clipping overlay on the image, or Shift+O for raw clipping.
- **Exposure info:** shutter, aperture, focal length and ISO appear in the info line under the image (`plugins/darkroom/image_infos_position=bottom`), not under the histogram.

## Keyboard shortcuts (`config/shortcuts-lightroom.txt`)

| Key | Action | Note |
|---|---|---|
| G | library grid (lighttable) | darktable used G for guide lines (now O) |
| D | develop (darkroom) | darktable default |
| E / F | loupe / full preview | |
| X | reject | darktable used R; X used to be culling (now N) |
| 0–5 | star rating | darktable default |
| 6 7 8 9 | red, yellow, green, blue label | F1–F5 still work |
| N | culling, Lightroom's Survey / Compare | |
| R | crop | |
| Enter | apply the crop | Being tested. darktable commits a crop when the module loses focus, so Enter is bound to `iop/crop;focus;off`. Pressing R again or clicking another module also applies it |
| Q | retouch (spot removal) | |
| J | clipping warning | darktable used O |
| O | crop guide overlay | |
| Z | toggle 1:1 zoom | |
| Ctrl+Z / Ctrl+Shift+Z | undo / redo | Ctrl+Y also redoes |
| Ctrl+C / Ctrl+V | copy / paste all edits | darktable default |
| Ctrl+Shift+C | copy settings: dialog to pick which modules | darktable default; same as Lightroom's Copy Settings |
| Ctrl+Shift+V | paste settings straight away | like Lightroom's Paste Settings. darktable had the "paste parts" dialog here |
| Ctrl+Alt+V | paste with a dialog to pick which modules | moved from Ctrl+Shift+V. Lightroom uses this key for *paste from previous*, which darktable doesn't have |
| Ctrl+' | virtual copy (duplicate) | Ctrl+D also works |
| Ctrl+Shift+E | export | Ctrl+E also works |
| Ctrl+Shift+I | import | darktable default |
| \ | before / after | compares with the last snapshot (see auto_snapshot) |
| Tab | hide panels | darktable default |

**More Lightroom keys (documented, not applied).** Checked against your `shortcutsrc`; each line is ready to add to `config/shortcuts-lightroom.txt`:

| Lightroom key | Lightroom action | darktable binding | Note |
|---|---|---|---|
| Ctrl+U | Auto Tone | a Lua shortcut for basic+ *auto* (`lua/...`) | needs the panel to register a shortcut event |
| Ctrl+Shift+R | Reset | `r;shift;ctrl=views/thumbtable/discard history` | asks first (`ask_before_discard=true`). Ctrl+Shift+R is darktable's right-panel toggle, which would move to F8 |
| F7 / F8 | hide left / right panel | `F7=global/panels/left`, `F8=global/panels/right` | both keys are free |
| Ctrl+[ / Ctrl+] | rotate left / right | `bracketleft;ctrl=lib/image/rotate selected images 90 degrees CCW`, `bracketright;ctrl=…CW` | both keys are free |
| Y | before / after | `y=lib/snapshots/toggle last snapshot` | same as `\`; Y is free |
| W | white balance picker | — | W is darktable's full preview; not mapped |
| P / U | pick / unflag | — | darktable has no pick flags (it uses stars and reject) |

**No mouse copy / paste:** a Ctrl- or Shift-right-click on a thumbnail can't be a shortcut. darktable only treats a mouse click as a shortcut while a normal (non-modifier) key is held down, e.g. hold C and right-click (`dt_shortcut_dispatcher` in `src/gui/accelerators.c`). Every other click goes to the thumbnail. darktable has no right-click menu on thumbnails, and Lua can't see clicks there, so the keyboard shortcuts above are the way.

**Removing defaults:** darktable re-adds any default binding that's simply missing from `shortcutsrc`. A removed default has to be written as `key=disabled;action`, which `apply.py` does for each `-` line.

**No pick flag:** darktable has no Lightroom-style pick (P). Use ratings or colour labels instead.

## Plugins (`config/plugins.conf`)

darktable plugins are Lua scripts. About 80 come with the install in `I:\darktable\share\darktable\lua-scripts`. Turn them on or off in the **script manager** panel of the lighttable; the on/off state is stored as `lua/script_manager/<folder>/<script>=TRUE` in `darktablerc`.

| Plugin | Why |
|---|---|
| auto_snapshot | Takes a snapshot whenever a photo opens in darkroom, so `\` works as before/after. |
| apply_camera_style | Starts from a look that matches the camera's JPEG, like Lightroom's default colours. darktable's default is flatter. **Caution:** the bundled camera styles switch filmic on but predate AgX, so with the AgX workflow every photo ends up with two tone mappers (found 2026-12-27: 249 of 252 photos). Use basic+'s tone mapper switch to keep one |
| OpenInExplorer | "Show in Explorer". |
| ext_editor | "Edit in…" for Photoshop, GIMP and others. Set the editor paths in its panel. |
| lightroom basic+ (this repo, `config/panel.conf`) | Lightroom's Basic, Tone Curve, HSL and Color Grading in one foldable panel in darkroom's right column. See [basic-plus.md](basic-plus.md). |

Also worth a look:

- **autostyle:** applies a style automatically on import, like Lightroom's import presets.
- **image_path_in_ui:** shows the file path.
- **harmonic_armature_guide:** extra crop guides.

## Theme / 4K

The theme and font size are in **Preferences → general** and stored in `darktablerc-common` (`ui_last/theme`, `font_size`, `use_system_font`). The theme is `darktable-elegant-grey`, which is close to Lightroom's grey.
