# Research: Subject, Sky and Background with one click

Step 5 of [the roadmap](../../docs/lightroom-roadmap.md). Nothing is built yet: it needs a free AI model, which the owner has to agree to download. This is what was tried in a test copy of darktable 5.8.0 on 2027-01-02.

### R1 - A mask from a file works
- darktable's *raster mask file* module (`rasterfile`) reads a picture (PFM) as a mask, and another module can use it.
- A plugin can't set the file's name or choose the mask through darktable's controls. It can write a **style** with both modules and apply that.
- Result: with a mask for the upper half, only the upper half got darker. It stayed in place when the photo was cropped. Our Masking panel listed it as *Mask 1*.

### R2 - What the style needs
- `rasterfile` version 1: the number 7, then folder and file name with 2048 characters each.
- Blend settings version 15, 420 bytes: mask mode 9, **color space 4**, source `rasterfile`. With color space 0 darktable loads the mask and then ignores it: the change covers the whole photo.
- The mask's copy of *color balance rgb* must be the second one. If the photo has none yet, the style has to bring an unchanged first one too, or the mask takes its place.
- The file may be small: 64 x 48 points were scaled up to the photo.

### R3 - Still to do
- Masking counts a mask as placed when it has a shape or a range. It has to accept one from a file too: its sliders are gray now.
- The AI needs the photo without crop and rotation, because the file is used before those.
- The mask file has to stay where it is. If it's gone, darktable shows the photo without the change.
- A model has to be chosen, and its license checked. A model for the subject doesn't find the sky; that takes a second one.
- *Background* is the subject, inverted.
