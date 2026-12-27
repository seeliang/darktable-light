# darktable-light

My darktable 5.8 setup on Windows: an interface that feels like Lightroom, and GPU acceleration on an AMD RX 9060 XT. The settings live in `config/`, and `scripts/apply.py` applies them to a fresh install.

| Topic | Doc |
|---|---|
| Lightroom-style panels, shortcuts, plugins | [docs/lightroom-interface.md](docs/lightroom-interface.md) |
| What darktable lacks compared with Lightroom (editing) | [docs/lightroom-gaps.md](docs/lightroom-gaps.md) |
| Plugins to fill those gaps: options and plan | [docs/plugins-plan.md](docs/plugins-plan.md) |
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
```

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
- **Whites and Blacks need AgX.** They don't exist with the default sigmoid tone mapper; AgX has them as white/black relative exposure. Quick-panel IDs for AgX include the section (`agx/exposure range/…`). See [docs/lightroom-gaps.md](docs/lightroom-gaps.md).
- **Two tone mappers can end up on at once.** The first raw's history shows filmic switched on, sigmoid switched off, then sigmoid switched back on (probably by the old sigmoid Contrast slider in the quick panel). The quick panel must only hold widgets of the workflow's own tone mapper. In the library, check with `select operation, enabled from history where imgid=… order by num` (the last entry per module, up to `history_end`, wins).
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
- Assessed how to fill the Lightroom gaps with plugins: Lua scripts, external tools, darktable 5.8's MCP server, or C modules. Wrote [docs/plugins-plan.md](docs/plugins-plan.md). Found that `darktable-mcp.exe` can't run while darktable is open (library lock).

**Open items**
- Confirm, with a photo open in darkroom:
  - the Lightroom-style panel;
  - the Whites and Blacks sliders in the quick panel;
  - OpenCL is active (Preferences → processing);
  - the histogram.
- The first raw (`_DSC9540.ARW`) has **filmic rgb and sigmoid both enabled**, so it's tone-mapped twice. Turn one off, or discard its history to restart it with AgX.
- Decide where the photo folder lives, move the photos there, and set up Google Drive backup.
- Plugin plan, phase 0 (quick wins): Hugin panorama; check whether the Sony raws record roll/pitch for auto_straighten.
