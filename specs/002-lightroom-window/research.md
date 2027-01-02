# Research: The Lightroom Window

Tried on 2027-01-01 in a throwaway darktable 5.8.0 (own settings, drawn photos), or read in the 5.8.0 source. Each item says which.

## R1. Hiding darktable's bars

- **Decision**: hide whole areas by setting (`<view>/ui/<mode>/header_visible`, `toolbar_top_visible`, `panels_collapse_controls`). The area under the photo stays; there a style file makes darktable's buttons invisible and zero pixels high.
- **Rationale**: tested in both views, from the first second. The buttons are still in the window, so their keys and commands work.
- **Alternatives**: hiding the buttons one by one. They come back at every start in the Library, and the keys for stars, labels and guides stop working (tested).
- **Limits**: the settings exist per view, and in the Library per way of showing photos (grid, compare, detail...), so all of them are written.

## R2. One switch between our bars and darktable's

- **Decision**: the style file looks at darktable's top bar. Hidden: darktable's buttons are invisible. Visible: ours are, except "…". So showing or hiding the top bar switches everything.
- **Rationale**: tested in both views. It also works without any plugin: Ctrl+H, darktable's own key, brings everything back.
- **While everything is shown**, "…" is the only button of ours left in the Library, and it switches straight back: there is no room for a menu beside darktable's own buttons.

## R3. Our bar

- **Decision**: up to four small plugin panels in the area under the photo: left, center, right, and "…" for the Library.
- **Rationale**: tested, also right after the start and in a window 1366 x 768. Registering them took 0.4 seconds.
- **Limits**: darktable's thumbnail number keeps 16 pixels of height, which a negative margin takes away (tested). Nothing can be put below the filmstrip.

## R4. Buttons that freeze darktable

