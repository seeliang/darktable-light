# darktable-light

My darktable 5.8 setup on Windows: an interface that feels like Lightroom, and GPU acceleration on an AMD RX 9060 XT. The settings live in `config/`, and `scripts/apply.py` applies them to a fresh install.

| Topic | Doc |
|---|---|
| Lightroom-style panels, shortcuts, plugins | [docs/lightroom-interface.md](docs/lightroom-interface.md) |
| What darktable lacks compared with Lightroom (editing) | [docs/lightroom-gaps.md](docs/lightroom-gaps.md) |
| Every Lightroom slider and where it is in darktable | [docs/lightroom-controls.md](docs/lightroom-controls.md) |
| Plugins to fill those gaps: options and plan | [docs/plugins-plan.md](docs/plugins-plan.md) |
| Edit panel ("basic+"): tools, Light, Color, Effects, Detail, Optics, Geometry | [docs/basic-plus.md](docs/basic-plus.md) |
| Albums panel: group photos, export a group to JPG | [docs/collections-export.md](docs/collections-export.md) |
| Deleted panel: a Deleted group, 30 days | [docs/deleted-group.md](docs/deleted-group.md) |
| AMD GPU (OpenCL) fix | [docs/gpu-amd.md](docs/gpu-amd.md) |
| Backing up photos and config to Google Drive | [docs/backup-google-drive.md](docs/backup-google-drive.md) |

## Machine

- Windows 11. darktable 5.8.0 is installed at `I:\darktable`.
- Ryzen 7 5800X, 32 GB RAM.
- RX 9060 XT 16 GB, used by darktable. RX 6600 XT 8 GB, which drives the 4K display.
- Google Drive for desktop, mounted as `G:`.

## Where darktable keeps things

| What | Where |
|---|---|
| Config folder | `%LOCALAPPDATA%\darktable`. From WSL: `/mnt/c/Users/<you>/AppData/Local/darktable` |
| Settings | `darktablerc` (per workspace) and `darktablerc-common` (theme, font, language) |
| Keyboard shortcuts | `shortcutsrc` |
| Presets, styles, module-group layouts | `data.db` |
| Photo library (catalog) | `library.db`. A snapshot is made weekly and the last 10 are kept. |
| Edits per photo | a `.xmp` sidecar next to each image |
| Compiled GPU kernels | `%LOCALAPPDATA%\Microsoft\Windows\INetCache\darktable` |

darktable rewrites `darktablerc` and `shortcutsrc` when it exits. Change them only while darktable is closed, or your edits are lost.

## Apply

1. Close darktable.
2. Run the script:

```sh
# Windows (config folder found automatically)
python scripts\apply.py
# WSL
python3 scripts/apply.py /mnt/c/Users/<you>/AppData/Local/darktable
# only some parts
python3 scripts/apply.py <config> --only gpu
python3 scripts/apply.py <config> --only lightroom,plugins
python3 scripts/apply.py <config> --only panel   # the lightroom basic+ Lua panel
```

