--[[
  lightroom layout : switches between Lightroom's window and darktable's, shows only the
  photo on the whole screen, and opens a photo with one click on the strip in Edit.

  Part of darktable-light. What Lightroom doesn't have is made invisible by the style file
  (config/hide-darktable.css) as long as darktable's top bar is hidden. So this plugin only
  shows or hides that bar; F9, darktable's own command for it, works without any plugin.
  Which panels those are, their order and side: config/layout.conf, written into
  darktable's settings by scripts/apply.py.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local window = require "lightroom/lib/window"
local photos = require "lightroom/lib/photos"

local MODULE = "lightroom_layout"
local RULES = dt.configuration.config_dir .. "/lua/lightroom/layout.conf"

local script_data = {}
script_data.metadata = {
  name = "lightroom layout",
  purpose = "switch between Lightroom's window and darktable's; full screen; one click opens a photo in Edit",
  author = "darktable-light",
  help = "https://github.com/seeliang/darktable-light/blob/main/docs/lightroom-interface.md",
}

dt.preferences.register(MODULE, "one_click", "bool", "lightroom layout: one click opens a photo in Edit",
  "in the strip below the photo; ctrl+click still selects several. off = double click, like darktable", true)

local function command(path, effect) return dt.gui.action(path, 0, "", effect or "", 1) end
local function get(key, type) return dt.preferences.read(MODULE, key, type) end
local function put(key, type, value) dt.preferences.write(MODULE, key, type, value) end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- Lightroom's window or darktable's, remembered for the Library and for Edit
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

-- folded, and invisible while they are
local function hidden_panels(view)
  local out = {}
  local f = io.open(RULES)
  if not f then return out end
  for line in f:lines() do
    local v, panel, state = line:match("^(%w+)/([%w_]+)%s*=%s*(%w+)")
    if v == view and state == "hidden" then out[#out + 1] = panel end
  end
  f:close()
  return out
end

-- as it is now: darktable's own command (F9) changes it too, until the next view is opened
local function showing_all() return window.visible(window.TOP) end

-- as it should be
local function want_all(view)
  -- a part of ours doesn't run: then darktable's bars have to stay (guard.lua)
  local guard = window.plugin("guard")
  return get("all_" .. view, "bool") or (guard ~= nil and guard.broken() ~= nil)
end

local function show(view, all)
  window.show(window.TOP, all)
  window.show(window.FILTER, all)
  -- the triangles at the edges of the window
  if window.setting(window.path() .. "panels_collapse_controls") ~= all then command("global/panels/collapsing controls") end
  -- it can't be folded, and a plugin's own way of showing a panel empties the undo list
  if view == "darkroom" and dt.gui.libs.navigation.visible ~= all then command("views/darkroom/hide navigation thumbnail") end
end

local function toggle()
  local view = window.view()
  if not view or window.put_away() then return end
  local all = not showing_all()
  put("all_" .. view, "bool", all)
  if not all then
    local libs = dt.gui.libs
    for _, id in ipairs(hidden_panels(view)) do
      if window.setting("plugins/" .. view .. "/" .. id .. "/expanded") then
        pcall(function() libs[id].expanded = false end)      -- not in every darktable
      end
    end
  end
  show(view, all)
  dt.print(all and "all darktable panels" or "Lightroom's window")
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- only the photo, on the whole screen. darktable remembers both parts of that when it
-- closes, so what was done is written down and undone later
--   full  where it was switched on, + if the photo was made large for it; "" = off
--   away  where darktable still has all panels put away from it
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local PREVIEW = "views/lighttable/preview"

local function leave_full()
  local path, opened = get("full", "string"):match("^([^+]*)(%+?)$")
  put("full", "string", "")
  put("away", "string", path)
  command("global/fullscreen")
  return opened == "+"
end

local function bring_back()
  if get("away", "string") == "" or get("away", "string") ~= window.path() then return end
  put("away", "string", "")
  if window.put_away() then command("global/panels/all") end
end

local function full()
  local view = window.view()
  if not view then return end
  if get("full", "string") ~= "" then
    local opened = leave_full()
    bring_back()
    if opened and window.mode() == "detail" then command(PREVIEW, "off") end
    return
  end
  local opened = ""
  if view == "lighttable" and window.mode() ~= "detail" then
    command(PREVIEW, "on")
    turns.nap(300)
    if window.mode() ~= "detail" then return end             -- no photo
    opened = "+"
  end
  put("full", "string", window.path() .. opened)
  if not window.put_away() then command("global/panels/all") end
  command("global/fullscreen")
end

-- called when another view, or another way of showing photos, has opened
local function apply()
  local view = window.view()
  if not view then return end
  local was = get("full", "string")
  if was ~= "" and was:gsub("%+", "") ~= window.path() then leave_full() end
  bring_back()
  local all = want_all(view)
  if not window.put_away() and showing_all() ~= all then show(view, all) end
end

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
  if n < CLICK_EVENTS or not get("one_click", "bool") or window.view() ~= "darkroom" then return end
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

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- start, stop. Keys: config/shortcuts-lightroom.txt
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function one_by_one(f) return function() window.change(f) end end
toggle, full, apply = one_by_one(toggle), one_by_one(full), one_by_one(apply)

local function grid() window.open("grid") end

local SHORTCUTS = { ["lightroom show all panels"] = toggle, ["lightroom full screen"] = full, ["lightroom grid"] = grid }
local shortcuts_on = false

local function start()
  if script_data.alive then return end
  script_data.alive = true
  dt.register_event(MODULE, "selection-changed", on_selection)
  dt.register_event(MODULE, "view-changed", turns.callback(apply))
  turns.dispatch(function()
    turns.nap(1000)             -- by then every plugin is there
    apply()
    turns.nap(4000)             -- registering a shortcut while darktable loads can crash it
    if not script_data.alive or shortcuts_on then return end
    shortcuts_on = true
    for name, f in pairs(SHORTCUTS) do dt.register_event(name, "shortcut", turns.callback(f), name) end
  end)
end
start()

local function destroy()
  script_data.alive = false
  dt.destroy_event(MODULE, "selection-changed")
  dt.destroy_event(MODULE, "view-changed")
  if shortcuts_on then
    for name in pairs(SHORTCUTS) do dt.destroy_event(name, "shortcut") end
    shortcuts_on = false
  end
end

script_data.toggle = toggle     -- these four are used by the other plugins and the tests
script_data.showing_all = showing_all
script_data.full = full
script_data.apply = apply
script_data.destroy = destroy
script_data.destroy_method = "hide"
script_data.restart = start
script_data.show = start

return script_data
