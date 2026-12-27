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
| Contrast | sigmoid: contrast |
| Highlights / Shadows | contrast & texture: highlights, shadows |
| Texture | contrast & texture: fine details |
| Clarity | contrast & texture: medium details |
| Dehaze | haze removal: strength |
| Vibrance / Saturation | color balance rgb: global vibrance, global saturation |
| Straighten | rotate and perspective: rotation |
| Lens corrections, noise | lens correction, denoise (profiled) |

**Tabs:**

| Tab | Modules |
|---|---|
| basic | white balance, color calibration, exposure, sigmoid / AgX / filmic, highlight reconstruction, tone equalizer, contrast & texture, haze removal, color balance rgb |
| tone curve | rgb curve, tone curve, rgb levels, levels, tone equalizer |
| color mixer (HSL) | color equalizer, color zones, color calibration, monochrome, color harmonizer, primaries, saturation curve |
| color grading | color balance rgb, split-toning, colorize, LUT 3D |
| detail | sharpen, diffuse or sharpen, denoise, raw denoise, astrophoto denoise, hot pixels, contrast & texture |
| lens and crop | lens correction, chromatic aberrations, rotate and perspective, crop, orientation, retouch, liquify, enlarge canvas |
| effects | vignetting, grain, bloom, soften, graduated density, blurs, low light, framing, watermark |
| calibration | color calibration, input/output color profile, demosaic, raw black/white point, highlight reconstruction, negadoctor |

To change the layout, edit `QAP` and `GROUPS` in `scripts/apply.py` and run it again. The internal module names are the plugin DLL names in `I:\darktable\lib\darktable\plugins\lib<name>.dll`.

## Panel behaviour (`config/lightroom.conf`)

| Setting | Effect |
|---|---|
| `darkroom/ui/sidebar_scroll_default=true` | The mouse wheel scrolls the panel and doesn't change the slider under the pointer. |
| `darkroom/ui/single_module=false` | Several modules can be open at once, like Lightroom panels. |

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
| Q | retouch (spot removal) | |
| J | clipping warning | darktable used O |
| O | crop guide overlay | |
| Z | toggle 1:1 zoom | |
| Ctrl+Z / Ctrl+Shift+Z | undo / redo | Ctrl+Y also redoes |
| Ctrl+C / Ctrl+V | copy / paste all edits | darktable default |
| Ctrl+Shift+C / Ctrl+Shift+V | selective copy / paste | darktable default |
| Ctrl+' | virtual copy (duplicate) | Ctrl+D also works |
| Ctrl+Shift+E | export | Ctrl+E also works |
| Ctrl+Shift+I | import | darktable default |
| \ | before / after | compares with the last snapshot (see auto_snapshot) |
| Tab | hide panels | darktable default |

**Removing defaults:** darktable re-adds any default binding that's simply missing from `shortcutsrc`. A removed default has to be written as `key=disabled;action`, which `apply.py` does for each `-` line.

**No pick flag:** darktable has no Lightroom-style pick (P). Use ratings or colour labels instead.

## Plugins (`config/plugins.conf`)

darktable plugins are Lua scripts. About 80 come with the install in `I:\darktable\share\darktable\lua-scripts`. Turn them on or off in the **script manager** panel of the lighttable; the on/off state is stored as `lua/script_manager/<folder>/<script>=TRUE` in `darktablerc`.

| Plugin | Why |
|---|---|
| auto_snapshot | Takes a snapshot whenever a photo opens in darkroom, so `\` works as before/after. |
| apply_camera_style | Starts from a look that matches the camera's JPEG, like Lightroom's default colours. darktable's default is flatter. |
| OpenInExplorer | "Show in Explorer". |
| ext_editor | "Edit in…" for Photoshop, GIMP and others. Set the editor paths in its panel. |

Also worth a look:

- **autostyle:** applies a style automatically on import, like Lightroom's import presets.
- **image_path_in_ui:** shows the file path.
- **harmonic_armature_guide:** extra crop guides.

## Theme / 4K

The theme and font size are in **Preferences → general** and stored in `darktablerc-common` (`ui_last/theme`, `font_size`, `use_system_font`). The theme is `darktable-elegant-grey`, which is close to Lightroom's grey.