Parts: `lightroom` (module groups, quick panel, shortcuts), `plugins` (bundled Lua scripts), `panel` (the Edit, Albums and Deleted panels), `layout` (Lightroom's panel order, hidden panels, one click), `gpu` (OpenCL on the RX 9060 XT), `names` (Lightroom names: the en@lightroom interface language).

Separate tool: `scripts/fix-tone-mappers.py <config> [--test|--dry-run]` leaves one tone mapper (AgX) in photos that have two or more on, by having darktable apply a small style to each. `--test` runs on a copy of the library.

The script:

- refuses to run while darktable's lock files exist;
- backs up `darktablerc`, `darktablerc-common`, `shortcutsrc`, `data.db` and `user.css` to `backup-<timestamp>/` inside the config folder;
- is safe to run again.

## Undo

Close darktable, then copy the files from a `backup-*` folder back into the config folder.

## Findings

Things that were not obvious and cost time:

- **Config files are rewritten on exit.** darktable rewrites `darktablerc` and `shortcutsrc` when it exits, so change them only while it's closed.
- **The Lightroom-style panel only shows in darkroom.** With an empty library you only see the lighttable, so the setup looked as if it hadn't been applied.
- **AMD GPUs are off by default.** darktable ships with `clplatform_amdacceleratedparallelprocessing=false`. With two AMD driver versions installed, the platform also appears twice. See [docs/gpu-amd.md](docs/gpu-amd.md).
- **`darktable-cltest` hangs if run naively.** While darktable is open it needs `--configdir <temp> --library :memory:`, and it never exits by itself, so wrap it in `timeout`.
- **Slow or delayed preview.** Two causes:
  - the running darktable had been started before the GPU fix, so it was processing on the CPU;
  - the photo was opened from `G:\My Drive`, which Google Drive streams on demand.

  Restart darktable after changing GPU settings, and keep photos on a local disk.
- **The scope defaults to a waveform** (`plugins/darkroom/histogram/mode=waveform`) on a log scale, not a Lightroom-style histogram.
- **Removed shortcuts come back.** darktable re-adds a default shortcut that's simply deleted from `shortcutsrc`. It has to be written as `key=disabled;action`.
- **Whites and Blacks need AgX.** They don't exist with the default sigmoid tone mapper; AgX has them as white/black relative exposure. Their IDs have **no** section: `agx/white relative exposure`. Only the auto-tune picker is in `agx/exposure range/…`. The first version used the wrong IDs, so the two sliders never appeared in the quick panel. A slider's ID only has a section where the module's code declares one; read it from darktable's source or with `tests/run-probe.sh`. See [docs/lightroom-gaps.md](docs/lightroom-gaps.md).
- **Two tone mappers can end up on at once.** The first raw's history shows filmic switched on, sigmoid switched off, then sigmoid switched back on (probably by the old sigmoid Contrast slider in the quick panel). The quick panel must only hold widgets of the workflow's own tone mapper. In the library, check with `select operation, enabled from history where imgid=… order by num` (the last entry per module, up to `history_end`, wins).
- **Lua sliders don't report changes.** In darktable 5.8 only Lua buttons, combo boxes, check buttons, entries and file choosers have callbacks. The basic+ panel therefore polls its open section about 6 times a second. See [docs/basic-plus.md](docs/basic-plus.md#findings).
- **Lua panels can't go in the right column's middle slot.** darktable moves any plugin placed there over to the left in darkroom (`dt_lib_get_container`), which is why every Lua plugin sits on the left. The right column's top slot works: the basic+ panel sits under the histogram and module tabs.
- **Preferences "missing".** The ⚙ is in the toolbar row of the top panel. When the top panel is collapsed (only a ▾ arrow at the top centre), it's hidden. Use **Ctrl+,** or click the arrow.
- **AI denoise/upscale will probably run on the CPU.** darktable 5.8's GPU runtime list for its AI features (`share/darktable/ort_gpu.json`) covers NVIDIA and Intel on Windows, not AMD.
- **Two config files.** darktable 5.8 keeps some settings in `darktablerc-common` (interface language, theme, font size); a key there overrides the same key in `darktablerc`.
- **Double tone mapping from camera styles.** darktable's bundled camera styles switch filmic on but predate AgX, so the apply_camera_style plugin plus the AgX workflow tone-mapped photos twice. The plugin is now off.
- **Lua's history-changed event only fires when leaving a photo.** Use `pixelpipe-processing-complete` to follow edits.
- **darktable translates Lua widget labels** that match its own strings, so a Lua panel follows the interface language for those words.

## Log

**2026-12-27**
- Installed darktable 5.8.0.
- Added the Lightroom-style module groups and shortcuts.
- Enabled four Lua plugins: auto_snapshot, apply_camera_style, OpenInExplorer and ext_editor.
- Found why the GPU wasn't used: darktable disables AMD OpenCL by default.
- Tested the RX 9060 XT-only setup with `darktable-cltest`.
- Switched the scope from waveform to a linear RGB histogram, like Lightroom's.
- 12:23: ran `scripts/apply.py` on the real config (all components). Backup: `backup-20261227-122319`.
- Found the first raw was imported from `G:\My Drive\photos`, which streams from Google and slows darktable down. Photos should move to a local disk.
- Wrote [docs/lightroom-gaps.md](docs/lightroom-gaps.md), a panel-by-panel list of what darktable lacks compared with Lightroom.
- Switched the workflow to AgX and added Whites, Blacks and auto tune levels to the quick panel. Sigmoid's contrast was replaced by AgX's.
- The first raw's history confirms the Lightroom-style quick panel is used (contrast & texture, haze removal, lens, rotation). It also has filmic and sigmoid both on.
- Crop applies only when the crop module loses focus. Added Enter (`iop/crop;focus;off`) as an apply-crop key; still being tested.
- Mapped every Lightroom Develop slider to darktable in [docs/lightroom-controls.md](docs/lightroom-controls.md). Most exist inside modules under other names; about 9 have no equivalent and can't be added by a plugin.
- Assessed how to fill the Lightroom gaps with plugins: Lua scripts, external tools, darktable 5.8's MCP server, or C modules. Wrote [docs/plugins-plan.md](docs/plugins-plan.md). Found that `darktable-mcp.exe` can't run while darktable is open (library lock).
- Built the "lightroom basic+" Lua panel (v1: basic, tone curve, HSL, color grading, auto, reset) after a design review in Lavish. Its paths and behaviour were checked against darktable 5.8.0's source and in a throwaway darktable instance (`tests/run-probe.sh`): 59/59 action paths valid, all 8 push tests correct, and the panel in the right column. See [docs/basic-plus.md](docs/basic-plus.md).
- Fixed the quick panel's Whites/Blacks IDs (`agx/white relative exposure`, `agx/black relative exposure`).
- 14:57: ran `scripts/apply.py --only lightroom,panel` on the real config: panel installed, quick panel fixed, Enter-for-crop shortcut added. Backup: `backup-20261227-145757`.
- 15:07: moved the basic+ panel to the left panel with every section open (`config/panel.conf`), because the right column's top slot doesn't scroll. Tested in the throwaway instance first. Backup: `backup-20261227-150719`.
- 15:30: back to the right column at the user's request, which is also the script's default. Several sections can be open, starting with basic only. Backup: `backup-20261227-153052`.
- Added the Progress section below so open work and quick wins are tracked in one place.
- Basic+ v2: added detail (sharpening, radius, masking, noise reduction), lens corrections (profile and chromatic aberration switches, rotate, vertical, horizontal), effects (vignette amount / midpoint / roundness / feather, grain amount / size) and calibration (red / green / blue primary hue and saturation). Reset panel now sets Lightroom's neutral rather than darktable's module defaults, and vignette amount also sets the vignette's saturation to 0. Probe: 79/79 paths, 16 push tests, module switch and reset all correct. Installed the Lua file while darktable was open (no settings changed); v1 kept as `backup-20261227-basic_plus-v1.lua.txt` in the config folder.
- Basic+: Exposure now shows 0 at darktable's starting exposure, like Lightroom. Tint stays absolute, as in Lightroom, which shows the camera's as-shot tint as a value. On the right, a row cap (default 14, Preferences → lua options) folds the section opened longest ago. The probe screenshot with basic + tone curve open (19 rows) left only 2 module rows visible, so 20 was too many. Installed by copying the Lua file.
- Mouse copy/paste: not possible. darktable's shortcut dispatcher only treats a click as a shortcut while a normal key is held, and has no right-click menu on thumbnails. Instead, Ctrl+Shift+V now pastes straight away (Lightroom's Paste Settings) and the dialog paste moves to Ctrl+Alt+V, in both the thumbnails and the lighttable history module. This waits for darktable to close (it rewrites shortcutsrc on exit).
- Commit: you'd already committed the day's work as `5183c88`.
- Double tone mapping, library-wide: a read-only check of a library copy showed 249 of 252 photos with AgX and filmic both on. Every history has the same steps 11–16 (basecurve off, bilat, colorbalancergb, exposure, filmic on, sigmoid off): the bundled *Sony ILCE-7* camera style, applied by the apply_camera_style plugin enabled earlier. The style predates AgX, so it never switches AgX off. `_DSC9540` predates the AgX switch: filmic + sigmoid, no AgX. Nothing changed in the library yet.
- Basic+: tone mapper switch (AgX / filmic) at the top of basic. It switches the others off, including sigmoid and base curve, warns when a photo has none or several on, and contrast / whites / blacks / auto follow it. Also fixed: the panel didn't follow edits made outside it while a photo was open, because darktable's history-changed event only fires when leaving a photo. It now syncs after every preview refresh. Probe: 82/82 paths, AgX → filmic → both on (⚠) → AgX all correct. Cap default 15 (basic got one row). Installed by copying the Lua file.
- Shortcut ideas documented, not applied (you asked to document them and focus on the GUI).
- Library fix approved ("yes reset"). `scripts/fix-tone-mappers.py`: a dry run on the live library found 243 photos with AgX + filmic, `_DSC9540` with filmic + sigmoid, 4 filmic-only (2 of them switched to filmic by you minutes earlier with the new switch), 2 AgX-only and 2 JPEGs. Only photos with two or more tone mappers are fixed, so your filmic choices stay. darktable applies a one-module style per group (filmic off; for `_DSC9540` also sigmoid off and AgX on), and each module keeps its own parameters. Test on a copy (sidecars off): 244 applied; after: AgX 246, filmic 4, none 2; styles cleaned up; darktable quit cleanly once the test copy's first-run welcome dialog was closed. The real run, plus switching apply_camera_style off, waits for you to close darktable (library.db and data.db backed up first).
- Lightroom names (design decision 6): `en@lightroom` = darktable's `en@truecase` + 15 renames that mean the same everywhere in the 5.8 source (Library / Develop, Dehaze, HSL / color, Color grading, Transform, Lens corrections, Noise reduction, Calibration, Spot removal, Sharpening, Midpoint, Feather). First probe showed no change: the language lives in `darktablerc-common`, so the probe got a `PROBE_RC_COMMON` option. With it: Library | Develop in the top bar and 82/82 panel paths still valid. The basic+ panel now shows its labels in sentence case, so it matches. `apply.py` has a new `names` part; it runs with the library fix when darktable closes.
- "finish the Lightroom-like features": the parked keys are now bound (Ctrl+U = basic+ auto via a new Lua shortcut action, Ctrl+Shift+R = reset that asks first, F6/F7/F8, Ctrl+[ / ], Y). Found that `views/thumbtable/discard history` discards **without** asking, unlike the history modules' buttons, so Ctrl+Shift+R uses those instead. The probe confirmed the Lua and rotate actions exist (darktable's log: triggered, no "not found"). Queued with the library fix.
- 19:23 you closed darktable and the queued run went through. `apply.py --only lightroom,plugins,names` (backup `backup-20261227-192317`), then `fix-tone-mappers.py` (backup `backup-20261227-192318-tonemap` with library.db and data.db). Before: AgX + filmic 242, filmic only 5 (one more of your picks), AgX only 2, filmic + sigmoid 1, none 2. darktable applied 243 and closed by itself. After: **AgX 245, filmic 5, none 2, no photo with two tone mappers**. XMP sidecars were rewritten by darktable (e.g. `_DSC9369.ARW.xmp` 19:23:28). After darktable rewrote shortcutsrc on exit, all new keys were still there (Ctrl+Shift+V / Ctrl+Alt+V paste, Ctrl+U, Ctrl+Shift+R, F6–F8, Ctrl+[ / ], Y), along with `apply_camera_style=FALSE` and `ui_last/gui_language=en@lightroom` (darktablerc-common). No lock files left.
- You confirmed: the basic+ panel shows in the right column, the histogram looks like Lightroom's, and crop works. You couldn't find Preferences: the top panel (logo, view switcher and the toolbar row with ⚙) was collapsed, leaving only the ▾ arrow at the top centre. **Ctrl+,** opens Preferences anyway; it's darktable's default `comma;ctrl=global/preferences`, the same key as Lightroom.

