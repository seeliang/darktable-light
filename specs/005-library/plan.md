# Implementation Plan: The Library

**Date**: 2027-01-02 | **Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Summary

The Albums panel becomes the Photos panel. Albums stay tags and the filters are darktable's own, so nothing has to be converted and "Show all darktable panels" still shows the same things. The other pieces use what steps 1 to 3 built: the icon strip for Info and Keywords, the bar for the flag and the stacks, and the way keys are registered.

## Constitution Check

| Principle | |
|---|---|
| I. Same content and position as Lightroom? | Yes: Photos panel at the left, pages in the strip at the right. Different: dates and folders open as darktable's list below the panel |
| II. Anything visible that isn't in Lightroom? | No. darktable's collections panel is invisible until By Date or Folders opens it |
| III. Can a plugin do it? | Yes: filters, tags, metadata and groups can all be reached from Lua. Not possible: covers, dragging, a flag on the thumbnail |
| IV. Plug and play? | Yes: no new setting to make, and today's albums are in the list right away |

## The pieces

| | Files | Test |
|---|---|---|
| 1. Photos, albums, target album | `collections.lua`, `deleted.lua`, `layout.conf`, `hide-darktable.css` | `collections`, `deleted`, `panels` |
| 2. Pick flag | `collections.lua`, `bar.lua`, `shortcuts-lightroom.txt` | `collections`, `keys`, `bar` |
| 3. Search | `bar.lua`, `shortcuts-lightroom.txt` | `bar` |
| 4. Info and Keywords | new `lib/info.lua`, `basic_plus.lua` | new part `info` |
| 5. Stacks | `bar.lua` | `bar` |

Each piece is pushed and installed when its tests pass, before the next one starts.
