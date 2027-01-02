# Implementation Plan: Extras

**Date**: 2027-01-02 | **Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Constitution Check

| Principle | |
|---|---|
| I. Same content and position as Lightroom? | Yes for the sliders and keys. Different: the curve and the tools for the photo open below the page, and you turn the mouse wheel instead of dragging |
| II. Anything visible that isn't in Lightroom? | Only while the curve or one of these tools is open |
| III. Can a plugin do it? | Yes. Panorama needs another program |
| IV. Plug and play? | Yes: the program for Ctrl+Shift+E is found by itself |

## The pieces

| | Files | Test |
|---|---|---|
| 1. Glow, Defringe, Amount | `basic_plus.lua` | `extras`, `mask` |
| 2. Curve graph, on the photo, Point Color | `basic_plus.lua`, `apply.py` (pages of darktable's list) | `onphoto` |
| 3. Edit in another program, HDR merge | new `lib/editor.lua`, `bar.lua`, `shortcuts-lightroom.txt` | `editor`, with a small program made for the test |