**2026-12-30**
- Built the "lightroom collections" panel (collections as tags, export all to JPG through darktable's export module). Tested in a throwaway darktable: 2 of 3 photos collected, exactly those 2 exported, EXIF kept. Installed with `apply.py --only panel`.
- Built the "lightroom deleted" panel: a Deleted group with restore, and Delete expired after 30 days. It replaces a first idea (moving photos to another drive), dropped as too complex for other users. Tested in a throwaway darktable: of photos aged 31 and 29 days, only the first was deleted.
- Fixed: basic+ showed in the Library too (left column, every slider at 0, which looked like a reset). A script manager restart made the panel visible in whichever view was open, and darktable remembers that per view (`plugins/lighttable/lightroom_basic_plus_visible`). The three panels now only turn on in their own view, and `config/panel.conf` sets that key to FALSE. Test: `tests/probe_basic_plus_view.lua`.
- Renamed Develop to **Edit** (en@lightroom), and added a black & white switch to basic+ (darktable's monochrome module, key V).
- Fixed `apply.py --only lightroom`: it looked for a built-in preset by its lowercase name, which changes with the interface language.
- Lua can't trigger Lua shortcuts (`dt.gui.action` refuses `lua/...` paths), so the earlier probe only proved that Ctrl+U exists. Ctrl+U and V need a real key press to confirm.
- Two test copies of darktable crashed at startup (heap corruption, 0xc0000374). Cause not proven; 12 further starts were fine. basic+ now registers its shortcuts 5 s after start as a precaution.
- Deleting and collecting no longer need a trip to the Library: both panels are also in Edit (left column), and **Delete** moves the open photo to Deleted and opens the next one. Changing tags or views while darktable is still switching photos is avoided by waiting for `darkroom-image-loaded`.
- `dt.gui.libs.collect.filter({})` doesn't clear the current filter in 5.8. Editing with an emptied "Deleted" view, right after a permanent delete, crashed a test copy; the panel now leaves that view and refuses to act in it.
- The startup crash also happened once without any of this repo's panels loaded, so they aren't the cause.

**2026-12-31**
- Set up [Spec Kit](https://github.com/github/spec-kit) 1.5.1 (`.specify/`, `.claude/skills/`), without its git extension, so it never creates branches. The project's rules are in [.specify/memory/constitution.md](.specify/memory/constitution.md).
- Spec and plan for the Lightroom layout: [specs/001-lightroom-layout](specs/001-lightroom-layout/plan.md). It copies the newer Lightroom app, not Classic. Tried in a throwaway darktable, nothing installed yet. Found: a mask on the normal exposure module would limit the photo's base exposure to the mask, so masks need their own copy of the module.
- Built the layout after a review in Lavish (`.lavish/lightroom-layout-plan.html`): panel order and hidden panels (`config/layout.conf`), a "Show all darktable panels" button, one click opens a photo in Edit, actions apply to the clicked photo, Edit panel regrouped into Light to Geometry with a tool row, keys E / D / Ctrl+1 to Ctrl+6. All panel tests pass in a throwaway darktable. Real clicks and key presses still need a person.
- The startup crash of test copies (0xc0000374) also happens with darktable's default settings: 2 of 8 starts. This repo's panels don't cause it.
- 18:59: installed the layout in your darktable (backup `backup-20261231-185914`). Hands-on review page: `.lavish/lightroom-layout-review.html`.
- Review: everything worked except masking ("way too complex compare to lightroom"). Rebuilt it as Brush / Linear / Radial, one Exposure slider, Show mask, Invert and Delete mask; darktable's own mask panel is invisible. Never installed: "far from" Lightroom.
- Masking again, after Lightroom's Masks panel (design page `.lavish/masking-design.html`): Create new mask, a list of masks, Add, Show overlay, Size, Feather and six sliders per mask; the other sections are hidden meanwhile. Subtract is left out (see [docs/basic-plus.md](docs/basic-plus.md)). Fixed an Albums error at startup. 20:25: installed in your darktable (backup `backup-20261231-202559`).
- Crash found: after "Show all darktable panels" and "Hide", opening another photo could close darktable. darktable 5.8 frees the header of its *module order* panel twice (`src/libs/ioporder.c`, `_update`). Our button now leaves that panel hidden. Found with `tests/crash-watch.ps1` (`WATCH=1`). One-click opening was not the cause. Installed in your darktable (backup `backup-20261231-205624`).
- Edit is closer to Lightroom: Crop, Remove and Geometry take over the column and end with Done, darktable's module list and tabs are hidden, names are aligned left, and C, R and Q open the same tools. All layout tests pass. Installed (backup `backup-20261231-213120`).
- Masking: added Color range and Luminance range. Installed (backup `backup-20261231-214908`).
- Masking: darktable's "Color grading" rows are gone from below the panel. B&W sits next to Auto, Reset panel is at the bottom, and the panels are named Add photos, All photos, Remove and Geometry. Installed (backup `backup-20261231-221427`).
- Masking: added Temp, Tint and Hue. B&W is on its own row again. Installed 2026-12-31 22:48.
- Fixed: once you had an album, darktable started on the first album instead of on what you looked at last.
- darktable froze while deleting a mask: it was waiting for a raw file that Google Drive was still downloading. Make the photos folder available offline.

## Progress

Status: ✅ done · 🔄 in progress · ⏳ waiting for you · ☐ not started. Update this list as work moves; record the details in the log above.

### Waiting for you (try in darktable)

- ⏳ New layout: click a photo once in the Library and in Edit's strip; press E, G, D, C and Ctrl+1 to Ctrl+6; try Crop, Remove and Masking.
- ⏳ The Lightroom-style module tabs and quick panel show in darkroom.
- ⏳ Whites and Blacks sliders appear in the quick panel (IDs fixed and applied 14:57).
- ✅ Crop works (confirmed by you).
- ✅ The "lightroom basic+" panel shows in the right column (confirmed by you).
- ⏳ basic+ sliders: move a few in each section, try auto and reset panel. Say which feel too strong or too weak.
- ⏳ "lightroom collections" panel in the Library: create a collection, export all to JPG.
- ⏳ "lightroom deleted" panel in the Library: move, show, restore.
- ⏳ Keys V (black & white) and Ctrl+U (auto) in Edit.
- ⏳ OpenCL is active: Ctrl+, opens Preferences, then check the processing tab for the GPU.
- ✅ The histogram looks like Lightroom's (confirmed by you).

### Next: quick wins

| # | Item | Status | Effort |
|---|---|---|---|
| 1 | Basic+ panel: Exposure starts at 0 (relative to darktable's automatic +0.7 EV, like Contrast/Whites/Blacks) | ✅ installed | done |
| 2 | Basic+ panel: on the right, fold the section opened longest ago once the open rows go over 14, so the module list stays on screen | ✅ installed | done |
| 3 | Double tone mapping fixed: 243 photos → AgX only (242 AgX + filmic, plus `_DSC9540`); your 5 filmic-only photos untouched; camera-style plugin off | ✅ 19:23 | done |
| 4 | Commit the repo | ✅ `5183c88` (yours) and the tone mapper commit | done |
| 5 | Basic+ v2: four more sections: detail, lens corrections, effects, calibration. Reset now returns to Lightroom's neutral | ✅ installed; try it after restarting darktable | done |
| 6 | Mouse copy / paste isn't possible in darktable (see lightroom-interface.md). Instead, Lightroom's keys: Ctrl+Shift+V pastes straight away, and the dialog paste moves to Ctrl+Alt+V | ✅ 19:23 | done |
| 7 | Lightroom names (decision 6): en@lightroom language, Library / Develop, Dehaze, HSL / color, Color grading, Transform… and a sentence-case basic+ panel | ✅ selected 19:23 | done |
| 8 | More Lightroom keys: Ctrl+U Auto, Ctrl+Shift+R Reset (asks first), F6/F7/F8 panels, Ctrl+[ / ] rotate, Y before/after | ✅ 19:23 | done |

### Later

- ⏳ Move photos off `G:\My Drive` (streamed, slow) to a local folder and back them up to Drive. You need to choose the folder first. See [docs/backup-google-drive.md](docs/backup-google-drive.md).
- ☐ Plugin plan phase 0: Hugin panorama; check whether the Sony raws record roll/pitch for auto_straighten.
- ☐ Plugin plan phases 2–3: MCP auto-edit, AI masks. See [docs/plugins-plan.md](docs/plugins-plan.md).
- ⏳ Lavish design review session for the panel: reopen or end it.

### Done

- ✅ darktable 5.8 configured: Lightroom-style module groups, quick panel and shortcuts.
- ✅ Four bundled Lua plugins enabled.
- ✅ GPU fixed: OpenCL on the RX 9060 XT only.
- ✅ Linear RGB histogram.
- ✅ AgX workflow with Whites/Blacks; the quick panel's IDs are fixed.
- ✅ Docs: gaps, controls, plugins plan, GPU, backup.
- ✅ "lightroom basic+" panel v1 built, tested and installed (right column).
- ✅ basic+ v2: detail, lens corrections, effects and calibration sections.
- ✅ basic+ tone mapper switch, and the panel follows outside edits.
- ✅ en@lightroom language built, installed and selected.
- ✅ Library fixed: one tone mapper per photo; camera-style plugin off.
- ✅ Lightroom keys: Ctrl+Shift+V paste, Ctrl+U, Ctrl+Shift+R, F6–F8, Ctrl+[ / ], Y.
