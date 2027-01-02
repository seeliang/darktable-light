# darktable vs Lightroom: what's missing for photo editing

This compares Lightroom Classic's Develop module with darktable 5.8, panel by panel, for the edits people use most. What this setup has compared with the newer Lightroom app, and what comes next: [lightroom-roadmap.md](lightroom-roadmap.md).

**Status:**
- **yes:** a direct equivalent exists.
- **partial:** you can get the result, but differently or with more steps.
- **missing:** no equivalent.

Module names are as they appear in darktable. See [lightroom-interface.md](lightroom-interface.md) for where they sit in the `lightroom-like` panel.

## The short list: biggest gaps

1. **Whites and Blacks sliders.** Not available with the default sigmoid workflow. **Solved in this setup by switching to AgX**; see [below](#whites-and-blacks).
2. **Auto has no AI.** The Edit panel's Auto sets Exposure, Contrast, Highlights, Shadows, Whites and Blacks from the photo's brightness. Lightroom's also sets Vibrance and Saturation, and learned from edited photos.
3. **Parametric tone curve.** darktable has none. **Solved in this setup:** the Edit panel's Curve section has Highlights, Lights, Darks and Shadows, but no graph.
4. **No one-click AI masks.** There's no Select Sky, Subject, Background or People. darktable 5.8 has an AI object mask, but you click on the object.
5. **No content-aware or generative remove, and no red-eye tool.**
6. **No panorama merge** and no Lens Blur.
7. **No Adobe profiles.** There's no profile browser and darktable can't read Adobe `.dcp` profiles.

## Basic

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Profile (Adobe Color, Camera Matching, creative) | basic+ **tone mapper** switch (AgX / filmic) at the top of Basic; LUT 3D and styles for creative looks. The `apply_camera_style` plugin is off: its camera styles added filmic on top of AgX | partial | Camera-matching looks exist only for supported cameras, and they use filmic |
| White balance: As Shot / Auto / presets / eyedropper | white balance; color calibration (auto-detect from surfaces or edges, picker) | yes | In the scene-referred workflow, colour calibration does the real white balance |
| Temp / Tint | white balance: temperature, tint | yes | |
| Exposure | exposure | yes | |
| Contrast | AgX: contrast (sigmoid: contrast; color balance rgb: contrast) | yes | |
| Highlights / Shadows | contrast & texture: highlights, shadows; tone equalizer; shadows and highlights | yes | |
| **Whites** | AgX: *white relative exposure* | yes, with AgX | Missing with sigmoid. See [below](#whites-and-blacks) |
| **Blacks** | AgX: *black relative exposure* | yes, with AgX | With sigmoid: exposure *black level correction* (opposite direction) |
| Texture | contrast & texture: fine details | yes | |
| Clarity | contrast & texture: medium details (or local contrast) | yes | |
| Dehaze | haze removal: strength | yes | |
| Vibrance / Saturation | color balance rgb: global vibrance, global saturation | yes | Also *chroma* and *brilliance* |
| **Auto** | Edit panel *Auto*: Exposure, Contrast, Highlights, Shadows, Whites, Blacks | partial | Measures brightness only; no Vibrance or Saturation. See [basic-plus.md](basic-plus.md) |
| Black & White (V) | basic+ *black & white* switch, key V (monochrome module) | yes | |

## Tone Curve

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| **Parametric curve** (Highlights / Lights / Darks / Shadows) | Edit panel *Curve*: four sliders | partial | They move the tone equalizer's exposure zones |
| Point curve, R/G/B channels | Curve > *Graph*: darktable's tone curve; rgb curve | yes | |
| Targeted adjustment (drag on the photo) | Curve > *On the photo*: turn the mouse wheel over the photo | yes | Brightens or darkens the tones under the pointer |

## Color Mixer / HSL

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Hue / Saturation / Luminance per colour | color equalizer (hue, saturation, brightness by hue) | yes | Also color zones |
| Targeted adjustment | color equalizer / color zones picker | partial | |
| Point Color | color equalizer plus a parametric or drawn mask | partial | More steps |

## Color Grading

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Shadows / Midtones / Highlights / Global, Blending, Balance | color balance rgb: *4 ways* tab (lift / power / gain / offset); *masks* tab sets the ranges | yes | Hue and chroma sliders, not colour wheels |

## Detail

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Sharpening: Amount / Radius / Detail | sharpen (amount, radius, threshold); diffuse or sharpen presets | yes | |
| Sharpening: Masking (Alt-drag edge mask) | blending: parametric mask with *details threshold* | partial | Not a single slider |
| Noise Reduction: luminance / colour | denoise (profiled), using camera-specific noise profiles | yes | |
| Denoise (AI), Raw Details, Super Resolution | **AI restore** (new in 5.8, lighttable utility module): denoise, raw denoise, upscale | yes | Writes a new file, like Lightroom's Enhance. Models download on first use. In a test, darktable's AI also started on an AMD card (DirectML, comes with darktable); its speed isn't measured yet |

## Optics

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Lens profile corrections | lens correction (lensfun, or the maker's embedded data) | yes | |
| Remove chromatic aberration | chromatic aberrations; raw chromatic aberrations | yes | |
| Defringe (purple / green sliders) | Optics > *Defringe*: one slider | partial | Purple and green can't be set apart. For one of them, use the color equalizer on its hue |
| Lens vignetting | lens correction (vignetting part) | yes | |

## Transform, Crop

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Upright: Auto / Level / Vertical / Full | rotate and perspective: structure detection plus the automatic fit buttons | yes | |
| Guided Upright | rotate and perspective: draw lines or a rectangle | yes | |
| Straighten / Auto straighten | crop or rotate and perspective: right-drag along a line; Lua `auto_straighten` (official) | yes | |
| Crop with aspect presets | crop | yes | `R` or `C` |
| Crop: Enter / Done to apply, Esc to cancel | none: the crop applies when the crop module **loses focus** | partial | Press `R` again (collapses the module), press `Enter` (this setup's binding, being tested), or click another module. While crop has focus the whole uncropped photo is shown, which makes a finished crop look as if it hasn't been applied |

## Effects, Calibration

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Post-crop vignetting | vignetting | yes | |
| Grain | grain | yes | |
| Calibration (shadow tint, R/G/B primaries) | color calibration; sigmoid / AgX primaries | yes | More control than Lightroom |

## Masking (local adjustments)

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Brush, Linear Gradient, Radial Gradient | drawn masks: brush, gradient, circle / ellipse / path, on any module | yes | |
| Luminance range, Color range | parametric masks (lightness, chroma, hue, R/G/B…) | yes, in our Masking panel | More flexible than Lightroom |
| Depth range | none | missing | |
| Select Subject / Sky / Background, Objects (AI) | **AI object mask** (5.8, SAM 2.1): click the object | partial | No one-click sky or subject |
| People (face, skin, eyes, hair…) | none | missing | |
| Adaptive presets | none | missing | |
| A mask with its own set of sliders | our Masking panel: Exposure, Contrast, Highlights, Shadows, Temp, Tint, Hue, Saturation, Vibrance, and Amount | partial | Missing: Whites, Blacks, Curve, Texture, Clarity, Dehaze, Sharpness. Why: [research.md, R15](../specs/001-lightroom-layout/research.md) |
| Add / Subtract | Add only | partial | A plugin can't choose what a new shape is subtracted from |

## Healing

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Spot removal: Heal / Clone | retouch (heal, clone, fill, blur) | yes | `Q` |
| Content-aware Remove, Generative Remove | none | missing | A free AI model removed an object inside darktable in a test. Planned as the last step of the [roadmap](lightroom-roadmap.md) |
| Red Eye / Pet Eye | none | missing | No red-eye module in 5.8. Use retouch *fill* |

## Workflow tools

| Lightroom | darktable | Status | Notes |
|---|---|---|---|
| Before / After (`\`, Y) | snapshots, including side-by-side; `\` and `Y` toggle the last snapshot (`auto_snapshot` plugin) | partial | Compares with the snapshot taken when the photo opened, not the import state |
| Reference view | snapshot of another photo | partial | |
| Presets | styles, plus presets for each module | yes | |
| Sync / Auto Sync | copy / paste history (Ctrl+C/V, Ctrl+Shift+C/V); darkroom *synchronize selection* (Ctrl+X) | yes | |
| Virtual copies, snapshots, history | duplicates, snapshots, history | yes | |
| HDR merge | `Ctrl+H`, for the selected raws | yes | |
| Edit in Photoshop | `Ctrl+Shift+E`, with your edits | yes | [Or in another program](lightroom-interface.md#edit-in-another-program) |
| Panorama merge | none | missing | The Lua `hugin` script hands off to Hugin |
| Lens Blur | none | missing | |
| Soft proofing | soft proof (Ctrl+S), gamut check (Ctrl+G) | yes | |

## Whites and Blacks

Lightroom's Whites and Blacks set where the tone curve clips at each end. darktable's default **sigmoid** tone mapper has no slider for that; its curve never quite clips.

**What this setup does:** option 1. It sets the AgX workflow in `config/lightroom.conf` and puts AgX's white relative exposure, black relative exposure and auto tune levels into the quick panel, after Shadows as in Lightroom. Photos already edited with sigmoid keep it; see [lightroom-interface.md](lightroom-interface.md#tone-mapper-agx-instead-of-sigmoid).

The options are:

1. **Switch to the AgX workflow (closest).** In Preferences → processing → *auto-apply pixel workflow defaults*, choose `scene-referred (AgX)` (setting `plugins/darkroom/workflow`).
   - AgX has **white relative exposure** and **black relative exposure** sliders, which work like Whites and Blacks.
   - Its *auto tune levels* sets both from the photo.
   - Its contrast and toe/shoulder sliders shape the curve.
   - Changing the workflow only affects photos you haven't edited yet.
2. **Blacks only, with sigmoid.** Use the exposure module's **black level correction**. Its direction is the opposite of Lightroom's: positive values make blacks darker, negative values lift them.
3. **Whites with sigmoid.** Use the tone equalizer's top zones (−1 EV / 0 EV), or the white point in rgb levels. Sigmoid's *target white* sets the display's white output, not the clipping point.
