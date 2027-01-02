--[[
  window: which parts of darktable's window are visible, for the lightroom plugins.

  darktable keeps this per view, and in the Library also per way of showing photos.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"

local M = {
  TOP = "DT_UI_PANEL_TOP",                     -- logo and view switch. The style file looks at it:
                                               -- hidden = Lightroom's window, visible = darktable's
  FILTER = "DT_UI_PANEL_CENTER_TOP",
  LEFT = "DT_UI_PANEL_LEFT",
  RIGHT = "DT_UI_PANEL_RIGHT",
  FILMSTRIP = "DT_UI_PANEL_BOTTOM",
}

local PREVIEW = "views/lighttable/preview"
local GRID = 1                                 -- plugins/lighttable/layout; 2 and 3 are culling

function M.setting(key, type) return dt.preferences.read("darktable", key, type or "bool") end

-- "lighttable", "darkroom", or nil in darktable's other views
function M.view()
  local v = turns.view()
  v = v and v.id
  return (v == "lighttable" or v == "darkroom") and v or nil
end

-- "grid", "compare", "detail", "edit", or nil
function M.mode()
  local v = M.view()
  if v ~= "lighttable" then return v and "edit" end
  if dt.gui.action(PREVIEW, 0, "", "", "") == 1 then return "detail" end
  local layout = M.setting("plugins/lighttable/layout", "integer")
  return layout == GRID and "grid" or layout > GRID and "compare" or nil
end

function M.visible(panel)
  turns.closing()
  return dt.gui.panel_visible(panel)
end

-- where darktable keeps the state of the open view
function M.path()
  local v = M.view()
  if v ~= "lighttable" then return v and "darkroom/ui/0/" end
  return "lighttable/ui/" .. (M.mode() == "detail" and "preview" or M.setting("plugins/lighttable/layout", "integer")) .. "/"
end

-- darktable's Tab key, or our full screen, has put every panel away
function M.put_away() return M.setting(M.path() .. "panel_collaps_state", "integer") ~= 0 end

-- darktable's commands for its window flip something. Two jobs that look and flip at the same
-- moment would cancel each other out, so they do it one after the other, in here
local holder
function M.change(f, ...)
  local me = coroutine.running()
  if holder == me then return f(...) end
  while holder do turns.nap(10) end
  holder = me
  local result = table.pack(pcall(f, ...))
  holder = nil
  if not result[1] then error(result[2], 0) end
  return table.unpack(result, 2, result.n)
end

-- darktable's own switches. Not dt.gui.panel_show and panel_hide: darktable runs those
-- outside its window thread, and that crashes it now and then
local SWITCH = { [M.TOP] = "header", [M.FILTER] = "top toolbar", [M.LEFT] = "left", [M.RIGHT] = "right",
                 [M.FILMSTRIP] = "filmstrip and timeline" }

-- not while everything is put away: darktable would save all other panels as hidden
function M.show(panel, on)
  M.change(function()
    if M.put_away() or M.visible(panel) == on then return end
    dt.gui.action("global/panels/" .. SWITCH[panel], 0, "", "", 1)
  end)
end

-- opens "grid", "compare" or "detail" in the Library, from any of darktable's views
function M.open(mode)
  M.change(function()
    local now = M.mode()
    if now == mode then return end
    if M.view() ~= "lighttable" then
      turns.view(dt.gui.views.lighttable)
      turns.nap(300)
      now = M.mode()
    end
    if now == "detail" and mode ~= "detail" then
      dt.gui.action(PREVIEW, 0, "", "off", 1)
      turns.nap(100)
      now = M.mode()
    end
    if now == mode then return end
    if mode == "detail" then dt.gui.action(PREVIEW, 0, "", "on", 1)
    elseif mode == "compare" then dt.gui.action("views/lighttable/toggle culling mode", 0, "", "", 1)
    else dt.gui.action("views/lighttable/toggle filemanager layout", 0, "", "", 1) end
  end)
end

-- Edit. As long as the Library shows photos in Compare, darktable keeps the one clicked there as
-- the chosen one, also while Edit is open: stars, labels and Copy would go to that photo, not to
-- the open one. Compare can only be left while the Library is open, so Edit opens from the grid
local function in_compare() return M.setting("plugins/lighttable/layout", "integer") > GRID end

local function open_from_grid(photo)
  dt.gui.selection({ photo })
  dt.gui.action("views/lighttable/toggle filemanager layout", 0, "", "", 1)
  turns.nap(100)
  turns.view(dt.gui.views.darkroom)
end

-- opens the chosen photo in Edit, and the first selected one from Compare without a click
function M.edit()
  M.change(function()
    local mode = M.mode()
    if not mode or mode == "edit" then return end
    local photo = photos.chosen()[1] or mode == "compare" and dt.gui.selection()[1]
    if not photo then dt.print("select a photo first")
    elseif in_compare() then open_from_grid(photo)
    else turns.view(dt.gui.views.darkroom) end
  end)
end

-- darktable's own double click in Compare opens Edit without that. The chosen photo is right until
-- another one opens; then Edit is opened once more
dt.register_event("lightroom_window", "darkroom-image-loaded", turns.callback(function()
  if not in_compare() then return end
  turns.nap(400)                               -- a snapshot of the photo may be under way
  M.change(function()
    local photo, chosen = photos.open(), photos.chosen()[1]
    if not photo or not in_compare() or chosen and chosen.id == photo.id then return end
    turns.view(dt.gui.views.lighttable)
    open_from_grid(photo)
  end)
end))

-- another of our plugins, if it runs
function M.plugin(name)
  local p = package.loaded["lightroom/" .. name]
  return type(p) == "table" and p.alive and p or nil
end

return M
