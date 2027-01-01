# Notes on darktable 5.8

Things worth knowing when changing this project.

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

## Findings

Things that were not obvious and cost time:

- **Config files are rewritten on exit.** darktable rewrites `darktablerc` and `shortcutsrc` when it exits, so change them only while it's closed.
- **The Lightroom-style panel only shows in darkroom.** With an empty library you only see the lighttable, so the setup looked as if it hadn't been applied.
- **AMD GPUs are off by default.** darktable ships with `clplatform_amdacceleratedparallelprocessing=false`. With two AMD driver versions installed, the platform also appears twice. See [docs/gpu-amd.md](gpu-amd.md).
- **`darktable-cltest` hangs if run naively.** While darktable is open it needs `--configdir <temp> --library :memory:`, and it never exits by itself, so wrap it in `timeout`.
- **Slow or delayed preview.** Two causes:
  - the running darktable had been started before the GPU fix, so it was processing on the CPU;
  - the photo was opened from `G:\My Drive`, which Google Drive streams on demand.

  Restart darktable after changing GPU settings, and keep photos on a local disk.
- **The scope defaults to a waveform** (`plugins/darkroom/histogram/mode=waveform`) on a log scale, not a Lightroom-style histogram.
- **Removed shortcuts come back.** darktable re-adds a default shortcut that's simply deleted from `shortcutsrc`. It has to be written as `key=disabled;action`.
- **Whites and Blacks need AgX.** They don't exist with the default sigmoid tone mapper; AgX has them as white/black relative exposure. Their IDs have **no** section: `agx/white relative exposure`. Only the auto-tune picker is in `agx/exposure range/…`. The first version used the wrong IDs, so the two sliders never appeared in the quick panel. A slider's ID only has a section where the module's code declares one; read it from darktable's source or with `tests/run-probe.sh`. See [docs/lightroom-gaps.md](lightroom-gaps.md).
- **Two tone mappers can end up on at once.** The first raw's history shows filmic switched on, sigmoid switched off, then sigmoid switched back on (probably by the old sigmoid Contrast slider in the quick panel). The quick panel must only hold widgets of the workflow's own tone mapper. In the library, check with `select operation, enabled from history where imgid=… order by num` (the last entry per module, up to `history_end`, wins).
- **Lua sliders don't report changes.** In darktable 5.8 only Lua buttons, combo boxes, check buttons, entries and file choosers have callbacks. The basic+ panel therefore polls its open section about 6 times a second. See [docs/basic-plus.md](basic-plus.md#findings).
- **Lua panels can't go in the right column's middle slot.** darktable moves any plugin placed there over to the left in darkroom (`dt_lib_get_container`), which is why every Lua plugin sits on the left. The right column's top slot works: the basic+ panel sits under the histogram and module tabs.
- **Preferences "missing".** The ⚙ is in the toolbar row of the top panel. When the top panel is collapsed (only a ▾ arrow at the top centre), it's hidden. Use **Ctrl+,** or click the arrow.
- **AI denoise/upscale will probably run on the CPU.** darktable 5.8's GPU runtime list for its AI features (`share/darktable/ort_gpu.json`) covers NVIDIA and Intel on Windows, not AMD.
- **Two config files.** darktable 5.8 keeps some settings in `darktablerc-common` (interface language, theme, font size); a key there overrides the same key in `darktablerc`.
- **Double tone mapping from camera styles.** darktable's bundled camera styles switch filmic on but predate AgX, so the apply_camera_style plugin plus the AgX workflow tone-mapped photos twice. The plugin is now off.
- **Lua's history-changed event only fires when leaving a photo.** Use `pixelpipe-processing-complete` to follow edits.
- **darktable translates Lua widget labels** that match its own strings, so a Lua panel follows the interface language for those words.

## What a plugin should leave alone

Found while building the [Lightroom window](../specs/002-lightroom-window/research.md), in darktable's source and with test copies. darktable runs every plugin job beside its window, and some of its commands aren't made for that.

| Don't use | What happens | Instead |
|---|---|---|
| stars, color labels, undo, and everything with a progress bar, while another job uses the window | darktable freezes for good | one job at a time: [lib/turns.lua](../lua/lightroom/lib/turns.lua) |
| waiting in an event handler | the events after it wait too | start a job |
| `dt.gui.action_images` several times a second | darktable frees the list while its window may be reading it. No crash seen | [lib/photos.lua](../lua/lightroom/lib/photos.lua) |
| `display_image()` to ask which photo is open | right after Edit was closed it answers with a photo number 0, and any question about that one, even its name, crashes darktable. It also saves the edits | `photos.open()` in [lib/photos.lua](../lua/lightroom/lib/photos.lua) |
| asking whether Edit is open, and then doing something there | keys go first, so Edit can be closed between two lines of a plugin | ask and do it in one step in the window's thread, as in lib/photos.lua |
| any call to the window while darktable closes | `dt.gui.current_view()` and `dt.gui.panel_visible()` crash it, because there is no open view any more. Others run in the plugin's own thread then, and if one is under way when darktable leaves Edit, it never leaves it. Either way the settings of the session are lost; the edits weren't in our test | the event `"exit"` comes just before, and darktable waits for it: let the plugin's jobs finish there ([lib/turns.lua](../lua/lightroom/lib/turns.lua), at its end) |
| `.visible = true` for a panel that is visible already | darktable takes every panel apart and builds it again, 0.1 to 0.15 seconds each time | look first |
| registering a key while darktable starts | a crash now and then | 5 seconds later |

## More about the window

- **The X of the window only closes one large photo in the Library**, and goes back to the grid. The second click closes darktable.
- **Every panel a plugin adds costs 0.1 to 0.15 seconds of the start**, because darktable builds all panels again each time.
- **A new mask only has whole percents as its size** while you draw it.
- **darktable's mask panel takes room in the left column** while a mask is being edited, also when the style file makes it invisible. So our panel, if it is on the left, comes before it.
