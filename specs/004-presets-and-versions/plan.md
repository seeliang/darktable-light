# Implementation Plan: Presets and Versions

**Branch**: none (`main`) | **Date**: 2027-01-02 | **Spec**: [spec.md](./spec.md)

## Summary

Adds Step 3 of `docs/lightroom-roadmap.md` via a dedicated library module `lua/lightroom/lib/presets.lua` wired into `lua/lightroom/basic_plus.lua`, plus `Copy…` in `lua/lightroom/bar.lua`, two new icons (`favorites.svg`, `presets.svg`), and shortcuts (`Shift+P`, `Shift+V`, `Ctrl+Shift+S`, `\`) in `config/shortcuts-lightroom.txt`. Putting Step 3's UI and helpers in `lua/lightroom/lib/presets.lua` keeps `basic_plus.lua` well under Lua 5.4's 200-local limit and is automatically installed/undone by `scripts/apply.py` (`LUA_FOLDERS`).

## Constitution Check

| Question | Answer |
|---|---|
| I. Same content and position as Lightroom? | Yes: Favorites at top of right-edge strip, Presets and Versions in the strip, `Copy…` in the bottom bar, `\` for original. |
| II. Anything visible that isn't in Lightroom? | No; darktable's 534 built-in `_l10n_darktable|` camera styles are filtered out of Presets, and `versions` moves from darktable's left-column duplicate panel to its own right-edge page. |
| III. Can a plugin do it? | Yes: `dt.styles`, `image:duplicate()`, `image.version_name`, `dt.gui.libs.snapshots`, `post-import-image`, and `copy history parts`. All verified in throwaway darktable 5.8. |
| IV. Works on another computer? | Yes: uses standard darktable Lua APIs and user preferences; no personal paths. |
