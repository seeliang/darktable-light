-- The Lightroom window (specs/002-lightroom-window), run by tests/run.sh
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, shot, wait, act, ask, setting = T.check, T.shot, T.wait, T.act, T.ask, T.setting
local function plugin(name) return package.loaded["lightroom/" .. name] end
local TOP, FILTER, LEFT, RIGHT, FILMSTRIP = "DT_UI_PANEL_TOP", "DT_UI_PANEL_CENTER_TOP", "DT_UI_PANEL_LEFT", "DT_UI_PANEL_RIGHT", "DT_UI_PANEL_BOTTOM"
local function open(panel) return dt.gui.panel_visible(panel) end
local EXPOSURE = "iop/exposure/exposure"
local function exposure(v) return dt.gui.action(EXPOSURE, 1, "value", "set", v or "") end
local function near(a, b) return math.abs(a - b) < 1e-3 end
local function count(n) for _ = 1, 100 do if #dt.gui.selection() == n then return end wait(50) end end
local function select(...) local l = {} for _, n in ipairs({ ... }) do l[#l + 1] = T.photo(n) end dt.gui.selection(l) wait(400) end
local function lit(i) return i.name:match("_on$") ~= nil end

local parts = {}

-- pictures of both views, to look at
function parts.look()
  local layout, panel = plugin("layout"), plugin("basic_plus").panel
  -- the first two are the pictures in the README
  for name, stars in pairs({ ["house-1"] = 2, ["house-2"] = 4, ["lake-1"] = 5, ["lake-2"] = 3, ["lake-3"] = 1 }) do T.photo(name).rating = stars end
  T.photo("house-2").yellow, T.photo("lake-1").green = true, true
  for album, names in pairs({ ["Summer at the lake"] = { "lake-1", "lake-2", "lake-3" }, Houses = { "house-1", "house-2" } }) do
    for _, name in ipairs(names) do dt.tags.attach(dt.tags.create("Collections|" .. album), T.photo(name)) end
  end
  plugin("collections").refresh() T.edit("lake-1") wait(1500)
  local EDITS = { exposure = 0.35, contrast = 12, highlights = -38, shadows = 24, vibrance = 18 }
  for _, s in ipairs(panel.sections) do
    if s.name == "light" or s.name == "color" then
      panel.set_open(s, true) wait(900)
      for _, c in ipairs(s.controls) do if EDITS[c.label] then c.widget.value = EDITS[c.label] wait(600) end end
    end
  end
  T.library() select("lake-1") wait(1500) shot("library")
  layout.toggle() wait(900) shot("library-all") layout.toggle() wait(600)
  T.edit("lake-1") wait(4000) shot("edit")
  panel.press_tool("info") wait(700) shot("edit-info") panel.press_tool("info")
  panel.press_tool("crop") wait(1200) shot("edit-crop") panel.show_sliders()
  panel.press_more() wait(700) shot("edit-more")
  layout.toggle() wait(900) shot("edit-all") layout.toggle()
end

-- both views in another size, to look at, with two sections open
function parts.size()
  select("lake-1") shot("library")
  T.edit("lake-1")
  local P, open_now = plugin("basic_plus").panel, {}
  for _, s in ipairs(P.sections) do
    if s.name == "light" or s.name == "color" then P.set_open(s, true) end
  end
  wait(900)
  for _, s in ipairs(P.sections) do if s.open and not s.parent then open_now[#open_now + 1] = s.name end end
  check("Light and Color are open together", table.concat(open_now, " ") == "light color", table.concat(open_now, " ")) shot("edit")
  P.press_tool("masking") wait(900) P.new_mask(P.mask.draw, "ellipse") wait(900) shot("masking")
end

-- the icons at the right edge
function parts.strip()
  local P = plugin("basic_plus").panel
  local S = P.strip
  local function icons() local t = {} for _, n in ipairs({ "favorites", "edit", "presets", "versions", "crop", "remove", "masking", "more", "keywords", "info", "history" }) do if lit(S[n]) then t[#t + 1] = n end end return table.concat(t, " ") end
  local function shown(m) return ask("iop/" .. m, "show") == 1 end
  local function fold(id) return setting("plugins/darkroom/" .. id .. "/expanded") end
  T.edit("lake-1")
  check("Edit opens with the sliders", P.view() == 2 and icons() == "edit", icons())
  plugin("basic_plus").restart() wait(500)
  check("basic_plus stays visible in Edit after restart", dt.gui.libs.lightroom_basic_plus.visible)
  local bw = P.top_controls[1].widget
  local function bw_on() return ask("iop/monochrome", "enable") == 1 end
  check("B&W starts off", not bw_on() and not bw.value)
  bw.value = true wait(1500)
  check("B&W switch turns it on", bw_on() and bw.value)
  P.toggle_bw() wait(2000)
  check("B&W shortcut turns it off", not bw_on() and not bw.value)
  for name, module in pairs({ crop = "crop", remove = "retouch" }) do
    P.press_tool(name) wait(1200)
    check(name .. " opens its page and focuses " .. module, P.view() == (name == "crop" and 5 or 11) and icons() == name and ask("iop/" .. module, "focus") == 1, icons())
    P.press_tool(name) wait(700)
    check(name .. " again: the sliders", P.view() == 2 and icons() == "edit" and not shown(module), icons())
  end
  P.press_tool("crop") wait(700) P.press_tool("masking") wait(700)
  check("one tool at a time", P.view() == 1 and icons() == "masking" and not shown("crop"), icons())
  P.show_sliders() wait(500)
  check("Edit goes back to the sliders", P.view() == 2 and icons() == "edit", icons())
  P.press_tool("perspective") wait(900)
  check("Geometry opens the perspective tool", P.view() == 3 and shown("ashift") and icons() == "edit", icons())
  P.press_more() wait(700)
  check("... closes the tool", P.view() == 4 and not shown("ashift") and icons() == "more", icons())
  P.press_more() wait(400) check("... again: the sliders", P.view() == 2 and icons() == "edit", icons())

  exposure(2) wait(1200)
  P.toggle_panel("keywords") wait(500) check("All keywords opens darktable's panel", fold("tagging"))
  P.toggle_panel("history") wait(500) check("History opens its panel, and is the only one", fold("history") and not fold("tagging") and icons() == "edit history", icons())
  P.toggle_panel("history") wait(500) check("the icon again closes it", icons() == "edit" and not fold("history"), icons())
  T.undo() wait(1200)
  check("undo still works after the panels", not near(exposure(), 2), exposure())

  act("global/panels/left") wait(300)
  P.toggle_panel("history") wait(500) local there = open(LEFT) P.toggle_panel("history") wait(500)
  check("a closed column opens for History, and closes again", there and not open(LEFT)) act("global/panels/left")

  P.new_mask(P.mask.draw, "gradient") wait(1500)
  check("a mask key opens Masking with the shape ready", P.view() == 1 and ask("iop/blend/shapes/add gradient") == 1)
  T.tap("g", 800, 400) wait(1500)
  P.overlay() wait(800) local on = ask("iop/blend/tools/display mask") == 1 P.overlay() wait(500)
  check("O shows and hides the overlay", P.mask.placed and on and ask("iop/blend/tools/display mask") == 0)
  P.show_sliders() wait(500) P.overlay() wait(400)
  check("without a mask O shows the guides", ask("views/darkroom/guide lines/toggle") == 1) P.overlay()
  P.actions["lightroom section 7"]() wait(500)
  local g for _, s in ipairs(P.sections) do if s.name == "geometry" then g = s end end
  check("ctrl+7 opens Geometry", g.open)
  T.library()
  for name, f in pairs(P.actions) do if name ~= "lightroom edit" and not name:find("info") and not name:find("keywords") then f() end end
  wait(500) check("the keys for Edit do nothing in the Library", dt.gui.current_view().id == "lighttable")
  P.actions["lightroom info"]() wait(400) check("I opens Info in the Library", setting("plugins/lighttable/metadata_view/expanded")) P.actions["lightroom info"]()
  select("lake-2") P.edit() wait(3000)
  check("E opens the photo in Edit", dt.gui.current_view().id == "darkroom" and dt.gui.views.darkroom.display_image() == T.photo("lake-2"))
end

-- the bar under the photos
function parts.bar()
  local B = plugin("bar").bar
  local b = B.buttons
  local function stars() local n = 0 for _, s in ipairs(B.stars) do if lit(s) then n = n + 1 end end return n end
  local function ratings() local t = {} for _, n in ipairs({ "house-1", "house-2", "house-3", "lake-1" }) do t[#t + 1] = T.photo(n).rating end return table.concat(t, " ") end
  local function labels(p) local t = "" for _, c in ipairs({ "red", "yellow", "green", "blue", "purple" }) do if p[c] then t = t .. c:sub(1, 1) end end return t end
  local function undo() T.undo() wait(900) end
  local h1, l1, l2 = T.photo("house-1"), T.photo("lake-1"), T.photo("lake-2")
  check("the grid button is highlighted", lit(b.grid) and not lit(b.compare) and not lit(b.detail))
  select("house-1", "house-2", "house-3") B.rate(4) wait(800)
  check("a star rates all selected photos", ratings() == "4 4 4 0" and stars() == 4, ratings() .. ", " .. stars() .. " lit")
  B.rate(2) wait(800) check("another star changes it", ratings() == "2 2 2 0" and stars() == 2, ratings())
  B.rate(2) wait(800) check("the same star again takes it off", ratings() == "0 0 0 0" and stars() == 0, ratings())
  undo() check("undo brings the stars back", ratings() == "2 2 2 0", ratings())
  select("lake-1") check("the bar follows the selection", stars() == 0, stars())
  T.tap("star", "on", tonumber(dt.preferences.read("probe", "star_x", "string")), tonumber(dt.preferences.read("probe", "star_y", "string"))) wait(800)
  check("a click on the third star", l1.rating == 3 and stars() == 3, l1.rating)
  B.set_label("red") wait(700) check("a label", labels(l1) == "r" and b.label.name == "lr_label_red", labels(l1))
  B.set_label("blue") wait(900) check("another one replaces it", labels(l1) == "b", labels(l1))
  B.set_label("blue") wait(700) check("the same again takes it off", labels(l1) == "" and b.label.name == "lr_label", labels(l1))
  B.reject() wait(700) check("reject", l1.rating == -1 and lit(b.reject) and stars() == 0, l1.rating)
  B.reject() wait(700) check("reject again", l1.rating ~= -1 and not lit(b.reject), l1.rating)
  local function picks() local t = {} for _, n in ipairs({ "house-1", "house-2", "lake-1" }) do
    local on = "-" for _, tag in ipairs(dt.tags.get_tags(T.photo(n))) do if tag.name == "Flags|Picked" then on = "P" end end t[#t + 1] = on end return table.concat(t) end
  local function in_list() for _, r in ipairs(plugin("collections").test.rows()) do local n = r.label:match("^Picked   (%d+)$") if n then return tonumber(n) end end end
  B.press_pick() wait(700) check("pick", picks() == "--P" and lit(b.pick) and in_list() == 1, picks() .. " " .. tostring(in_list()))
  B.reject() wait(700) check("rejecting a picked photo takes the pick off", picks() == "---" and l1.rating == -1 and lit(b.reject) and not lit(b.pick) and in_list() == 0, picks())
  B.pick() wait(700) check("picking a rejected photo takes the reject off", picks() == "--P" and l1.rating == 3 and lit(b.pick) and not lit(b.reject), picks() .. " " .. l1.rating) shot("picked")
  B.press_pick() wait(700) check("the button again takes it off", picks() == "---" and not lit(b.pick), picks())
  select("house-1", "house-2") B.pick() wait(700) check("two photos at once", picks() == "PP-" and in_list() == 2, picks())
  B.unflag() wait(700) check("no flag", picks() == "---" and in_list() == 0 and ratings() == "2 2 2 3", picks() .. " " .. ratings()) select("lake-1")

  B.open_view("detail") wait(900) check("Detail", lit(b.detail) and ask("views/lighttable/preview") == 1)
  B.rate(5) wait(900) check("stars in Detail go to the photo on show", l1.rating == 5 and ratings() == "2 2 2 5", ratings())
  select("house-1", "house-2") B.open_view("compare") wait(1500) check("Compare", lit(b.compare) and not lit(b.detail) and setting("plugins/lighttable/layout", "integer") > 1)
  B.rate(4) wait(600) shot("compare") check("stars in Compare wait for a click on a photo", ratings() == "2 2 2 5", ratings())
  T.tap("pick", "on", 838, 250) wait(700) B.rate(4) wait(800) shot("compare-picked")
  check("and then go to that photo", ratings() == "4 2 2 5" and stars() == 4, ratings() .. ", " .. stars() .. " lit")
  B.open_view("grid") wait(900) check("back to the grid", lit(b.grid) and setting("plugins/lighttable/layout", "integer") == 1)
  local columns = setting("plugins/lighttable/images_in_row", "integer")
  act("views/lighttable/zoom out") wait(400) check("smaller photos", setting("plugins/lighttable/images_in_row", "integer") == columns + 1) act("views/lighttable/zoom in")

  select("house-1") local count = #dt.database B.hdr() wait(1000) check("HDR merge asks for several photos", #dt.database == count, #dt.database)
  select("house-1", "house-2", "house-3") B.stack() wait(1200) shot("stack")
  check("three photos in a stack take one place", #dt.collection == #dt.database - 2 and lit(b.stacks) and T.photo("house-3").group_leader == T.photo("house-1").group_leader, #dt.collection .. " of " .. #dt.database)
  select("lake-1") B.stack() wait(900) check("the button opens the stacks", #dt.collection == #dt.database and not lit(b.stacks), #dt.collection)
  B.stack() wait(900) check("and closes them", #dt.collection == #dt.database - 2 and lit(b.stacks), #dt.collection) B.stack() wait(700)
  select("house-1", "house-2", "house-3") act("lib/image/ungroup", "", "activate") wait(1200)
  B.stack() wait(1200) B.stack() wait(900) check("ctrl+shift+G takes it apart, and it can be stacked again", #dt.collection == #dt.database and not lit(b.stacks), #dt.collection)
  act("lib/image/ungroup", "", "activate") wait(900)

  check("no filter at first", not B.filter_on() and not lit(b.filter))
  act("global/panels/top toolbar") wait(700) check("the filter button follows the bar", lit(b.filter)) shot("filter-bar") act("global/panels/top toolbar")
  B.search() wait(700) local opened = lit(b.filter) B.search() wait(700) check("ctrl+F opens and closes it", opened and not lit(b.filter))
  B.search() wait(900) T.tap("search", 881, 19) wait(500) T.tap("lake", "keys", "0x4C:150,0x41:150,0x4B:150,0x45:150") wait(2000)
  check("the search box finds file names", #dt.collection == 3 and lit(b.filter), #dt.collection) shot("search")
  B.search() act("lib/filtering", "reset", "", 1) wait(1000) check("without the search all photos are back", #dt.collection == #dt.database and not lit(b.filter), #dt.collection)
  act("lib/filtering/rules/range rating", "three") wait(900)
  check("a filter lights the button", #dt.collection < #dt.database and B.filter_on() and lit(b.filter), #dt.collection .. " of " .. #dt.database)
  act("lib/filtering/rules/range rating", "rejected") wait(900) check("and without one it's off", #dt.collection == #dt.database and not lit(b.filter), #dt.collection)

  T.edit("lake-1") check("in Edit Detail is highlighted", lit(b.detail) and stars() == 5)
  exposure(1.5) wait(1500)
  act("views/thumbtable/rating", "two") wait(900) check("the bar follows a star set with a key", stars() == 2, stars())
  B.copy() wait(500)
  B.open_view("grid") wait(1500) select("lake-2") B.paste() wait(1200)
  check("paste in the Library", l2.is_altered)
  undo() check("undo takes it back", not l2.is_altered)
  T.edit("lake-3") B.paste() wait(2000) check("paste in Edit", near(exposure(), 1.5), exposure())
  act("global/panels/filmstrip and timeline") wait(700) check("the filmstrip button follows", not lit(b.filmstrip) and not open(FILMSTRIP)) act("global/panels/filmstrip and timeline")
  B.open_view("compare") wait(1800) check("Compare from Edit", dt.gui.current_view().id == "lighttable" and lit(b.compare))
  B.open_view("grid") wait(700) dt.gui.selection({}) wait(600)
  check("Copy... button is exposed", type(B.copy_parts) == "function")
  B.rate(3) B.reject() B.pick() B.unflag() B.set_label("red") B.copy() B.paste() B.open_edit() wait(500)
  check("without a photo nothing happens", dt.gui.current_view().id == "lighttable" and stars() == 0)
end

-- from Compare to Edit: stars and keys go to the open photo, not to the one clicked in Compare
function parts.compare()
  local B = plugin("bar").bar
  local h1, h2, l1, l2 = T.photo("house-1"), T.photo("house-2"), T.photo("lake-1"), T.photo("lake-2")
  local function ratings() local t = {} for i, p in ipairs({ h1, h2, l1, l2 }) do t[i] = p.rating end return table.concat(t, " ") end
  local function in_edit(p) local now = dt.gui.current_view().id == "darkroom" and dt.gui.views.darkroom.display_image() return now and now.id == p.id or false end
  local function grid() return setting("plugins/lighttable/layout", "integer") == 1 end
  local function compare() T.library() select("house-1", "house-2") B.open_view("compare") wait(1500) end
  local function key(name, code) T.tap(name, "key", code, 1) wait(1200) end
  local function show(p) require("lightroom/lib/photos").show(p) wait(4000) end
  compare() B.open_edit() wait(2500) check("Edit from Compare opens the first selected photo", in_edit(h1) and grid())
  compare() T.tap("pick", "on", 838, 650) wait(700) key("edit", "0x45") wait(1500) check("E opens the one that was clicked", in_edit(h2) and grid()) shot("clicked")
  show(l1) B.rate(3) wait(900) check("a star goes to the open photo", ratings() == "0 0 3 0", ratings())
  key("four", "0x34") check("so does the key 4", ratings() == "0 0 4 0", ratings())
  compare() T.tap("open", "double", 838, 650) wait(3000) check("a double click opens Edit too", in_edit(h2)) shot("double")
  B.rate(2) wait(900) check("a star after the double click", ratings() == "0 2 4 0", ratings())
  show(l2) check("the next photo stays open", in_edit(l2) and grid()) shot("next")
  B.rate(5) wait(900) key("one", "0x31") check("and gets its stars", ratings() == "0 2 4 1", ratings())
  compare() B.open_view("detail") wait(900) B.open_edit() wait(2500) show(l1) B.rate(5) wait(900)
  check("from Compare by way of Detail", in_edit(l1) and grid() and ratings() == "0 2 5 1", ratings())
end

-- Lightroom's window and darktable's
function parts.window()
  local layout = plugin("layout")
  local function darktable() return open(TOP) and open(FILTER) end
  local function lightroom() return not open(TOP) and not open(FILTER) and open(LEFT) and open(RIGHT) and open("DT_UI_PANEL_CENTER_BOTTOM") end
  if T.start == 1 then
    check("the Library starts as Lightroom's window", lightroom())
    layout.toggle() wait(600) check("Show all in the Library", darktable())
    T.edit("lake-1") check("Edit has its own switch", lightroom() and not dt.gui.libs.navigation.visible)
    act("global/panels/header") wait(500) check("F9 shows darktable's window", open(TOP))
    layout.toggle() wait(600) check("and the switch hides it", lightroom())
    layout.toggle() wait(600) check("Show all in Edit", darktable() and dt.gui.libs.navigation.visible) shot("edit-all")
    dt.gui.libs.snapshots.expanded = true wait(400)
    layout.toggle() wait(600) check("hiding it folds what was opened", lightroom() and not setting("plugins/darkroom/snapshots/expanded"))
    layout.toggle() wait(600)
    T.library() check("the Library still shows all", darktable())
    return "AGAIN"
  end
  check("Show all survives a restart", darktable())
  layout.toggle() wait(600) check("and goes away again", lightroom()) shot("library")
  T.edit("lake-1") check("also in Edit", darktable())
  layout.toggle() wait(600) check("there too", lightroom())
  exposure(1) wait(1000) layout.toggle() wait(500) layout.toggle() wait(500)
  T.undo() wait(1000) check("undo works after the switch", near(exposure(), 0) or exposure() < 1, exposure())
end

-- darktable's bars when a part of ours is missing (BREAK=name or -name), or is switched off
function parts.guard()
  local broken = dt.preferences.read("probe", "broken", "string")
  local function shown(seconds)
    for _ = 1, seconds * 5 do if open(TOP) and open(FILTER) then return true end wait(200) end
    return false
  end
  if broken ~= "" then
    check(broken .. ": darktable's bars in the Library", shown(15 - 6.5), T.seconds() .. " s after the plugins started") shot("library")
    T.edit("lake-1") check(broken .. ": and in Edit", shown(4)) shot("edit")
    return
  end
  check("nothing is broken, nothing is shown", not open(TOP))
  for _, name in ipairs({ "bar", "basic_plus", "layout" }) do
    plugin(name).destroy()
    check(name .. " switched off: darktable's bars", shown(5))
    plugin(name).restart() plugin("layout").apply() wait(500)
    check(name .. " on again: Lightroom's window", not open(TOP) and plugin(name).alive)
    if name == "basic_plus" then check("basic_plus stays hidden in the Library after restart", not dt.gui.libs.lightroom_basic_plus.visible) end
    wait(3500) check("and it stays", not open(TOP))
  end
  shot("library")
end

-- stars and labels next to a busy panel: each of them could freeze darktable
function parts.freeze()
  local B, P = plugin("bar").bar, plugin("basic_plus").panel
  local turns = require "lightroom/lib/turns"
  local light for _, s in ipairs(P.sections) do if s.name == "light" then light = s end end
  T.edit("lake-1")
  local busy, rounds = true, 60
  turns.dispatch(function()
    while busy do light.controls[1].widget.value = math.random(-20, 20) / 10 turns.nap(60) end
  end)
  local started = os.time()
  for i = 1, rounds do
    turns.job(B.rate, i % 5 + 1)
    turns.job(B.set_label, ({ "red", "green", "blue" })[i % 3 + 1])
    if i % 20 == 0 then T.log("", i .. " rounds", os.time() - started .. " s") end
  end
  check("stars and labels next to a moving slider", true)
  busy = false wait(500)
  for _, where in ipairs({ "Edit", "the Library" }) do
    if where == "the Library" then T.library() select("lake-1", "lake-2") end
    turns.job(B.rate, 1) wait(500)
    for i = 2, 21 do turns.dispatch(B.rate, i % 5 + 1) wait(50) end      -- 3 4 5 1 2, four times
    for _ = 1, 3 do turns.dispatch(B.rate, 4) wait(50) end               -- on, off, on
    wait(3000) check("23 quick presses in " .. where, T.photo("lake-1").rating == 4, T.photo("lake-1").rating)
  end
end

-- only the photo, on the whole screen; also if darktable is closed then
-- Edit closed while our jobs are still reading the photo: lib/photos.lua. The first photo after
-- a start takes longest, and E, 1.7 seconds, G crashed darktable every time
function parts.leave()
  select("lake-1")
  T.tap("first", "keys", "0x45:1700,0x47:600") wait(1500)
  check("start " .. T.start .. ": E, and G before everything is read", dt.gui.current_view().id == "lighttable")
  if T.start < 3 then return "AGAIN" end
  local photos = require "lightroom/lib/photos"
  local asking, open, closed = true, 0, 0
  for _ = 1, 3 do
    dt.control.dispatch(function()
      while asking do
        local photo = photos.open()
        if photo then open = open + (photo.is_raw and 0 or 1) else closed = closed + 1 end
        wait(1)
      end
    end)
  end
  for i = 1, 8 do T.tap("eg" .. i, "keys", string.format("0x45:%d,0x47:400", 400 + 250 * i)) end
  asking = false wait(500)
  check("E and G while three jobs ask for the photo", open > 100 and closed > 100, open .. " times a photo, " .. closed .. " times none")
end

function parts.full()
  local layout = plugin("layout")
  local function away(path) return setting(path .. "panel_collaps_state", "integer") ~= 0 end
  local function normal() return open(LEFT) and open(RIGHT) and open("DT_UI_PANEL_CENTER_BOTTOM") and not open(TOP) end
  if T.start == 1 then
    select("lake-1") layout.full() wait(1500)
    check("F in the Library shows the photo", ask("views/lighttable/preview") == 1 and away("lighttable/ui/preview/")) shot("library-full")
    layout.full() wait(1200) check("F again: the grid is back", ask("views/lighttable/preview") == 0 and normal())
    T.edit("lake-1") layout.full() wait(1500) check("F in Edit", away("darkroom/ui/0/")) shot("edit-full")
    layout.full() wait(1200) check("F again: Edit is back", normal() and not away("darkroom/ui/0/")) shot("edit")
    layout.full() wait(1000) T.library() check("leaving Edit ends it", normal()) shot("library")
    T.edit("lake-1") check("and Edit is normal next time", normal())
    layout.full() wait(1200)
    return "AGAIN"
  end
  check("normal after closing darktable in full screen", normal()) shot("restart")
  T.edit("lake-1") check("also in Edit", normal()) shot("restart-edit")
end

-- real key presses. A test can't press Ctrl, Shift or Alt: for those, whether darktable
-- keeps the lines of config/shortcuts-lightroom.txt when it closes
local pressed = 0
local function key(code, ms) pressed = pressed + 1 T.tap("k" .. pressed, "key", code, 1) wait(ms or 900) end
local function grid()
  return dt.gui.current_view().id == "lighttable" and ask("views/lighttable/preview") == 0 and setting("plugins/lighttable/layout", "integer") == 1
end

function parts.keys()
  local function expanded(view, id) return setting("plugins/" .. view .. "/" .. id .. "/expanded") end
  if T.start == 2 then
    local kept, lost = {}, {}
    for line in io.lines(T.dir .. "/shortcutsrc") do kept[line] = true end
    for line in io.lines(T.dir .. "/shortcuts-lightroom.txt") do
      local ours = line:match("^%+(.*)")
      if ours and not kept[ours] then lost[#lost + 1] = ours end
      local off = line:match("^%-(.*)")
      if off and kept[off] then lost[#lost + 1] = off .. " is back" end
    end
    check("darktable keeps all keys when it closes", #lost == 0, table.concat(lost, ", "))
    return
  end
  select("lake-1")
  local function picked() for _, tag in ipairs(dt.tags.get_tags(T.photo("lake-1"))) do if tag.name == "Flags|Picked" then return true end end return false end
  key("0x5A") local z = picked() key("0x58") local x = T.photo("lake-1").rating == -1 and not picked() key("0x55")
  check("Z, X and U", z and x and not picked() and T.photo("lake-1").rating ~= -1)
  key("0x46", 1500) check("F", ask("views/lighttable/preview") == 1 and not open(LEFT)) key("0x46", 1200) check("F again", open(LEFT) and ask("views/lighttable/preview") == 0)
  key("0x49") check("I", expanded("lighttable", "metadata_view")) key("0x49") check("I again", not expanded("lighttable", "metadata_view"))
  key("0x4B") check("K", expanded("lighttable", "tagging")) key("0x4B")
  key("0x50") check("P", not open(LEFT)) key("0x50") check("P again", open(LEFT))
  key("0xBF") check("/", open(FILMSTRIP)) key("0xBF") check("/ again", not open(FILMSTRIP))
  key("0x44", 1200) local large = ask("views/lighttable/preview") == 1 key("0x47", 1200) check("D, and G back to the grid", large and grid())
  select("house-1", "house-2") key("0x4E", 1800) local two = setting("plugins/lighttable/layout", "integer") > 1
  key("0x47", 1800) check("N, and G back to the grid", two and grid()) select("lake-1")
  for _, c in ipairs({ "0x48", "0x4D", "0x42", "0x4C", "0x52", "0x4F" }) do key(c, 300) end
  check("H M B L R O do nothing in the Library", dt.gui.current_view().id == "lighttable" and not T.photo("lake-1").is_altered)
  T.tap("field", 136, 576) wait(300) key("0x46") key("0x4D")
  local entry = plugin("collections").test.entry
  check("typing in a text field", entry.text:lower() == "fm" and open(LEFT) and dt.gui.current_view().id == "lighttable", entry.text)
  return "AGAIN"
end

function parts.edit_keys()
  local P = plugin("basic_plus").panel
  local function armed(shape) return ask("iop/blend/shapes/add " .. shape) == 1 end
  select("lake-1")
  key("0x45", 4000) check("E opens Edit", dt.gui.current_view().id == "darkroom")
  for name, c in pairs({ remove = "0x48", masking = "0x4D", crop = "0x43" }) do
    key(c) local on = P.strip[name].name == "lr_" .. name .. "_on" key("0x45") check(name .. ", and E back to the sliders", on and P.view() == 2)
  end
  key("0x4C", 1500) check("L", P.view() == 1 and armed("gradient"))
  key("0x52", 1500) check("R", armed("ellipse"))
  local size = P.mask.shape_controls[1]
  local before = size.get() key("0xDD", 500) local larger = size.get() key("0xDB", 500)
  check("] and [ change the size", larger > before and size.get() < larger, string.format("%.1f %.1f %.1f", before, larger, size.get()))
  key("0x42", 1500) check("B", armed("brush")) key("0x45")
  local guides = ask("views/darkroom/guide lines/toggle")      -- somebody may have them on already
  key("0x4F") check("O", ask("views/darkroom/guide lines/toggle") ~= guides) key("0x4F")
  key("0x57") check("W turns WB eyedropper on", ask("iop/temperature/settings/from image area") == 1)
  key("0x57") check("W again turns it off", ask("iop/temperature/settings/from image area") == 0)
  local snaps = dt.gui.libs.snapshots
  snaps.clear_snapshots() snaps.take_snapshot() wait(500)
  key("0xDC", 1500) check("\\ shows the photo as it was", snaps.selected ~= nil)
  key("0xDC") check("\\ again shows it as it is", snaps.selected == nil)
  key("0x27", 3000) local next_one = dt.gui.views.darkroom.display_image().filename key("0x25", 3000)
  check("Right and Left", next_one == "lake-2.jpg" and dt.gui.views.darkroom.display_image().filename == "lake-1.jpg", next_one)
  shot("fit") key("0x20", 1500) shot("space") key("0x20", 1000)
  key("0x47", 1500) check("G from Edit", grid())
end

T.run(parts)
