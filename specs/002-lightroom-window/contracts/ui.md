# UI Contract: The Lightroom Window

## Actions that can get a key

New, next to those of the first feature:

| Action | Result |
|---|---|
| `lua/lightroom grid` | the grid, from Edit, Detail or Compare |
| `lua/lightroom edit` | Edit: back to the sliders. Library: opens the selected photo |
| `lua/lightroom tool crop`, `remove`, `masking`, `perspective` | opens the page; again: back to the sliders |
| `lua/lightroom mask brush`, `linear`, `radial`, `color`, `luminance` | opens Masking if needed and starts a new mask |
| `lua/lightroom overlay` | mask overlay in Masking, otherwise the guides |
| `lua/lightroom info`, `keywords` | opens or closes the panel, in both views |
| `lua/lightroom full screen` | only the photo; again: back |
| `lua/lightroom show all panels` | switches the window state of the open view |

- Outside the views named here an action does nothing and shows no error.
- `lua/lightroom tool geometry` is now called `perspective`.

## Between the plugins

| Plugin | Offers |
|---|---|
| `lib/turns.lua` | `job(f)` runs a job in turn, `nap(ms)` pauses it, `outside(f)` runs something slow without blocking others, `alone(f)` runs a command while no job is busy, `dispatch(f)` starts a job, `callback(f)` is for buttons and events, `view(new)` asks for the open view or opens another one. When darktable closes, it lets the jobs finish and ends the others |
| `lib/window.lua` | `view()`, `mode()`, `path()`, `setting(key, type)`, `show(panel, on)`, `open("grid"\|"compare"\|"detail")`, `change(f)` for commands that flip something, `put_away()`, `plugin(name)` |
| `lib/photos.lua` | `chosen()`: the photos darktable's commands act on; `open()`: the photo open in Edit, or nil; `show(photo)`: opens another one there |
| `lib/icon.lua` | a function: an icon button, with `show(picture, lit)` |
| `layout.lua` | `toggle()`, `showing_all()`, `apply()`, `full()` |
| `guard.lua` | `broken()`: the name of the first plugin that doesn't run |
| every plugin | `alive`, true while it runs |

A plugin finds another one through `package.loaded`, and works without it.

## Files and settings

| Item | Contract |
|---|---|
| `config/hide-darktable.css` | one block in the user's `user.css`, between its first and last line; other rules stay |
| `config/theme.conf` | written to `darktablerc-common` |
| `scripts/apply.py --only layout,panel,lightroom` | installs this feature; backs up first; safe to run twice |
| `scripts/apply.py --undo` | also removes the icons, `lib`, the bar and the guard |

## Failure

- A missing or broken file stops only its own plugin. The guard shows darktable's bars within 15 seconds.
- A command that darktable refuses shows nothing and changes nothing.
