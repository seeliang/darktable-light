# darktable-light

My darktable 5.8 setup on Windows: an interface that feels like Lightroom, and GPU acceleration on an AMD RX 9060 XT. The settings live in `config/`, and `scripts/apply.py` applies them to a fresh install.

| Topic | Doc |
|---|---|
| Lightroom-style panels, shortcuts, plugins | [docs/lightroom-interface.md](docs/lightroom-interface.md) |
| What darktable lacks compared with Lightroom (editing) | [docs/lightroom-gaps.md](docs/lightroom-gaps.md) |
| Every Lightroom slider and where it is in darktable | [docs/lightroom-controls.md](docs/lightroom-controls.md) |
| Plugins to fill those gaps: options and plan | [docs/plugins-plan.md](docs/plugins-plan.md) |
| "lightroom basic+" panel: Basic, Tone Curve, HSL, Color Grading in one place | [docs/basic-plus.md](docs/basic-plus.md) |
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

Parts: `lightroom` (module groups, quick panel, shortcuts), `plugins` (four bundled Lua scripts), `panel` (lightroom basic+), `gpu` (OpenCL on the RX 9060 XT).

The script:

- refuses to run while darktable's lock files exist;
- backs up `darktablerc`, `shortcutsrc` and `data.db` to `backup-<timestamp>/` inside the config folder;
- is safe to run again.

## Undo

Close darktable, then copy the three files from a `backup-*` folder back into the config folder.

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
- You confirmed: the basic+ panel shows in the right column, the histogram looks like Lightroom's, and crop works. You couldn't find Preferences: the top panel (logo, view switcher and the toolbar row with ⚙) was collapsed, leaving only the ▾ arrow at the top centre. **Ctrl+,** opens Preferences anyway; it's darktable's default `comma;ctrl=global/preferences`, the same key as Lightroom.

## Progress

Status: ✅ done · 🔄 in progress · ⏳ waiting for you · ☐ not started. Update this list as work moves; record the details in the log above.

### Waiting for you (try in darktable)

- ⏳ The Lightroom-style module tabs and quick panel show in darkroom.
- ⏳ Whites and Blacks sliders appear in the quick panel (IDs fixed and applied 14:57).
- ✅ Crop works (confirmed by you).
- ✅ The "lightroom basic+" panel shows in the right column (confirmed by you).
- ⏳ basic+ sliders: move a few in each section, try auto and reset panel. Say which feel too strong or too weak.
- ⏳ OpenCL is active: Ctrl+, opens Preferences, then check the processing tab for the GPU.
- ✅ The histogram looks like Lightroom's (confirmed by you).

### Next: quick wins

| # | Item | Status | Effort |
|---|---|---|---|
| 1 | Basic+ panel: Exposure starts at 0 (relative to darktable's automatic +0.7 EV, like Contrast/Whites/Blacks) | ✅ installed | done |
| 2 | Basic+ panel: on the right, fold the section opened longest ago once the open rows go over 14, so the module list stays on screen | ✅ installed | done |
| 3 | Double tone mapping: 249 of 252 photos have AgX **and** filmic on (the apply_camera_style plugin's Sony style adds filmic); `_DSC9540` has filmic + sigmoid. basic+ now has a tone mapper switch to fix any photo in one click. Still to decide: switch all photos to AgX only and turn the plugin off | ⏳ your call | ~15 min |
| 4 | Commit the repo | ✅ `5183c88` (yours) and the tone mapper commit | done |
| 5 | Basic+ v2: four more sections: detail, lens corrections, effects, calibration. Reset now returns to Lightroom's neutral | ✅ installed; try it after restarting darktable | done |
| 6 | Mouse copy / paste isn't possible in darktable (see lightroom-interface.md). Instead, Lightroom's keys: Ctrl+Shift+V pastes straight away, and the dialog paste moves to Ctrl+Alt+V | 🔄 applies when you next close darktable | done |

### Later

- ☐ More Lightroom keys (Ctrl+U auto, Ctrl+Shift+R reset, F7/F8 panels, Ctrl+[ ] rotate, Y before/after): documented in [docs/lightroom-interface.md](docs/lightroom-interface.md), not applied. You're focusing on the GUI first.
- ⏳ Move photos off `G:\My Drive` (streamed, slow) to a local folder and back them up to Drive. You need to choose the folder first. See [docs/backup-google-drive.md](docs/backup-google-drive.md).
- ☐ Rename darktable's own labels to Lightroom names with a custom English language file (design decision 6, undecided).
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