- **Finding**: tested. A command for stars or labels lets the window handle other events before it is done. If another plugin job is waiting for the window at that moment, darktable waits for itself forever. The first round froze.
- **Decision**: all jobs take turns. A command of the bar waits until no job is busy, runs alone, and lets the others continue.
- **Rationale**: tested, 60 rounds of star and label next to 600 reads of a slider.
- **Alternatives**: setting `image.rating` directly doesn't freeze, but can't be undone.
- **Also**: `contrib/auto_snapshot`, which `\` needs, runs just after a photo opens. The bar waits 0.3 seconds after that.
- **Order**: every press reads the stars and sets them within one turn, so 23 quick presses end with the right number (tested; before, two presses could read the same old number).
- **Limit**: a plugin from somewhere else whose job talks to the window at the wrong moment can still freeze darktable. That is darktable's own fault.

## R5. Which photo a button acts on

- **Decision**: the bar shows and changes `dt.gui.action_images`, the list darktable's own keys use.
- **Rationale**: read in the source, with the setting from the first feature that ignores the mouse: the selection in the grid, the enlarged photo in Detail, the clicked photo in Compare, the open photo in Edit. Tested with real clicks.
- **Compare**: darktable acts on no photo until one is clicked, and hardly marks that one. The style file puts a light frame around it, and takes away the frames darktable draws around all other large photos, also in Detail. A button pressed before says "click on one of the photos first".
- **Finding**: read in the source: darktable makes this list in the plugin's thread and frees the old one, which its window may be using. The bar asks three times a second, so it asks in the window's thread instead (`lib/photos.lua`). darktable offers no way to run a function there, but the setter `entry.completion` asks a table for its length, and the table can answer with a function. 15,000 such questions in 25 seconds: no error. The unsafe way didn't crash in 33,000 either, so this is a precaution.

## R6. Keys that the first feature switched off

- **Finding**: tested. Hiding the panels `select` and `copy_history` switched off Ctrl+A, Ctrl+I, Ctrl+C, Ctrl+V and more in the Library. A panel that isn't in the window has no keys.
- **Finding**: tested. Showing or hiding a panel from a plugin opens the view again, which empties the undo list. Folding it doesn't.
- **Decision**: every hidden panel stays in the window, folded, and the style file makes it invisible while it is folded. "Show all darktable panels" shows them, and no undo step is lost.
- **Rationale**: tested: select all, copy, paste onto two photos; an edit, then the panels shown and hidden, then undo.
- **The key G**: darktable's command only changes to the Library, so in Detail and Compare G did nothing. It now runs the same code as the Grid button (`window.open`), which works from every view.
- **Exceptions**: three panels can't be folded or must not be touched: the navigation preview has its own command, the module list's tabs are made invisible, and `ioporder` stays out (showing it can crash darktable).

## R7. The "…" menu

- **Decision**: a page of buttons beside the strip in Edit, and buttons that replace the right part of the bar in the Library.
- **Alternatives**: one of darktable's lists as a pop-up menu. It opened at the mouse pointer (tested), but turning the mouse wheel over it runs the entries one after the other, and one of them resets all sliders.

## R8. Sort order

- **Decision**: the button opens darktable's own list of sort orders. Tested. Turning the wheel there only changes the order.

## R9. Panels that open with an icon

- **Decision**: Versions, Keywords, Info and History are folded and invisible in Edit (R6). Their icon unfolds them at the top of the left column, and folds the others. Tested, undo included.

## R10. Full screen photo

- **Decision**: one command hides all panels and fills the screen; in the Library it opens the large view first. Tested in both views, there and back.
- **Finding**: darktable saves both states when it closes, so the next start has to undo them. The size of the window is saved in the same moment: after closing in full screen, the next window isn't maximized any more (darktable does this with its own key too).
- **Finding**: darktable's command flips the state. Two jobs that both looked first and then flipped left the panels put away, once in three runs. Since then such jobs run one after the other, and six runs passed.

## R11. Colors and size

- **Decision**: darktable's theme `darktable-elegant-darker` with its compact option, and a few colors on top. Tested: sliders went from 31 to 21 pixels, and the area around the photo is nearly black.

## R12. Bringing the bars back

- **Decision**: a script of its own that needs no other file. It looks every few seconds whether the three others run, and shows darktable's top bars if one doesn't.
- **Rationale**: tested with the bar, the layout plugin, the Edit panel and the shared file broken or missing, and with a plugin switched off while darktable runs: the bars were there within 6 seconds of the plugins' start, in both views.

## R13. Edit in Photoshop

- **Finding**: read in the source. darktable's plugin gives the other program the original file, without the edits, and adds the result to the library.
- **Decision**: not in this step. Ctrl+Shift+E stays Export.

## R14. Crashes that are darktable's own

- **At the start**: a test copy sometimes ends with error 0xc0000374 (or 5, or 409), or hangs, before its window shows. Known from the [first feature](../001-lightroom-layout/research.md), where it also happened with darktable's default settings. The test script then starts again.
  - **When**: only when darktable is started with a folder of photos (`darktable.exe FOLDER`), as the tests do. Counted in turn on 2027-01-02, with a copy of the owner's settings and OpenCL off: 8 of 37 starts with a folder crashed or hung, 0 of 36 without one. 0 of 36 can still mean a few in a hundred.
  - **Where**: 16 crash files of that day, all in GTK's style code while darktable shows its main window for the first time (`gtk_widget_show_all` in `dt_init`). In 15 of them Windows reports memory that was freed twice. The plugins aren't needed for it: in 7 files they were still waiting, and it also happened with all of them switched off.
  - **Cause**: two threads change the window at once. One crash file (0xc0000409) caught both: the main thread shows the window, and a second one changes the buttons of darktable's own "recent collections" list (`gtk_button_set_label` from `librecentcollect.dll`). That list answers to the signal "the collection has changed", which the import sends from its worker thread. Before darktable's main loop runs, `g_main_context_invoke` runs such an answer in the thread that asks for it (read in the source, `control/signal.c`). That the second thread is the import isn't in the file, but no other job of a start with a folder fits.
  - **Fix**: proposed in [#22146](https://github.com/darktable-org/darktable/pull/22146) for [#22357](https://github.com/darktable-org/darktable/issues/22357), a crash at the start with a plugin as the second thread. It isn't merged, so it isn't in 5.8.0 and not in the test build 5.9.0+51.
  - **Until then**: start darktable by itself and import from inside, instead of dropping a folder or several photos on it.
- **Without a screen**: one test run ended with 0xc0000005 in the second in which Windows replaced the graphics driver. The log says there was no monitor. darktable should be closed while a graphics driver is installed.

## R15. Commands that crash darktable when a plugin uses them

- **Finding**: tested. `dt.gui.panel_show` and `panel_hide` change the window from the plugin's own thread. Opening and closing the filter bar that way crashed darktable in 3 of 3 stress runs (0xc0000374, 0xc0000005).
- **Decision**: darktable's own switches, `dt.gui.action("global/panels/...")`, which run in the window's thread. 3 of 3 stress runs passed.

## R16. Size of a new mask

- **Finding**: while a shape is being drawn, darktable's size slider only takes whole percents, so a small step on our slider did nothing, and our number stood still when the keys [ and ] changed the size.
- **Decision**: a step of the mouse wheel is 3, which always reaches the next percent, and the number comes from darktable's setting. Tested with real key presses.

## R17. A second click in the filmstrip while a photo is opening

- **Finding**: the first feature ignored clicks for 0.3 seconds after it had opened a photo. A stress test lost 1 of 22 that way.
- **Decision**: no such pause. Jobs take turns now (R4), so the second click is handled right after the first one.

## R18. Stars with only the photo on the screen

- **Decision**: darktable's messages at the top of the photo are hidden, except when nothing else is shown. Then "Image rated to ★★★" is the only answer to a key. In the Library darktable shows a small box with name and stars while the mouse moves over the photo; the style file makes it dark, so that its text can be read.

## R19. Small screens

- **Finding**: tested with drawn photos, without Windows' scaling. In a window 1920 x 1040, Light and Color are open together and the other sections are still below them. In 1366 x 768 the sections below Color are cut off, and so are the buttons at the bottom of Masking. The column doesn't scroll.
- **A common laptop**, 1920 x 1080 pixels at 150 %: darktable gets 1920 x 962 of them. All icons and buttons are there; in the Library "Copy settings" is shortened to "Copy…". With one section open at a time, every section can be reached. Masking fits with one mask. Only the color mixer needs 8 pixels more than there are, so the filmstrip loses its last ones while the mixer is open.
- **Decision**: on a screen lower than 1000 pixels (after scaling) the first install turns on "One section at a time". A plugin can't read the size of the window, but the installer can ask Windows for the screen's. Lower than 800 pixels, such as that laptop, it also makes the histogram 140 pixels high instead of 180. Then two masks fit, with their buttons. On an even smaller screen, the keys that hide the filmstrip and the histogram help; they are in the README.
- **Own choices**: the installer used to set "One section at a time" and the open sections again on every update. Now it leaves them as they are.

## R20. Before and after

Measured in a window 1920 x 1040, in Edit:

| | Before | After |
|---|---|---|
| Photo | 1131 x 754 | 1228 x 818, 18 % larger |
| Height of a slider | 38 | 26, so 46 % more fit |
| Sections of sliders that can be reached with Light and Color open | 2 of 6 | 6 of 6 |

## R21. Closing Edit right after a photo was opened

- **Finding**: the install test crashed (0xc0000005) when G came two seconds after E. It happened again in 2 of 2 fresh starts with 1.7 seconds between the keys. The recorded place is the same each time: our Edit panel asked whether the photo is a raw, and darktable read from address zero.
- **Cause**: once Edit is closed, `display_image()` answers with a photo number 0. darktable doesn't check that number, so any question about that photo crashes it. Keys go before a plugin's questions, so Edit can close between two lines of a plugin. The version before this feature has the same mistake.
- **Decision**: `lib/photos.lua` asks "is Edit open" and "which photo" in one step in the window's thread, where the view can't change in between. It does the same for opening another photo. All plugins use it, and none calls `display_image()` itself any more.
- **Tested**: ten fresh starts with 1.5 to 1.9 seconds between E and G, and three jobs that asked 11,700 times while E and G were pressed: no crash. The same test with darktable's own answer crashes.

## R22. Closing darktable

- **Finding**: with a new mask that was still waiting for its shape, darktable crashed (0xc0000005) now and then when its window was closed: the version before this feature in 2 of 8 closings, this feature in 6 of 20, and darktable without our plugins in none of 8.
- **Cause**: darktable first stops its window's loop, then leaves the open view, and writes its settings at the very end. A job of a plugin goes on in between, and from then on its calls run in its own thread. Two things go wrong. Asking for the open view crashes, because there is none any more. And while such a call is under way, darktable can't leave Edit: an undo step stays behind that belongs to a panel which is gone when darktable empties the undo list.
- **Effect**: the settings of the session are lost. The edit itself was kept in our test.
- **Decision**: before any of this, darktable triggers the event `"exit"` and waits for it. In this event `lib/turns.lua` lets every job finish or reach its next pause, and then gives no more turns. It waits 5 seconds at most.
- **Tested**: `tests/run.sh close` closes darktable 17 times: seconds after the start, in Detail, while a photo loads, with a waiting mask, right after a slider moved, while Auto measures, with all of darktable's panels, and with three jobs that never stop asking. Without the fix it crashed in the closing with the waiting mask; with the fix, darktable ended properly all 17 times and kept its settings and the edits. With a waiting mask another 16 closings went well.

## R23. Time of the start

- **Finding**: darktable builds every panel again whenever a plugin adds one or sets its `.visible`, 0.1 to 0.15 seconds each time. Three of our plugins did that a second time at every start, because darktable's script manager shows a plugin right after loading it.
- **Decision**: a plugin only shows its panel if it isn't visible yet.
- **Tested**: six starts each, in turn, until the window answers: 4.85 seconds before the change and 4.58 after it (middle values).
