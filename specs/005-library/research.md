# Research: The Library

Read in the source of darktable 5.8.0, or tried in a test copy.

### R1 - Filters
- `dt.gui.libs.collect.filter({ rules })` sets what the grid shows, and without rules it answers with the ones in use. So the panel can mark the open entry, also after a restart or a choice in darktable's own panel.
- `IMPORT_TIMESTAMP` and `CHANGE_TIMESTAMP` take `>=2026:12:03`. Tried.
- darktable shows a list of values for the **last** rule only. The rule that hides deleted photos has to come first, or By Date would show a list of tags.
- "Not" works for the first rule too: darktable puts `1=1 AND NOT` in front of it.
- Searching everything at once (`TEXTSEARCH`) isn't among the rules a plugin can use. Titles and captions can't be asked for either: to a plugin all of them have the same name. darktable's own search box in the Filter bar does all of it, so **Ctrl+F** opens that bar. A plugin can't put the cursor in the box.
- A new darktable 5.8 doesn't show that search box: [its default settings number the filters one too low](../../docs/darktable-notes.md). The installer corrects the two numbers, unless somebody has arranged the bar.

### R2 - The list
- A plugin's button can have its text at the left and a name, and the style file can color it by that name. That's how the open entry is marked.
- Rows can be added and hidden later, but not removed. So rows are kept and used again.
- darktable forgets a button's alignment with every new text, so it's set again each time.
- darktable calls the panel's "opened" function while the plugin is still loading. Filling the list twice at once adds a row twice, which darktable refuses, and then the plugin doesn't load. It only shows with albums in the library.

### R3 - Showing darktable's list
- `.expanded` opens and folds a panel. Reading it only says whether the panel *can* be opened; the setting `plugins/lighttable/collect/expanded` has the real answer. `.visible` would build all panels again and empty Edit's undo list, so it isn't used.
- A panel with `hidden` in `layout.conf` is invisible while it's folded. So By Date and Folders make the list appear, and the other entries make it go away.
