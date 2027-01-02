# Implementation Plan: Reset under the mouse, and an eye for each section

**Date**: 2027-01-02 | **Spec**: [spec.md](spec.md)

New files: `lua/lightroom/lib/reset.lua` and `eye.lua`. Changed: `basic_plus.lua`, `lib/presets.lua`, `config/hide-darktable.css`, three icons. Tests: `reset`, `eye`.

| Principle | |
|---|---|
| I. Same content and position as Lightroom? | Yes |
| II. Anything visible that isn't in Lightroom? | No |
| III. Can a plugin do it? | Yes, with the style file |
| IV. Plug and play? | Yes |

## What was found

- **darktable doesn't tell a plugin where the mouse is**, but its style file knows. So the buttons are always there, and the style file makes them visible under the mouse.
- darktable's sliders don't react to the style file's `:hover`, buttons do. And a slider draws its own name above everything that lies over it. So our sliders have no name of their own: a button over the empty place shows it, and the style file swaps the name and the word "Reset" under the mouse.
- A button takes the clicks of what lies under it. The first version reached down to the slider's line: a low value couldn't be dragged, and a click or a short drag there set the slider back. Now it's as wide as the name and ends above the slider's handle. Tried in between: an arrow in the empty strip after the number; nothing was blocked, but the owner wants it as in Lightroom.
- An icon button at the end of a heading gets its place the same way, with a negative margin: the heading keeps its width.
- **The eye** switches off the modules that only one section uses. Exposure, the white balance, the tone mapper and *contrast & texture* can't be switched off for one section: their values are noted and set to neutral. The notes are in darktable's settings, one line for each photo and section, because darktable cuts a line after 1,023 letters. A section stays off if you go to another photo, and also in an export. A plugin can't do something just before the photo changes.
- In a box, a widget that is added later only gets the width it needs. One that's there from the start gets all of it. So the name's button sits in a box of its own.
- After a test's drag in a window that isn't under the real mouse, GTK shows nothing under the mouse until the next click. With a drag as a real mouse does it (`pull` in `tests/win/tap.ps1`) it works.
