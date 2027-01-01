# Implementation Plan: The Lightroom Window

**Branch**: none (`main`) | **Date**: 2027-01-01 | **Spec**: [spec.md](./spec.md)

## Summary

darktable's own bars are hidden by settings, not removed, and a style file makes the window dark and compact. Two bars of our own replace them: a strip of icons beside the sliders, and a bar under the photo and under the grid. A small separate script watches over them and brings darktable's bars back if they don't run. Details and test results: [research.md](./research.md).

## Technical Context

**Language/Version**: Lua 5.4 (darktable's), GTK 3 CSS, Python 3 for the installer

**Primary Dependencies**: darktable 5.8.0

**Storage**: darktable's settings files, `user.css`, `shortcutsrc`

**Testing**: scripts driving a throwaway darktable with drawn photos, screenshots, and keys pressed by hand

**Target Platform**: Windows

**Project Type**: darktable plugins, settings and a style file

**Performance Goals**: the bar follows a change within 1 second; starting takes at most 1 second longer

**Constraints**: settings only change while darktable is closed; the top of the right column doesn't scroll; a plugin can't put anything below the filmstrip; commands for stars and labels freeze darktable when another plugin job talks to it at the same moment

**Scale/Scope**: 2 views, 5 ways to show photos in the Library, about 30 buttons, 20 keys

## Constitution Check

| Question | Answer |
|---|---|
| I. Same content and position as Lightroom? | Yes, except for the differences listed in the spec, all with a darktable limit or the owner's decision as reason |
| II. Anything visible that isn't in Lightroom? | History (asked for by the owner), and the panels the first feature kept. darktable's bars are hidden, and "…" brings them back |
| III. Can a plugin do it? | Yes: settings and a style file first, then our own Lua. All of it tested |
| IV. Works on another computer? | Yes: no personal paths, sizes follow the Windows scaling, a backup first, undo removes everything. Only tested on one computer |

Gate: passes. Checked again after the design: no change.

## Project Structure

```text
lua/lightroom/bar.lua           new: the bar under the photo and under the grid
lua/lightroom/guard.lua         new: brings darktable's bars back if ours don't run
lua/lightroom/lib/turns.lua     new: plugin jobs take turns, so no button freezes darktable
lua/lightroom/lib/window.lua    new: what is visible in the window, and switching it
lua/lightroom/lib/photos.lua    new: which photos a command acts on
lua/lightroom/lib/icon.lua      new: an icon button
lua/lightroom/icons/*.svg       new: the icons
lua/lightroom/basic_plus.lua    icon strip instead of the tool row, pages, "…", mask keys
lua/lightroom/layout.lua        shows and hides bars as well as panels, full screen; no panel of its own
lua/lightroom/collections.lua   takes turns
lua/lightroom/deleted.lua       takes turns
config/hide-darktable.css       colors, icons, darktable's bars
config/layout.conf              hidden panels stay in the window, folded and invisible; new state "off"
config/layout-settings.conf     which bars are hidden, thumbnails
config/theme.conf               new: dark and compact
config/shortcuts-lightroom.txt  Lightroom's keys
scripts/apply.py                installs and removes all of this
tests/run-window-probe.sh       new, with probe_window.lua: bars, buttons, freeze, broken setup, keys
tests/win/                      new: what all tests share (a throwaway darktable, pictures, clicks, keys)
tests/run-lua-test.sh           new: syntax of every Lua file, and turns.lua without darktable
tests/run-install-test.sh       also the upgrade from an older version
```

**Structure Decision**: keep the current folders. Files in a folder named `lib` aren't listed as plugins by darktable's script manager.

## Order of work

1. **Taking turns** (`turns.lua`) in the four existing plugins. Nothing visible changes, and the old tests must still pass.
2. **Icon strip and pages** (Story 1).
3. **Bar in both views** (Story 2), while darktable's bars are still there.
4. **Hiding darktable's bars, "…", the guard** (Story 3), with the setup broken on purpose.
5. **Keys** (Story 4) and **thumbnails** (Story 5).
6. Installer, undo, docs, full test run, install.

Steps 2 to 5 can each be tested on their own.

## Risks

| Risk | Handling |
|---|---|
| A button freezes darktable | jobs take turns; a test presses stars and labels many times next to our other jobs |
| The setup fails and nobody finds darktable's buttons | the guard; darktable's own Ctrl+H when no plugin runs at all |
| The style file isn't loaded | every icon button also has a text label, so it stays readable |
| A hidden panel switches off its keys | hidden panels stay in the window, folded and invisible |
| A tool's page is shorter than the strip, which leaves a gap above darktable's tool | accepted until Crop (step 2) and Remove (step 7) get their own pages |
| darktable closes while the photo fills the screen | noticed at the next start and undone |
| An update of darktable renames parts of the window | the style rules then do nothing; the installer only accepts version 5.8 |

## Complexity Tracking

| Part | Why it's needed | Simpler way, and why not |
|---|---|---|
| A separate guard script | it has to run when the others don't | a check inside the bar can't report that the bar itself is broken |
| Taking turns | stars and labels freeze darktable without it | setting the stars directly works, but then undo doesn't |
| Asking for the photos in the window's thread | darktable frees that list while its window may be reading it, and the bar asks all the time | asking only when a button is pressed: then the bar can't show the photo's stars |
