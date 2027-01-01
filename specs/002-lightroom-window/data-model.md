# Data Model: The Lightroom Window

No photo data is stored. Stars, labels and settings are changed only by darktable's own commands.

## Window state

One per view (Library, Edit), saved.

| State | darktable's bars and hidden panels | Our bar |
|---|---|---|
| `lightroom` (default) | hidden | visible |
| `everything` | visible | only "…", which switches back |

- Changed only by "Show all darktable panels". Applied at the start, and whenever the view or the way of showing photos changes. Ctrl+H changes the window too, but isn't saved here.
- What counts as the state of the window now is whether darktable's top bar is visible.
- The filter bar can be opened and closed within `lightroom`.
- If the bar, the layout plugin or the Edit panel doesn't run, darktable's bars are visible, whatever was saved.

## Full screen

Two saved values, because darktable itself saves both parts of it when it closes:

- `full`: where it was switched on, and whether the photo was made large for it. Empty means off.
- `away`: where darktable still has all panels put away from it.

If one of them is set at a start, or when another view opens, that part is undone.

## Page in Edit

`edit`, `crop`, `remove`, `masking`, `perspective` or `more`. Not saved.

- One page at a time. Its icon is highlighted; `perspective` belongs to Geometry and highlights Edit.
- Every page returns to `edit` with its own icon, the Edit icon, Done, another photo, or leaving Edit.

## Bar state

Read from darktable, never stored.

| Field | Values |
|---|---|
| view | grid, compare, detail, edit |
| photo | the first photo the buttons act on, or none. In Compare: the one that was clicked |
| stars, reject, labels | of that photo |
| filter | open or closed; hides photos or not |

## Panel rule (extends the first feature)

`config/layout.conf` has four states. `hidden` used to mean "not in the window", which is now `off`:

| State | Meaning |
|---|---|
| `open`, `folded` | visible, as before |
| `hidden` | in the window, so that its keys work, but folded, and invisible while it is folded and darktable's top bar is hidden. An icon of the strip unfolds it |
| `off` | not in the window. Its keys don't work |
