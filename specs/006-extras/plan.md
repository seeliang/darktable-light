# Implementation Plan: Extras

**Date**: 2027-01-02 | **Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Constitution Check

| Principle | |
|---|---|
| I. Same content and position as Lightroom? | Yes for the sliders and keys. Different: the curve and the tools for the photo open below the page, and you turn the mouse wheel instead of dragging |
| II. Anything visible that isn't in Lightroom? | Only while the curve or one of these tools is open |
| III. Can a plugin do it? | Yes. Panorama needs the free program Hugin; nothing comparable is built into darktable |
| IV. Plug and play? | Yes: Hugin is optional and found by itself |

## The pieces

| | Files | Test |
|---|---|---|
| 1. Glow, Defringe, Amount | `basic_plus.lua` | `extras`, `mask` |
| 2. Curve graph, on the photo, Point Color | `basic_plus.lua`, `apply.py` (pages of darktable's list) | `onphoto` |
| 3. HDR merge | `bar.lua`, `shortcuts-lightroom.txt` | asks for several photos: `panorama` |
| 4. Panorama | new `lib/panorama.lua`, `bar.lua`, `shortcuts-lightroom.txt` | `panorama`, with three drawn photos ([views.py](../../tests/views.py)) |
