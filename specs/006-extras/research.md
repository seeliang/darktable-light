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

### R3 - Panorama
- Hugin's installer also brings its steps as programs for the command line: `pto_gen`, `cpfind`, `cpclean`, `checkpto`, `linefind`, `autooptimiser`, `pano_modify`, `hugin_executor`. Three photos of 1200 × 800 take about 6 seconds. `checkpto` tells whether every photo belongs to the others.
- darktable's own *hugin* script opens Hugin's window and leaves the steps to you.
- A plugin can open a file on Windows only if its name has nothing but English letters. So darktable writes the photos to the temporary folder with plain names, and a small command file does the steps and moves the result beside the first photo: in there every name works. It also means that only one black window flashes up.
- A plugin can't start a program and hear when it's done. The command file writes its progress to a file, and keeps its log open until it has ended: as long as the log can't be renamed, it runs.

### R4 - HDR merge
- It's darktable's own command, `lib/image/create HDR`. It takes raws and writes a DNG beside them. This version lines up the photos first.
