--[[
  lightroom bar : the buttons under the photo in Edit and under the grid in the Library.

  Part of darktable-light. Views, filter and sort order at the left; stars, color label,
  pick and reject in the middle; copy and paste settings, zoom or thumbnail size at the right. The
  buttons run darktable's own commands, so ctrl+z undoes them. They act on the photos
  darktable's keys act on: the selected ones in the Library, the open one in Edit.

  darktable has no events for most of this, so a job looks a few times a second and shows
  the view, and the stars, label and flag of the photo.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local window = require "lightroom/lib/window"
local icon = require "lightroom/lib/icon"
local photos = require "lightroom/lib/photos"
local editor = require "lightroom/lib/editor"
local paste_lib = require "lightroom/lib/paste"

local MODULE = "lightroom_bar"
local LOOK_MS = 300

local script_data = {}
script_data.metadata = {
  name = "lightroom bar",
  purpose = "views, filter, stars, labels, copy and paste under the photos, like Lightroom",
  author = "darktable-light",
  help = "https://github.com/seeliang/darktable-light/blob/main/docs/lightroom-interface.md",
}

local shown = {}               -- what the bar shows now: mode, photo, labels, more, all
local look                     -- updates it; defined below

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- commands
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function command(path, element, effect) return dt.gui.action(path, 0, element or "", effect or "", 1) end

-- Edit shows one large photo too, so Detail is lit there and does nothing
local function open_view(mode)
  if window.mode() ~= "edit" or mode ~= "detail" then window.open(mode) end
end

-- the photos a button acts on. In Compare darktable wants a click on one of them first
local function chosen()
  local list = photos.chosen()
  if list[1] then return list end
  dt.print(window.mode() == "compare" and "click on one of the photos first" or "select a photo first")
end

local RATING, LABEL = "views/thumbtable/rating", "views/thumbtable/color label"
local STARS = { "one", "two", "three", "four", "five" }
local COLORS = { "red", "yellow", "green", "blue", "purple" }

-- darktable handles other events in the middle of these, so nothing else may run (turns.lua)
local function with_photos(f)
  return function(...)
    turns.alone(function(...)
      local list = chosen()
      if list then f(list, ...) end
    end, ...)
  end
end

-- the same star again takes it off
local rate = with_photos(function(list, n) command(RATING, list[1].rating == n and "zero" or STARS[n]) end)

-- darktable has no pick flag, so it's a tag. A photo has one flag: picking it takes the reject
-- off, and rejecting it the pick
local PICKED = "Flags|Picked"
local function is_picked(photo)
  for _, t in ipairs(dt.tags.get_tags(photo)) do if t.name == PICKED then return true end end
  return false
end

local function counted()                         -- the number in the Photos panel
  shown.flag = nil
  local albums = window.plugin("collections")
  if albums then albums.picked() end
end

local function unreject(list)
  local rejected = {}
  for _, p in ipairs(list) do if p.rating < 0 then rejected[#rejected + 1] = p end end
  if #rejected == #list then command(RATING, "reject")          -- gives them their stars back
  else for _, p in ipairs(rejected) do p.rating = 0 end end
end

local function unpick(list)
  local tag = dt.tags.find(PICKED)
  if tag then for _, p in ipairs(list) do dt.tags.detach(tag, p) end end
end

local pick = with_photos(function(list)
  unreject(list)
  local tag = dt.tags.create(PICKED)
  for _, p in ipairs(list) do dt.tags.attach(tag, p) end
  counted()
end)

local unflag = with_photos(function(list)
  unreject(list)
  unpick(list)
  counted()
end)

local reject = with_photos(function(list)
  command(RATING, "reject")
  if list[1].rating < 0 then unpick(list) end
  counted()
end)

local function press_pick()                      -- the button; the keys are Z and U
  local photo = photos.chosen()[1]
  if photo and is_picked(photo) then unflag() else pick() end
end

-- a photo has one label, like in Lightroom; the same color again takes it off
local set_label = with_photos(function(list, color)
  local off = not color or list[1][color]
  local others = #list > 1
  for _, c in ipairs(COLORS) do others = others or (c ~= color and list[1][c]) end
  if off or others then command(LABEL, "clear") end
  if not off then command(LABEL, color) end
end)

local function copy()
  local list = chosen()
  if not list then return end
  paste_lib.copied(list[1])
  if #list > 1 then dt.gui.selection({ list[1] }) end       -- or darktable may copy from another one of them
  if window.view() == "darkroom" then command("views/thumbtable/copy history")
  else command("lib/copy_history/copy", "", "activate") end
  if #list > 1 then turns.nap(600) dt.gui.selection(list) end             -- darktable presses that button a moment later
  dt.print("settings copied from " .. list[1].filename)
end

-- in Edit this opens a window of darktable's and waits for it, so nothing else may run (turns.lua)
local function copy_parts()
  turns.alone(function()
    if not chosen() then return end
    paste_lib.copied(nil)
    if window.view() == "darkroom" then command("views/thumbtable/copy history parts")
    else command("lib/copy_history/selective copy...", "", "activate") end
  end)
end

local function paste()
  if not chosen() then return end
  paste_lib.run(function()
    if window.view() == "darkroom" then command("views/thumbtable/paste history")
    else command("lib/copy_history/paste", "", "activate") end
  end)
end

-- darktable's filter bar has rules with neutral values that don't hide anything
local RATING_RULE, LABEL_RULE, NO_LABELS = 33, 18, "0x80000000"
local function filter_on()
  local path = "plugins/lighttable/filtering/"
  for i = 0, window.setting(path .. "num_rules", "integer") - 1 do
    local item = window.setting(path .. "item" .. i, "integer")
    local value = window.setting(path .. "string" .. i, "string")
    if value ~= "" and window.setting(path .. "off" .. i, "integer") == 0
       and not (item == RATING_RULE and value == ">=-1") and not (item == LABEL_RULE and value == NO_LABELS) then
      return true
    end
  end
  return false
end

local function toggle(panel) window.show(panel, not window.visible(panel)) end

-- Stacks are darktable's groups. Closed, the grid shows one photo of each
local function stacks_open() return not dt.gui.libs.global_toolbox.grouping end

local function stack()
  local toolbox, list = dt.gui.libs.global_toolbox, photos.chosen() or {}
  local leader, apart = list[1] and list[1].group_leader, false
  for i = 2, #list do if list[i].group_leader ~= leader then apart = true break end end
  if not apart then toolbox.grouping = not toolbox.grouping return end
  toolbox.grouping = false                       -- or the new stack would stay open
  command("lib/image/group", "", "activate")
  turns.nap(600)                                 -- darktable presses that button a moment later
  toolbox.grouping = true
  dt.print(#list .. " photos in one stack. Ctrl+Shift+G takes it apart")
end

-- darktable makes one photo out of several exposures: a new DNG beside the first one
local function merge_hdr()
  if window.view() ~= "lighttable" then dt.print("select the photos in the Library first") return end
  if #(photos.chosen() or {}) < 2 then dt.print("select two or more raw photos of the same scene,\ntaken with different exposures") return end
  command("lib/image/create HDR", "", "activate")
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- the buttons
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

-- every press also updates the bar at once
local function press(f, ...)
  local args = { ... }
  return turns.callback(function()
    f(table.unpack(args))
    look()
  end)
end

local function text_button(label, tooltip, f, ...)
  return dt.new_widget("button"){ label = label, tooltip = tooltip, clicked_callback = press(f, ...) }
end

local function whole(button) button.ellipsize = "none" return button end       -- never "Co..." in a small window

local function row(name, widgets)
  local box = dt.new_widget("box"){ orientation = "horizontal" }
  box.name = name
  for _, w in ipairs(widgets) do box[#box + 1] = w end
  return box
end

local function icons(list)
  local widgets = {}
  for _, i in ipairs(list) do widgets[#widgets + 1] = i.widget end
  return row("lr_icons", widgets)
end

local b = {
  grid = icon("grid", "Grid", "Grid  (G)", press(open_view, "grid")),
  compare = icon("compare", "Compare", "Compare the selected photos  (Alt+C)", press(open_view, "compare")),
  detail = icon("detail", "Detail", "One photo, large  (D)", press(open_view, "detail")),
  filter = icon("filter", "Filter", "Filter by stars or label, and search  (Ctrl+F)", press(toggle, window.FILTER)),
  sort = icon("sort", "Sort", "Sort order", press(command, "lib/filtering/sort order", "selection", "popup")),
  pick = icon("pick", "Pick", "Pick  (Z), or take the flag off  (U)", press(press_pick)),
  reject = icon("reject", "Reject", "Reject  (X)", press(reject)),
  smaller = icon("smaller", "-", "Smaller photos", press(command, "views/lighttable/zoom out")),
  larger = icon("larger", "+", "Larger photos", press(command, "views/lighttable/zoom in")),
  stacks = icon("stacks", "Stacks", "Stack the selected photos  (Ctrl+G).\nWith one photo or none selected: open or close the stacks", press(stack)),
  filmstrip = icon("filmstrip", "Filmstrip", "Filmstrip  (/)", press(toggle, window.FILMSTRIP)),
  edit = icon("edit", "Edit", "Edit this photo  (E)", press(window.edit)),
}
local stars, labels = {}, {}
for n = 1, 5 do stars[n] = icon("star", "*", n == 1 and "1 star" or n .. " stars", press(rate, n)) end

local function open_labels(open) shown.labels = open end
b.label = icon("label", "Label", "Color label  (6 to 9)", press(function() open_labels(not shown.labels) end))
for i, c in ipairs(COLORS) do
  labels[i] = icon("label_" .. c, c, c:gsub("^%l", string.upper), press(function() set_label(c) open_labels(false) end))
end
labels[6] = icon("label_none", "None", "No label", press(function() set_label() open_labels(false) end))

local sort_group, label_group = icons({ b.sort }), icons(labels)
local star_group = icons(stars)
local library_group = icons({ b.stacks, b.smaller, b.larger })
local edit_group = row("lr_texts", { text_button("Fit / 100%", "the whole photo, or every pixel  (Space)", command, "views/darkroom/zoom close-up") })
local filmstrip_group, open_group = icons({ b.filmstrip }), icons({ b.edit })

-- "..." in the Library; Edit has it in its strip
local function toggle_panels()
  local layout = window.plugin("layout")
  if layout then layout.toggle() end
end
local more_group = row("lr_texts", {
  text_button("Edit in " .. (editor.program() or "another program"),
              "open a copy of the photo, with its edits, in another program  (Ctrl+Shift+E).\nWhich one: Darktable's preferences > Lua options", editor.open),
  text_button("HDR merge", "make one photo out of several exposures  (Ctrl+H)", merge_hdr),
  text_button("Show all darktable panels", "darktable's bars and panels, as they are without this plugin", toggle_panels),
  text_button("Darktable's preferences", "language, colors, storage and everything else", command, "global/preferences", "", "activate") })
b.more = icon("more", "…", "More", press(function()
  if shown.all then toggle_panels() else shown.more = not shown.more end
end))

-- four small panels: darktable has three places under the photos. While everything of
-- darktable is shown, only "..." stays, and switches it off again: there is no room for more
local bars = {
  left = row("lr_bar", { icons({ b.grid, b.compare, b.detail }), icons({ b.filter }), sort_group }),
  center = row("lr_bar", { star_group, label_group, icons({ b.label, b.pick, b.reject }) }),
  right = row("lr_bar", { row("lr_texts", { whole(text_button("Copy", "copy this photo's edits  (Ctrl+C)", copy)),
                                            whole(text_button("Copy…", "choose which edits to copy  (Ctrl+Shift+C)", copy_parts)),
                                            whole(text_button("Paste", "paste them onto the selected photos  (Ctrl+V)", paste)) }),
                          library_group, open_group, edit_group, filmstrip_group }),
  more = row("lr_bar", { more_group, icons({ b.more }) }),
}
local WHERE = { left = { "LEFT", 5000 }, center = { "CENTER", 5000 }, right = { "RIGHT", 1 }, more = { "RIGHT", 5000 } }

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- what the bar shows
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local visible = {}
local function set_visible(group, on)
  if visible[group] ~= on then
    visible[group] = on
    group.visible = on
  end
end

local function arrange()
  local edit = shown.mode == "edit"
  local more = not edit and shown.more or false
  set_visible(sort_group, not edit)
  set_visible(star_group, not shown.labels)
  set_visible(label_group, shown.labels or false)
  set_visible(edit_group, edit)
  set_visible(filmstrip_group, edit)
  set_visible(library_group, shown.mode == "grid")
  set_visible(open_group, not edit)
  set_visible(bars.right, not more)
  set_visible(more_group, more)
  set_visible(bars.more, not edit)
end

local selection_changed = true

look = function()
  local mode = window.mode()
  if not mode then return end                        -- darktable's other views keep their own bar
  local layout = window.plugin("layout")
  if mode ~= shown.mode then
    shown.mode, shown.labels, shown.more, shown.all = mode, false, false, nil
    selection_changed = true
    if layout then layout.apply() end
  end
  local all = layout ~= nil and layout.showing_all()
  if all ~= shown.all then
    shown.all, shown.more = all, false
    b.more.widget.tooltip = all and "Hide darktable's panels" or "More"
  end
  arrange()
  for _, m in ipairs({ "grid", "compare", "detail" }) do b[m]:show(m, m == mode or (m == "detail" and mode == "edit")) end
  b.filter:show("filter", window.visible(window.FILTER) or filter_on())
  b.filmstrip:show("filmstrip", window.visible(window.FILMSTRIP))
  b.more:show("more", shown.more or shown.all)
  b.stacks:show("stacks", not stacks_open())

  -- in the grid the photo is the first selected one, and there can be thousands
  if mode ~= "grid" or selection_changed then
    selection_changed = false
    shown.photo = photos.chosen()[1]
  end
  local rating, color, picked = 0, nil, false
  if shown.photo then
    local there = pcall(function()                   -- not if it was just removed
      rating = shown.photo.rating
      for _, c in ipairs(COLORS) do color = color or (shown.photo[c] and c) end
      -- asked once per photo, and after a flag was set
      if not shown.flag or shown.flag.id ~= shown.photo.id then shown.flag = { id = shown.photo.id, on = is_picked(shown.photo) } end
      picked = shown.flag.on
    end)
    if not there then shown.photo = nil end
  end
  for n, star in ipairs(stars) do star:show("star", rating >= n) end
  b.pick:show("pick", picked)
  b.reject:show("reject", rating < 0)
  b.label:show(color and "label_" .. color or "label", shown.labels)
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- start, stop
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

arrange()                      -- before darktable shows them the first time
for name, place in pairs(WHERE) do
  local where = { "DT_UI_CONTAINER_PANEL_CENTER_BOTTOM_" .. place[1], place[2] }
  dt.register_lib(MODULE .. "_" .. name, "lightroom bar", true, false,
    { [dt.gui.views.lighttable] = where, [dt.gui.views.darkroom] = where }, bars[name], nil, nil)
end

-- the keys Z, U, X and ctrl+F. Registered after the start, like basic_plus.lua's
local KEYS = { ["lightroom pick"] = pick, ["lightroom unflag"] = unflag, ["lightroom reject"] = reject,
               ["lightroom edit in"] = editor.open, ["lightroom hdr"] = merge_hdr,
               ["lightroom copy"] = copy, ["lightroom copy parts"] = copy_parts, ["lightroom paste"] = paste,
               ["lightroom search"] = function() toggle(window.FILTER) end }
local keys_on = false
local function register_keys()
  turns.nap(5000)
  if keys_on or not script_data.alive then return end
  keys_on = true
  for name, f in pairs(KEYS) do
    dt.register_event(name, "shortcut", turns.callback(function() if window.view() then f() end end), name)
  end
end

local function start()
  if script_data.alive then return end
  script_data.alive = true
  turns.dispatch(register_keys)
  dt.register_event(MODULE, "selection-changed", function() selection_changed = true end)
  turns.dispatch(function()
    while script_data.alive and not dt.control.ending do
      look()
      turns.nap(LOOK_MS)
    end
  end)
end
start()

local function destroy()
  script_data.alive = false
  dt.destroy_event(MODULE, "selection-changed")
  if keys_on then
    keys_on = false
    for name in pairs(KEYS) do dt.destroy_event(name, "shortcut") end
  end
  for _, bar in pairs(bars) do bar.visible = false end
end

local function restart()
  if script_data.alive then return end
  visible = {}                 -- sets every group again
  bars.left.visible, bars.center.visible = true, true
  start()
end

-- used by tests/probe_window.lua
script_data.bar = { buttons = b, stars = stars, labels = labels, shown = shown, look = look, open_view = open_view, open_edit = window.edit,
                    rate = rate, reject = reject, pick = pick, unflag = unflag, stack = stack, search = KEYS["lightroom search"], editor = editor, hdr = merge_hdr, press_pick = press_pick, set_label = set_label, copy = copy, copy_parts = copy_parts, paste = paste, copied = paste_lib.copied, filter_on = filter_on }

script_data.destroy = destroy
script_data.destroy_method = "hide"
script_data.restart = restart
script_data.show = restart

return script_data
