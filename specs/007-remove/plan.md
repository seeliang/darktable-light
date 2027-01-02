# Implementation Plan: Remove

**Date**: 2027-01-02 | **Spec**: [spec.md](spec.md)

darktable's *retouch* module does the work. It stays folded: its buttons only need the focus, which the page gives it and takes away again. New file: `lua/lightroom/lib/remove.lua`. Test: `remove`.

| Principle | |
|---|---|
| I. Same content and position as Lightroom? | Yes. Different: Lightroom picks the place it copies from by itself; here it's right beside the spot until you drag it |
| II. Anything visible that isn't in Lightroom? | One gray line with the module's name, below the page |
| III. Can a plugin do it? | Yes |
| IV. Plug and play? | Yes |

## What was found

- darktable draws one spot after the other if its button is pressed "with Ctrl". A plugin can do that.
- While a shape is being drawn, darktable doesn't show the others. So there is an *Edit spots* button.
- The size of a new spot can't be read or set by a plugin, only made smaller or larger by a step. So there are buttons instead of a slider.
- darktable switches its module on as soon as the brush is ready, and that counts as an edit. When the page closes and there is no spot, the page undoes its own step. If you go to the next photo with the arrow keys, darktable doesn't ask the page, and the photo you left counts as edited. It looks the same.
- **Undo can freeze darktable**, like the commands for stars and labels ([R4](../002-lightroom-window/research.md#r4-buttons-that-freeze-darktable)): it lets the window handle other events before it's done. A test froze that way. So every undo step runs alone.
- The *Opacity* of a spot only has a number after a click on that spot. For the first spot, darktable hides the slider again at once; after a click beside it and on it again it works, and so do all others. Nothing a plugin can press changes that. In a test the click must let the mouse rest there first (`rest` in `tests/win/tap.ps1`).
- An empty list instead of the module's folded line was tried. Crop can't be dragged then, so the line stays.
