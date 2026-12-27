# darktable-light

My darktable 5.8 setup on Windows: an interface that feels like Lightroom, and GPU acceleration on an AMD RX 9060 XT. The settings live in `config/`, and `scripts/apply.py` applies them to a fresh install.

| Topic | Doc |
|---|---|
| Lightroom-style panels, shortcuts, plugins | [docs/lightroom-interface.md](docs/lightroom-interface.md) |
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

## Log

**2026-12-27**
- Installed darktable 5.8.0.
- Added the Lightroom-style module groups and shortcuts.
- Enabled four Lua plugins: auto_snapshot, apply_camera_style, OpenInExplorer and ext_editor.
- Found why the GPU wasn't used: darktable disables AMD OpenCL by default.
- Tested the RX 9060 XT-only setup with `darktable-cltest`.

**Open items**
- Confirm the Lightroom-style panel in the darkroom view. It needs an imported photo; the library was still empty.
- Confirm OpenCL is active in Preferences → processing after darktable restarts.
- Decide where the photo folder lives and set up Google Drive backup.
