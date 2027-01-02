# Implementation Plan: Reset under the mouse, and an eye for each section

**Date**: 2027-01-02 | **Spec**: [spec.md](spec.md)

New file: `lua/lightroom/lib/reset.lua`. Changed: `basic_plus.lua`, `lib/presets.lua`, `config/hide-darktable.css`, three icons. Test: `reset`.

| Principle | |
|---|---|
| I. Same content and position as Lightroom? | Yes |
| II. Anything visible that isn't in Lightroom? | No |
| III. Can a plugin do it? | Yes, with the style file |
| IV. Plug and play? | Yes |

## What was found

- **darktable doesn't tell a plugin where the mouse is**, but its style file knows. So the buttons are always there, and the style file makes them visible under the mouse.
- darktable's sliders don't react to the style file's `:hover`, buttons do. So an invisible button with the same text lies over the slider's name. The style file moves it there.
- An icon button at the end of a heading gets its place the same way, with a negative margin: the heading keeps its width.
- In a box, a widget that is added later only gets the width it needs. One that's there from the start gets all of it. So the name's button sits in a box of its own.
- After a test's drag in a window that isn't under the real mouse, GTK shows nothing under the mouse until the next click. With a drag as a real mouse does it (`pull` in `tests/win/tap.ps1`) it works.
