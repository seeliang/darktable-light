--[[
  lightroom layout : shows or hides the darktable panels Lightroom doesn't have,
  and opens a photo with one click on the strip in Edit.

  Part of darktable-light. The rules are in config/layout.conf (installed next to
  this file). Order and side of the panels are settings, written by
  scripts/apply.py: a plugin can only change whether a panel is visible.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"

local MODULE = "lightroom_layout"
local RULES = dt.configuration.config_dir .. "/lua/lightroom/layout.conf"

local script_data = {}
script_data.metadata = {
  name = "lightroom layout",
  purpose = "show or hide the panels Lightroom doesn't have; one click opens a photo in Edit",
  author = "darktable-light",
  help = "https://github.com/seeliang/darktable-light/blob/main/docs/lightroom-interface.md",
}

dt.preferences.register(MODULE, "one_click", "bool", "lightroom layout: one click opens a photo in Edit",
  "in the strip below the photo; ctrl+click still selects several. off = double click, like darktable", true)

-- Never switched on: once shown and hidden again, darktable 5.8 can crash when the
-- next photo opens. The panel destroys its header button (self->arrow) a second time
-- (src/libs/ioporder.c, _update); a panel that was never shown has none
local STAYS_HIDDEN = { ioporder = true }

local function read_rules()
  local hidden = { lighttable = {}, darkroom = {} }
  local f = io.open(RULES)
  if not f then
    dt.print_error("lightroom layout: " .. RULES .. " is missing")
    return hidden
  end
  for line in f:lines() do
    local view, panel, state = line:match("^(%w+)/([%w_]+)%s*=%s*(%w+)")
    if view and state == "hidden" and hidden[view] and panel ~= "lightroom_basic_plus"
       and not STAYS_HIDDEN[panel] then
      hidden[view][#hidden[view] + 1] = panel
    end
  end
  f:close()
  return hidden
end
local hidden = read_rules()

local function find_lib(id)
  for name, lib in pairs(dt.gui.libs) do if name == id then return lib end end
end

local function showing_all(view)
  for _, id in ipairs(hidden[view] or {}) do
    local lib = find_lib(id)
    if lib and lib.visible then return true end
  end
  return false
end

local button
local function refresh()
  local v = turns.view().id
  button.label = showing_all(v) and "Hide darktable panels" or "Show all darktable panels"
end

local function toggle()
  local v = turns.view().id
  if not hidden[v] then return end
  local on = not showing_all(v)
  for _, id in ipairs(hidden[v]) do
    local lib = find_lib(id)       -- a panel this darktable doesn't have is skipped
    if lib and lib.visible ~= on then lib.visible = on end
  end
  refresh()
  dt.print(on and "all darktable panels" or "lightroom layout")
end

button = dt.new_widget("button"){
  label = "Show all darktable panels",
  tooltip = "show or hide the panels Lightroom doesn't have, in this view",
  clicked_callback = turns.callback(toggle),
}

-- it has a header because darktable only draws panels without one on a change of view,
-- which would leave the button out of the Library right after start
dt.register_lib(MODULE, "Layout", true, false,
  { [dt.gui.views.lighttable] = { "DT_UI_CONTAINER_PANEL_LEFT_BOTTOM", 10 },
    [dt.gui.views.darkroom] = { "DT_UI_CONTAINER_PANEL_LEFT_BOTTOM", 10 } },
  dt.new_widget("box"){ orientation = "vertical", button },
  turns.callback(refresh), nil)

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- one click in Edit's strip. darktable only selects on a click: it clears the
-- selection, then selects the open photo and the clicked one, so several
-- "selection-changed" events arrive together. ctrl+click sends a single one.
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local BURST_MS = 120
local CLICK_EVENTS = 3          -- src/dtgtk/thumbtable.c, _do_select_single
local events, waiting = 0, false

-- the open photo, and the one selected beside it
local function open_and_other()
  local open, sel = photos.open(), dt.gui.selection()
  if not open or #sel ~= 2 then return end
  if sel[1].id == open.id then return open, sel[2] elseif sel[2].id == open.id then return open, sel[1] end
end

local function settle()
  turns.nap(BURST_MS)
  local n = events
  events, waiting = 0, false
  if n < CLICK_EVENTS or not dt.preferences.read(MODULE, "one_click", "bool") then return end
  local before, clicked = open_and_other()
  if not clicked then return end
  photos.show(clicked)
  -- only the new photo stays selected, unless another one was clicked in the meantime
  local _, other = open_and_other()
  if other and other.id == before.id then dt.gui.selection({ clicked }) end
end

local function on_selection()
  events = events + 1
  if not waiting then
    waiting = true
    turns.dispatch(settle)
  end
end

local running = false
local shortcut_on = false
local function start()
  if running then return end
  running = true
  dt.register_event(MODULE, "selection-changed", on_selection)
  turns.dispatch(function()
    turns.nap(5000)             -- registering a shortcut while darktable loads can crash it
    if running and not shortcut_on then
      shortcut_on = true
      dt.register_event(MODULE .. "_toggle", "shortcut",
        turns.callback(toggle), "lightroom show all panels")
    end
  end)
end
start()

local function destroy()
  running = false
  dt.gui.libs[MODULE].visible = false
  dt.destroy_event(MODULE, "selection-changed")
  if shortcut_on then
    dt.destroy_event(MODULE .. "_toggle", "shortcut")
    shortcut_on = false
  end
end

local function restart()
  start()
  -- the script manager calls this at every start. Darktable builds all panels again each time
  if not dt.gui.libs[MODULE].visible then dt.gui.libs[MODULE].visible = true end
end

script_data.toggle = toggle        -- used by tests/probe_layout.lua
script_data.showing_all = showing_all
script_data.destroy = destroy
script_data.destroy_method = "hide"
script_data.restart = restart
script_data.show = restart

return script_data
