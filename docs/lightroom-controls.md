# Every Lightroom slider and where it is in darktable

Lightroom Classic's Develop sliders, panel by panel, with the darktable 5.8 control that does the same job. Slider names were checked against the installed module DLLs.

**Status:**
- **yes:** same job, sometimes under another name.
- **partial:** similar, but works differently.
- **missing:** no equivalent.

**Plugin?** says whether a Lua plugin could close the gap:
- **regroup:** a Lua panel can show the darktable control under the Lightroom name, in Lightroom's layout.
- **no:** needs new image processing, which Lua can't add. Building it would mean a C module.

> Most "missing" sliders are inside a darktable module. The quick panel only has the Basic ones. Use the tabs, or the module search box at the top of the right panel (for example type `vignet`).

## Basic

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Treatment: Color / B&W | color calibration *gray* tab, or monochrome | yes | |
| Profile | none (camera look via the `apply_camera_style` plugin; creative looks via LUT 3D) | partial | no |
| Profile *Amount* | blending *opacity* on the LUT 3D module | partial | regroup |
| WB preset (As Shot, Daylight…) | white balance *settings* | yes | |
| Temp, Tint | white balance: temperature, tint | yes | |
| Exposure | exposure | yes | |
| Contrast | AgX: contrast | yes | |
| Highlights, Shadows | contrast & texture: highlights, shadows | yes | |
| Whites, Blacks | AgX: white / black relative exposure | yes | |
| Texture, Clarity | contrast & texture: fine details, medium details | yes | |
| Dehaze | haze removal: strength | yes | |
| Vibrance, Saturation | color balance rgb: global vibrance, global saturation | yes | |
| Auto | none for the whole panel (AgX *auto tune levels* covers whites and blacks) | partial | yes, by driving the module auto tools; see [plugins-plan.md](plugins-plan.md) |

## Tone Curve

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Parametric: Highlights, Lights, Darks, Shadows | none as a curve; the tone equalizer has one slider per exposure zone | missing | **regroup**: 4 sliders that drive the tone equalizer zones (plan phase 1) |
| Parametric split points (3 handles) | none | missing | no |
| Point curve: RGB, Red, Green, Blue | rgb curve | yes | |
| Curve presets (Linear / Medium / Strong) | rgb curve presets (save your own) | partial | |

## HSL / Color

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Hue / Saturation / Luminance × Red, Orange, Yellow, Green, Aqua, Blue, Purple, Magenta | **color equalizer**: hue, saturation and brightness pages with nodes for red, orange, yellow, green, cyan, blue, lavender, magenta. Its **control sliders** option shows one slider per colour, like Lightroom | yes | regroup into a Lightroom HSL grid |
| Targeted adjustment (drag on the photo) | color equalizer / color zones picker | partial | |
| B&W Mix (8 colour sliders) | color calibration *gray* tab: red, green, blue weights (3) | partial | no |

## Color Grading

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Shadows / Midtones / Highlights / Global: hue, saturation, luminance | color balance rgb, *4 ways* tab: shadows lift, highlights gain, power (mid-tones), global offset, each with luminance, hue and chroma | yes | |
| Colour **wheels** | none: hue and chroma are sliders | partial | no (Lua widgets have no wheel) |
| Blending, Balance | color balance rgb *masks* tab: shadows fall-off, white fulcrum, highlights fall-off, grey fulcrum | partial | regroup |

## Detail

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Sharpening: Amount, Radius | sharpen: amount, radius | yes | |
| Sharpening: Detail | sharpen: threshold | partial | |
| Sharpening: **Masking** (Alt-drag edge preview) | none in sharpen. Use a blending mask with *details threshold* | partial | no |
| Noise Reduction: Luminance | denoise (profiled): strength | yes | |
| Noise Reduction: Detail, Contrast | denoise (profiled): preserve shadows, bias correction, central pixel weight (different model) | partial | no |
| Color noise: Color, Detail, Smoothness | denoise (profiled) with luma/chroma separated (Y0U0V0 colour mode) | partial | no |
| Denoise (AI) | AI restore (lighttable utility) | yes | |

## Lens Corrections

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Enable Profile Corrections | lens correction (lensfun or embedded metadata) | yes | |
| Profile: Distortion / Vignetting *amount* | lens correction: choose which corrections run; strength of each to verify | partial | |
| Remove Chromatic Aberration | chromatic aberrations; raw chromatic aberrations | yes | |
| **Defringe**: Purple / Green amount and hue | none current (the old defringe module is deprecated) | missing | no |
| Manual: Distortion | lens correction (manual) | partial | |
| Manual: Vignetting amount, midpoint | vignetting module, or lens correction | yes | |

## Transform

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Upright: Auto / Guided / Level / Vertical / Full | rotate and perspective: structure detection, automatic fit, drawn lines | yes | |
| Vertical, Horizontal | rotate and perspective: lens shift vertical / horizontal | yes | |
| Rotate | rotate and perspective: rotation | yes | |
| Aspect | rotate and perspective: aspect adjust | yes | |
| Scale, X Offset, Y Offset | none (use crop) | partial | no |
| Constrain Crop | rotate and perspective: automatic cropping | yes | |

## Effects

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Vignette: Amount | vignetting: brightness | yes | regroup as one Lightroom-style vignette panel |
| Vignette: Midpoint | vignetting: fall-off start | yes | regroup |
| Vignette: Feather | vignetting: fall-off radius | yes | regroup |
| Vignette: Roundness | vignetting: shape, automatic ratio, width/height ratio | yes | regroup |
| Vignette: **Highlights**, Style (highlight / colour priority) | none (vignetting has saturation instead) | missing | no |
| Grain: Amount | grain: strength | yes | |
| Grain: Size | grain: coarseness | yes | |
| Grain: **Roughness** | none (grain has *mid-tones bias* instead) | partial | no |

## Calibration

| Lightroom | darktable | Status | Plugin? |
|---|---|---|---|
| Red / Green / Blue Primary: Hue, Saturation | AgX / sigmoid *primaries*; color calibration R / G / B tabs | yes | |
| **Shadows Tint** | none directly; color balance rgb shadows lift hue and chroma come close | partial | regroup |
| Process Version | n/a | — | |

## Summary

- **Already there (most of it):** most Lightroom sliders exist. They just live inside darktable modules with different names, and the quick panel holds only the Basic set.
- **A Lua plugin can help with layout, not new processing:** it can put darktable's controls in Lightroom's layout under Lightroom's names (vignette, HSL grid, grading) and add a parametric-curve facade on the tone equalizer.
- **Truly missing, and a plugin can't add them:**
  - sharpening Masking;
  - Defringe;
  - vignette Highlights / Style;
  - grain Roughness;
  - parametric curve split points;
  - colour wheels;
  - Profile browser;
  - B&W 8-colour mix.

  Each would need new processing code in darktable.
