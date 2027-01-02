# Plugins to fill the Lightroom gaps: options and plan

> **Older plan, from 2026-12-27.** What comes next is now in [lightroom-roadmap.md](lightroom-roadmap.md). This page stays for its notes on how darktable can be extended.

This covers what can be built to close the gaps in [lightroom-gaps.md](lightroom-gaps.md): how darktable 5.8 can be extended, what each gap would need, and the order to build in.

**Status:**
- **verified:** checked against the installed darktable 5.8.0 files.
- **to verify:** an assumption to test before relying on it.

## How darktable can be extended

### 1. Lua scripts (inside darktable)

The same kind of plugin as auto_snapshot and the other bundled scripts. They're managed in the lighttable's **script manager** panel. The Lua API is version 9.8.0 (verified, from `darktable-cltest` output).

**They can:**
- add panels with buttons, sliders, combo boxes and text boxes (`dt.register_lib`, `dt.new_widget`);
- **drive any existing control**, sliders and buttons included, through `dt.gui.action(path, instance, element, effect, value)`. Verified: `lua-scripts/examples/gui_action.lua` demonstrates it, with paths like those in `shortcutsrc` (`iop/exposure/exposure`, `lib/filter/view`);
- register shortcuts and react to events (view changed, image imported, mouse over an image, …);
- apply and create styles; read and write ratings, labels, tags and metadata;
- export, run external programs (`dt.control.execute`), and import the results;
- run AI models on a photo (`dt.ai`, new in 5.8).

**They can't:**
- add new image modules;
- create masks by themselves. They can only press darktable's own mask buttons, as our Masking panel does;
- add a right-click menu to thumbnails;
- draw on the darkroom image.

**Distribution:** the script manager can install extra script repositories with git ("install/update" action; verified in `tools/script_manager.lua`). Git for Windows is already configured: `lua/executable_paths/git=C:\Program Files\Git\cmd\git.exe`. This repo could become one of those repositories by adding a `lua/` folder. To verify: the folder layout the script manager expects.

### 2. External tools called from Lua

A Lua script exports the photo, runs a program on it, and imports the result back as a new file grouped with the original. The `hugin` script already works this way, and so does this project's own Panorama (`lib/panorama.lua`).

The cost: the result is a fixed TIFF or JPEG, not raw edits you can keep changing.

### 3. darktable's MCP server (`darktable-mcp.exe`, new in 5.8)

This is a tool server that an AI assistant, such as Claude Code, can connect to. Tools (verified, from `share/darktable/mcp_tools.json`):

