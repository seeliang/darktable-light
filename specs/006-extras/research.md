# Research: Extras

Read in the source of darktable 5.8.0, or tried in a test copy.

### R1 - Sliders
- **Glow** is darktable's *bloom*. Its default threshold (90 %) shows nothing on most photos, so the slider sets 75 %.
- **Defringe**: darktable's *defringe* module is deprecated. The strength of *chromatic aberrations* does the same job, and it's the same module as the checkbox *Remove chromatic aberration*.
- **Amount** is the opacity of the mask's module copy. Lightroom's goes to 200, darktable's ends at 100.

### R2 - On the photo
- The *tone equalizer* and the *color equalizer* change what is under the mouse when you turn the wheel, as long as they have the focus and are open.
- The tone equalizer switches itself on with the first step. The color equalizer only reads the photo while it's on. So the button switches it on, and off again if nothing was changed.
- For a test, the wheel has to come from the place where the real mouse is. The test moves its window there and back ([tap.ps1](../../tests/win/tap.ps1)).

### R3 - Another program
- A plugin can open a file on Windows only if its name has nothing but English letters. So darktable writes the TIFF to the temporary folder, and a small command file moves it beside the original and starts the program: in there every name works. It also means that only one black window flashes up.
- A plugin can't ask when a file was changed. So a few pieces of the copy are compared every 3 seconds.
- darktable keeps the old picture of a file that was changed. `drop_cache()` alone isn't enough: the grid redraws a picture only when a new one has been made, so the smallest size is made again with `generate_cache()`.
- darktable's own *external editors* script only opens photos that are JPG or TIFF already, without the edits.

### R4 - HDR merge
- It's darktable's own command, `lib/image/create HDR`. It takes raws and writes a DNG beside them. This version lines up the photos first.
