# Implementation Plan: Lightroom Layout

**Branch**: none (`main`) | **Date**: 2026-12-31 | **Spec**: [spec.md](./spec.md)

## Summary

Make Library and Edit look like the newer Lightroom app. Settings place the panels, a small new plugin shows or hides darktable's own panels, and our editing panel is regrouped into Light, Color, Effects, Detail, Optics and Geometry with a tool row on top. Details and test results: [research.md](./research.md).

## Technical Context

**Language/Version**: Lua 5.4 (darktable's), Python 3 for the installer

**Primary Dependencies**: darktable 5.8.0

**Storage**: darktable's settings files and its preset table in `data.db`

**Testing**: scripts driving a throwaway darktable, plus key presses by hand

**Target Platform**: Windows now; nothing here is specific to Windows

**Project Type**: darktable plugins and settings

**Performance Goals**: show or hide everything within 2 seconds

**Constraints**: settings only change while darktable is closed; the top of the right column doesn't scroll; plugins can't change panel order

**Scale/Scope**: 2 views, about 35 panels, 6 sections

## Constitution Check

| Question | Answer |
|---|---|
| I. Same content and position as Lightroom? | Yes, except: two views; tools sit below the tool row, inside darktable's module list; exact order of the tool icons still to check in the real app |
| II. Anything visible that isn't in Lightroom? | darktable's logo, color labels, the "active modules" button and the tone mapper. The button keeps old edits reachable; the tone mapper stands in for Profile |
| III. Can a plugin do it? | Yes. Settings first, then our own Lua. Mostly tested, see research.md |
| IV. Works on another computer? | The new files do. The installer still needs Python, which is an existing gap for the separate install spec |

Gate: passes with the exceptions listed. Checked again after the design: no change.

## Project Structure

```text
config/layout.conf              new: one rule per panel
config/shortcuts-lightroom.txt  E, D, Ctrl+1 to Ctrl+6
lua/lightroom/layout.lua        new: the show-everything switch
lua/lightroom/basic_plus.lua    new sections, tool row, base-copy targeting
lua/lightroom/collections.lua   label "Albums"
lua/lightroom/deleted.lua       label "Deleted"
scripts/apply.py                "layout" part, shorter module preset
tests/run-layout-probe.sh       new, with probe_layout.lua
docs/lightroom-interface.md     what is hidden and how to show it
```

**Structure Decision**: keep the current folders. Internal panel names stay the same, so existing albums, deleted photos and settings carry over.

## Order of work

1. **Library layout** (Story 2): `layout.conf`, installer part, labels. Settings only, so it's the safest step.
2. **Show-everything switch** (Story 3): before anything in Edit is hidden.
3. **Base-copy targeting** in our panel (R5): before masking gets a button.
4. **Edit sections and tool row** (Story 1).
5. **Shorter module list**, with today's tabs kept as a second preset.
6. **Keys** (Story 4), docs, full test run, then install.

Each step can be installed and used on its own.

## Risks

| Risk | Handling |
|---|---|
| Our sliders move a mask instead of the photo | step 3 comes first, with its own test |
| Too many open sections push the tools off the screen | tool row folds them; the existing row limit stays |
| darktable turns the timeline back on | hide the bottom strip in Library; test after restart |
| Old edits use hidden modules | "active modules" button; check 5 in quickstart |
| A darktable update renames panels | rules for unknown panels are skipped with a message |

## Complexity Tracking

No violations beyond the exceptions above.