| Area | Tools |
|---|---|
| Inspect | `list_images`, `list_film_rolls`, `get_metadata` (ISO, shutter, aperture, lens), `get_history`, `get_conf` |
| Measure | `image_stats`: min / max / mean / percentiles **and clip counts** per channel of the developed photo |
| Preview | `render`: develops a photo with a given module stack and returns a PNG preview |
| Edit | `module_schema`, `encode_params` / `decode_params`, `render` with a stack (writes to the photo's history), `apply_style`, `save_style`, `reset_history` |
| Library | `import_images`, `set_rating`, `set_color_label`, `export_images` |

**Limitation (verified):** it needs the library lock, so it **can't run while the darktable window is open**. It fails with `can't acquire database lock`. To verify:
- whether it accepts `--library` or `--read-only`, for preview-only use alongside the window;
- the exact arguments Claude Code needs to start it from WSL.

### 4. New C modules (built into darktable)

This is the only way to add real new image processing, such as a parametric curve module or red-eye removal. It means building darktable from source with MSYS2 and repeating that for every darktable update, because modules must match the exact darktable build. **Not planned.**

## Gap → approach

| Gap | Approach | Feasible | Effort | Value |
|---|---|---|---|---|
| Parametric tone curve (Highlights / Lights / Darks / Shadows) | Lua panel: 4 sliders that drive the tone equalizer's zone sliders | yes | medium | high |
| One-click Auto (Basic panel) | Lua button that runs existing auto tools (AgX auto tune levels, …). Or MCP: measure with `image_stats`, set exposure / whites / blacks, check with `render` | yes | Lua: low; MCP: medium | high |
| Auto-tone or match exposure across many photos | MCP batch: measure each photo, adjust towards a target | yes | medium | high |
| Panorama merge ✓ | `lib/panorama.lua`, which runs Hugin's programs by itself; the existing `hugin` script opens Hugin's window instead | yes | **low** | medium |
| Auto straighten from the camera's level sensor | the existing `auto_straighten` script plus exiftool. Only works if the camera records roll/pitch | maybe | **low** | low–medium |
| Sky / Subject / Background / People masks | external AI segmentation → mask image → darktable **raster file** module, which loads `.png` / `.pfm` masks (verified). Other modules then use it as a raster mask | yes | high | high |
| Content-aware / generative remove | export → AI inpainting tool (for example LaMa) → re-import grouped | yes | high | medium |
| AI denoise / upscale on the AMD GPU | darktable's AI runtime list (`ort_gpu.json`) has no AMD package for Windows. To research: whether a DirectML runtime can be added without code changes | unknown | research | medium |
| Red eye / pet eye | external tool round trip, or manual retouch *fill* | yes | medium | **low** |
| Lens Blur (AI depth) | external depth model → depth mask via raster file → blur module | yes | high | **low** |
| Depth range mask | same depth-map route as Lens Blur | yes | high | **low** |
| Adaptive presets (sky / subject aware) | would build on the segmentation masks; styles can't carry raster masks per photo | partly | high | **low** |
| Defringe sliders | Lua panel driving the chromatic aberrations module, or a color equalizer preset | yes | low | **low** |
| Right-click menu on thumbnails | needs darktable changes; Lua has no hook | **no** | — | — |
| Adobe camera profiles (`.dcp`) | darktable can't read them | **no** | — | — |
| One-click AI masks inside the mask manager | needs darktable changes; Lua can't create masks | **no** (use the raster-mask route) | — | — |

## Plan

### Phase 0: quick wins (low effort)

1. Confirm the open items in the [development log](development-log.md) (crop on Enter, Whites/Blacks sliders, GPU, histogram).
2. **Panorama:** done on 2027-01-02, with Hugin and an own plugin (**Ctrl+M**).
3. **Auto straighten:** check whether the Sony files record roll/pitch (`exiftool -a -G1 -s _DSC9540.ARW | grep -i -E 'roll|pitch|level'`). Enable the script only if they do.

### Phase 1: "Lightroom Basic+" Lua panel

**Status: v1 built** as `lua/lightroom/basic_plus.lua`. It has basic, tone curve, HSL and color grading sections, plus auto and reset. It's in the right column, and the sections fold, with one open at a time. Tested in a throwaway darktable instance. See [basic-plus.md](basic-plus.md). The design review is in `.lavish/basic-plus-design.html`. **v2 done:** detail, lens corrections, effects and calibration sections. **Next:** more auto tools. The original plan follows.

A darkroom panel (`lua/lightroom_basic_plus.lua` in this repo):

| Control | Drives (action paths to verify) |
|---|---|
| Highlights / Lights / Darks / Shadows sliders | tone equalizer *simple* tab, zones −8 EV … 0 EV (`iop/toneequal/…`). Each slider moves a group of zones so the curve stays smooth |
| Auto button | built: measures a small export and sets six Light sliders, see [basic-plus.md](basic-plus.md) |
| Reset | reset only the zones this panel controls |
| Optional Lightroom-named sections | Vignette (Amount / Midpoint / Feather / Roundness → vignetting), HSL grid (→ color equalizer), Grading (→ color balance rgb), Shadows Tint. Mapping is in [lightroom-controls.md](lightroom-controls.md) |

Steps:
1. Find the exact action paths. Use the `gui_action` example script (examples folder), or Preferences → shortcuts, which shows each control's path.
2. Prototype with one slider, and confirm that moving it switches the tone equalizer on.
3. Build the full panel and package it so the script manager can install it from this repo.
4. Document it in `docs/lightroom-interface.md`.

**Risks:**
- The tone equalizer's zones are relative to its mask, so it isn't an exact copy of Lightroom's curve.
- `dt.gui.action` acts on the photo currently open, so this is for single-photo editing only.

### Phase 2: MCP auto-edit with Claude Code

1. Check what `darktable-mcp.exe` accepts as arguments (library path, read-only).
2. Register it in Claude Code as a stdio MCP server. It runs the Windows exe through WSL interop; the exact command is to be verified.
3. Write a short procedure for "auto-tone":
   - `image_stats` → compute exposure and AgX white/black relative exposure;
   - `encode_params` → `render` to check;
   - commit to history.
4. Add batch workflows: auto-tone a film roll; match exposure and white balance across a series.
5. Remember darktable must be **closed** while it runs, unless step 1 shows a workaround.

### Phase 3: advanced (only if phases 1–2 are worth it)

1. **AI masks:** a segmentation model for sky / subject / people turns an exported preview into a PNG mask, which goes into the raster file module.
   - Pick a model that runs on Windows with the RX 9060 XT (DirectML) or on the CPU.
   - The mask must line up with the cropped and distorted image; to verify.
2. **AI remove:** an inpainting round trip (LaMa or similar), with the result grouped with the original.
3. **darktable AI on the AMD GPU:** research a DirectML runtime for the 5.8 AI denoise / upscale.

### Not planned

- **Low value:** red eye, Lens Blur, depth range masks, adaptive presets, defringe sliders. They're listed above with their routes in case they become worth doing.
- **Not possible without changing darktable:** right-click thumbnail menu, Adobe `.dcp` profiles, one-click AI masks inside the mask manager.
