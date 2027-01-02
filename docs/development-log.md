# Development log

How this project was made, on one computer: its setup, what was tried and what is still open. "You" is the project owner. To install and use it, see the [README](../README.md).

## The computer

- Windows 11. darktable 5.8.0 is installed at `I:\darktable`.
- Ryzen 7 5800X, 32 GB RAM.
- RX 9060 XT 16 GB, used by darktable. RX 6600 XT 8 GB, which drives the 4K display.
- Google Drive for desktop, mounted as `G:`.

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
- Wrote [docs/lightroom-gaps.md](lightroom-gaps.md), a panel-by-panel list of what darktable lacks compared with Lightroom.
- Switched the workflow to AgX and added Whites, Blacks and auto tune levels to the quick panel. Sigmoid's contrast was replaced by AgX's.
- The first raw's history confirms the Lightroom-style quick panel is used (contrast & texture, haze removal, lens, rotation). It also has filmic and sigmoid both on.
- Crop applies only when the crop module loses focus. Added Enter (`iop/crop;focus;off`) as an apply-crop key; still being tested.
- Mapped every Lightroom Develop slider to darktable in [docs/lightroom-controls.md](lightroom-controls.md). Most exist inside modules under other names; about 9 have no equivalent and can't be added by a plugin.
- Assessed how to fill the Lightroom gaps with plugins: Lua scripts, external tools, darktable 5.8's MCP server, or C modules. Wrote [docs/plugins-plan.md](plugins-plan.md). Found that `darktable-mcp.exe` can't run while darktable is open (library lock).
- Built the "lightroom basic+" Lua panel (v1: basic, tone curve, HSL, color grading, auto, reset) after a design review in Lavish. Its paths and behaviour were checked against darktable 5.8.0's source and in a throwaway darktable instance (`tests/run-probe.sh`): 59/59 action paths valid, all 8 push tests correct, and the panel in the right column. See [docs/basic-plus.md](basic-plus.md).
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
- Set up [Spec Kit](https://github.com/github/spec-kit) 1.5.1 (`.specify/`, `.claude/skills/`), without its git extension, so it never creates branches. The project's rules are in [.specify/memory/constitution.md](../.specify/memory/constitution.md).
- Spec and plan for the Lightroom layout: [specs/001-lightroom-layout](../specs/001-lightroom-layout/plan.md). It copies the newer Lightroom app, not Classic. Tried in a throwaway darktable, nothing installed yet. Found: a mask on the normal exposure module would limit the photo's base exposure to the mask, so masks need their own copy of the module.
- Built the layout after a review in Lavish (`.lavish/lightroom-layout-plan.html`): panel order and hidden panels (`config/layout.conf`), a "Show all darktable panels" button, one click opens a photo in Edit, actions apply to the clicked photo, Edit panel regrouped into Light to Geometry with a tool row, keys E / D / Ctrl+1 to Ctrl+6. All panel tests pass in a throwaway darktable. Real clicks and key presses still need a person.
- The startup crash of test copies (0xc0000374) also happens with darktable's default settings: 2 of 8 starts. This repo's panels don't cause it.
- 18:59: installed the layout in your darktable (backup `backup-20261231-185914`). Hands-on review page: `.lavish/lightroom-layout-review.html`.
- Review: everything worked except masking ("way too complex compare to lightroom"). Rebuilt it as Brush / Linear / Radial, one Exposure slider, Show mask, Invert and Delete mask; darktable's own mask panel is invisible. Never installed: "far from" Lightroom.
- Masking again, after Lightroom's Masks panel (design page `.lavish/masking-design.html`): Create new mask, a list of masks, Add, Show overlay, Size, Feather and six sliders per mask; the other sections are hidden meanwhile. Subtract is left out (see [docs/basic-plus.md](basic-plus.md)). Fixed an Albums error at startup. 20:25: installed in your darktable (backup `backup-20261231-202559`).
- Crash found: after "Show all darktable panels" and "Hide", opening another photo could close darktable. darktable 5.8 frees the header of its *module order* panel twice (`src/libs/ioporder.c`, `_update`). Our button now leaves that panel hidden. Found with `tests/crash-watch.ps1` (`WATCH=1`). One-click opening was not the cause. Installed in your darktable (backup `backup-20261231-205624`).
- Edit is closer to Lightroom: Crop, Remove and Geometry take over the column and end with Done, darktable's module list and tabs are hidden, names are aligned left, and C, R and Q open the same tools. All layout tests pass. Installed (backup `backup-20261231-213120`).
- Masking: added Color range and Luminance range. Installed (backup `backup-20261231-214908`).
- Masking: darktable's "Color grading" rows are gone from below the panel. B&W sits next to Auto, Reset panel is at the bottom, and the panels are named Add photos, All photos, Remove and Geometry. Installed (backup `backup-20261231-221427`).
- Masking: added Temp, Tint and Hue. B&W is on its own row again. Installed 2026-12-31 22:48.
- Fixed: once you had an album, darktable started on the first album instead of on what you looked at last.
- darktable froze while deleting a mask: it was waiting for a raw file that Google Drive was still downloading. Make the photos folder available offline.

**2027-01-01**
- Checked Subtract and more sliders per mask in darktable's source: a plugin can't do them well (research.md, R15).
- Made it installable by others: `install.cmd`, `undo.cmd`, a README for new users. Tested on brand-new settings with `tests/run-install-test.sh`, and on a copy of the owner's. The repo's own notes moved here and to [darktable-notes.md](darktable-notes.md).
- The first start of darktable 5.8 shows a welcome screen, which has to be finished before installing.
- License: GPL-3.0 or later. A downloaded ZIP gets Windows' mark, and the extracted `install.cmd` then shows "Open File - Security Warning" (Run / Cancel). Unblocking the ZIP before extracting prevents it (both tested). Only a paid code-signing certificate would show a publisher.
- 06:30: installed in your darktable (backup `backup-20270101-063018`).
- Auto now measures the photo (a 240-pixel export) and sets six Light sliders instead of two. Tuned on 5 raws and tested on a JPG. Changes meant for one photo could have landed on the next one if you switched while it ran, so it stops as soon as another photo is asked for: 11 switches, none changed.
- A darktable test copy crashed once at startup (0xc0000005), before the test began; the later starts were fine. Same kind as the startup crash above.
- darktable itself sometimes tags a photo as changed when it's only opened, also with our panel stopped.
- Edit's strip no longer moves the opened photo to the middle.
- 06:53: installed in your darktable (backup `backup-20270101-065344`).
- Listed every layout element and feature of the newer Lightroom app (10.1) with a plan in 7 steps: [lightroom-roadmap.md](lightroom-roadmap.md). Remove and clean-up come last, as you asked. Nothing was built or installed for it.
- Tried the uncertain parts in a separate darktable. **Work from a plugin:** dark compact look, icon strip at the right edge, own bars at the top and below the photo, hiding darktable's bars and bringing them back, Upright, Aspect, Crop, white balance, Glow, presets in Edit, version names, date filters, sort order, thumbnail size, second window, healing, an AI model that removes an object. **Didn't at first:** names and stars on Edit's strip, and darktable's copy and paste from a plugin in Edit (both work in step 1). **Don't:** the object-removing model on the AMD card.
- Corrected: Lightroom 10 does have Color Calibration, icons at the side are possible, and darktable's AI does start on an AMD card.
- One of these test copies crashed at startup again, before any plugin had loaded.
- You chose icons at the right edge, dark colors, Lightroom's keys, and Color Calibration folded at the bottom (step 2).
- Built step 1, the Lightroom window: [specification](../specs/002-lightroom-window/spec.md), [findings](../specs/002-lightroom-window/research.md). Dark and compact, icons at the right edge, buttons under the photos, "…", names and stars under the photos, Lightroom's keys. The *Layout* panel is gone.
- darktable froze when a plugin set stars while another job of ours was busy. Our jobs now take turns: 60 rounds and 46 quick presses without a freeze.
- Ctrl+A, Ctrl+C and Ctrl+V did nothing in the Library since the first layout, because a hidden panel's keys stop working. Hidden panels now stay in the window, folded and invisible.
- If one of our plugins is missing or broken, darktable's own bars come back by themselves.
- Crash found and fixed: opening a photo and pressing G about two seconds later could close darktable. Our Edit panel asked darktable about a photo that wasn't open any more. The version installed at 06:53 has this, too. Edits aren't lost: darktable saves them when Edit closes.
- G opens the grid from Detail and Compare too, like in Lightroom. darktable's own key did nothing there.
- Tested with the room a common laptop has (1920 × 1080 at 150 %): everything fits with one section open at a time. On such low screens the installer now also makes the histogram a little lower, so that the buttons of Masking stay on the screen.
- Large photos have no frame any more. In Compare only the photo you clicked has one.
- With the Edit panel on the left (an option), Masking no longer starts far down the column.
- One test copy crashed at 21:39, in the second in which Windows replaced the graphics driver: for a moment there was no monitor. Close darktable before a driver update.

**2027-01-02**
- The Lightroom window (step 1 of the plan) is done: built, tested and installed. Every change goes to `main` as a small commit of its own, because the cause of a bug is easier to find then.
- All tests now use one script (`tests/win/bench.sh`) with a separate darktable, and most of them drawn photos. It also reports errors of our plugins from darktable's log.
- Crash found and fixed: closing darktable while a new mask was still waiting for its shape crashed it now and then. The edits were kept, but the settings of that session were lost.
- Built step 2, Sliders and Crop ([specification](../specs/003-sliders-and-crop/spec.md)): White balance preset row and eyedropper (`W`), Temp/Tint color tracks, dedicated Crop page (aspect ratios, flip orientation, Straighten, rotate/flip 90°/H/V, Reset, Done), Geometry Upright (`Auto`, `Level`, `Vertical`, `Full`, `Guided` on `Shift+G`), `Aspect` & `Constrain crop`, Auto with Vibrance & Saturation, and Color Calibration folded at the bottom.
- Built step 3, Presets and versions ([specification](../specs/004-presets-and-versions/spec.md)): Presets page (`Shift+P`) with import-preset option, Versions page (`Shift+V`, `Ctrl+Shift+S`) with named duplicates, Favorites page, and `Copy…` selective-copy button in the bar.
- Fixes after steps 2 and 3: a preset cropped the next photo and counted edits twice; the sliders in Favorites and Straighten did nothing; versions and crop shapes; Upright; **Copy…** in Edit could freeze darktable; the white balances Flash and Fluorescent.
- Started step 4, the Library ([specification](../specs/005-library/spec.md)): one Photos panel with recent photos, dates, folders and albums as a list; the target album (**T**); the pick flag (**Z**, **U**); Info and Keywords as pages in Edit; **Ctrl+F** for the search box; a button for stacks.
- A bug only a library with albums shows: darktable calls a panel's "opened" function while the plugin is still loading. Two fillings of the same list at once added a row twice, darktable refused, and the panel didn't load. Now there is one at a time.
- **Ctrl+F** showed a Filter bar without a search box. It's darktable 5.8's own mistake: [two numbers in its default settings are one too low](darktable-notes.md). The installer corrects them if nobody has changed the bar, and the bar is more compact now, so that it fits on a 1920-wide screen at 150 %.
- Step 4 is installed: Photos panel, pick flag, search, Info, Keywords, stacks. Checked first with a copy of the owner's settings. Found on the way: JPGs carry the names of a photo's albums as keywords, [and how to leave them out](collections-export.md).
- Step 6 ([specification](../specs/006-extras/spec.md)): Glow, Defringe and Amount for masks; a graph for the curve; tones and colors changed directly on the photo; Point Color; HDR merge on **Ctrl+H**. darktable's own top bar moved to **F9**.
- A copy saved by the other program kept its old picture in the grid: a plugin can only make darktable forget the small pictures, and it makes new ones from the big one it still has. So the copy is taken out of the library and added again, with its stars, labels, albums and stack.
- First part of step 7 ([specification](../specs/007-remove/spec.md)): an own **Remove** page with Heal and Clone. Also **Back** and **Forward** in the Photos panel.
- A stricter test found that just opening the Remove page already counted as an edit: darktable switches its module on for the brush. Now that step is taken back when nothing was removed. The first version of this froze darktable at times, because undo lets other events run in the middle. It now waits for its turn like the stars and labels do.
- Exposure of a JPG was off by 0.7 when the photo was opened again. darktable starts raws at +0.7 EV and JPGs at 0, and the panel used 0.7 for both.
- Trial for step 5 ([research](../specs/008-select-subject/research.md)): a mask from a file works, also after cropping. An AI model is still missing.
- Found with a copy of the owner's settings, where the Library was last left in Compare: stars in Edit went to the photo clicked in Compare, and **E** did nothing without a click. Now Edit opens from the grid.
- Counted the crash at the start again, with a copy of the owner's settings: 10 of 54 starts stopped (0xc0000374), always before the first line of any plugin. Without plugins 4 of 18, with this version 4 of 18, with the one before 2 of 18. It's darktable 5.8.0 itself. Nothing is lost; start it again. (Found later the same day: it comes from starting darktable with a folder of photos, see below.)
- The owner asked for Lightroom's reset under the mouse ([specification](../specs/009-reset-and-eye/spec.md)): a slider's name lights up with an arrow, and a section's name shows one. darktable doesn't tell a plugin where the mouse is, so an invisible button lies over the name and the style file lights it up. Then the **eye** for each section, which hides its edits and brings them back.
- **Paste** leaves each photo its own crop, straightening and perspective; the owner wants it like Lightroom. darktable takes the crop along and can't leave it out without asking. So darktable pastes, and then each photo gets its own crop back. Pasting in Edit could also freeze darktable, like stars and undo: now it waits for its turn.
- **Panorama** on **Ctrl+M**, and in the "…" menu of the Library. The free program Hugin does the work, without opening its window; three drawn photos took 6 seconds. **Edit in** another program, built the same day, is out again: the owner decided that other programs are out of scope. Subject and Sky with one click, and removing with AI, are put off.
- Found by a test that failed now and then: the shape of a second mask could go to the first one. The panel finds the masks by giving one after the other the focus, and its refresh did that in the middle of making a new one. Without a pause between "new mask" and the shape, 2 of 6 went wrong. Now only one job works on the masks at a time.
- **Why test copies crash at the start**: they are started with a folder of photos, and darktable imports it in the background while it still builds its window. Counted in turn with a copy of the owner's settings: 8 of 37 starts with a folder crashed or hung, 0 of 36 without one. So a normal start isn't affected, as far as that can be counted. The import makes darktable's own list of recent collections change its buttons at the same moment; one of 16 crash files caught both. The fix that is proposed to darktable ([#22146](https://github.com/darktable-org/darktable/pull/22146)) is in no version yet, also not in the test build of 2027-01-02. Details: [research R14](../specs/002-lightroom-window/research.md).
- The owner: "the reset is blocking the slide". True: the invisible button over a slider's name reached down to its line. A low value couldn't be dragged, and a click there, or a short drag from the name, set the slider back. And in Lightroom the name itself turns into the word "Reset". Now it does here too, and the button ends above the slider's handle.

## Progress

Status: ✅ done · 🔄 in progress · ⏳ waiting for you · ☐ not started. Update this list as work moves; record the details in the log above.

### Waiting for you (try in darktable)

- ⏳ The Lightroom window, for a day of normal use: the icons at the right edge, the buttons under the photos, "…". The keys with Ctrl, Shift and Alt, because a test can't press those: Shift+A, Shift+C, Shift+I, Shift+E, Alt+C, Ctrl+A, Ctrl+C, Ctrl+V, Ctrl+R, Ctrl+1 to 5, Ctrl+7, Ctrl+Alt+F, Ctrl+F, Ctrl+K, Ctrl+H, Ctrl+M.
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

- ⏳ Move photos off `G:\My Drive` (streamed, slow) to a local folder and back them up to Drive. You need to choose the folder first. See [docs/backup-google-drive.md](backup-google-drive.md).
- ☐ Plugin plan phase 0: check whether the Sony raws record roll/pitch for auto_straighten.
- ☐ Everything that is missing compared with Lightroom, in 7 steps: [lightroom-roadmap.md](lightroom-roadmap.md). Steps 1 to 4 and 6 are built, and the Remove page of step 7. Put off: Subject and Sky with one click (step 5) and removing with AI (step 7). Both need an AI model.
- ☐ MCP auto-edit. See [docs/plugins-plan.md](plugins-plan.md).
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
