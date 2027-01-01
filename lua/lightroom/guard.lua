--[[
  lightroom guard : brings darktable's own bars back if the Lightroom ones don't run.

  Part of darktable-light. darktable's top bar is hidden by a setting, and the style file
  makes its other buttons invisible as long as it is. If a plugin that replaces them is
  missing, broken or switched off, this shows the top bar, and with it everything else.

  Nothing in here may depend on another file of ours.
]]

local dt = require "darktable"

local NEEDED = { "bar", "basic_plus", "layout" }
local START_MS = 6000          -- the script manager starts the plugins one after the other
local LOOK_MS = 3000

local script_data = {}
script_data.metadata = {
  name = "lightroom guard",
  purpose = "show darktable's own bars if the lightroom ones don't run",
  author = "darktable-light",
  help = "https://github.com/seeliang/darktable-light/blob/main/docs/lightroom-interface.md",
}

-- the first one that doesn't run, or nil
local function broken()
  for _, name in ipairs(NEEDED) do
    local plugin = package.loaded["lightroom/" .. name]
    if type(plugin) ~= "table" or not plugin.alive then return name end
  end
end

-- asking for this while darktable closes crashes it (lib/turns.lua, closing)
local function visible(panel) return dt.control.ending or dt.gui.panel_visible(panel) end

local told = false
local function show_bars(name)
  if dt.control.ending then return end
  local view = dt.gui.current_view()
  if not view or (view.id ~= "lighttable" and view.id ~= "darkroom") then return end
  if visible("DT_UI_PANEL_TOP") then return end
  -- these switch a bar on or off (not dt.gui.panel_show: see lib/window.lua)
  dt.gui.action("global/panels/header", 0, "", "", 1)
  if not visible("DT_UI_PANEL_CENTER_TOP") then dt.gui.action("global/panels/top toolbar", 0, "", "", 1) end
  if not told then
    told = true
    dt.print("lightroom " .. name .. " isn't running, so here are darktable's own bars")
  end
end

local function watch()
  dt.control.sleep(START_MS)
  while script_data.alive and not dt.control.ending do
    local name = broken()
    if name then
      -- the ones that do run take turns when they talk to the window (lib/turns.lua)
      local turns = package.loaded["lightroom/lib/turns"]
      if type(turns) == "table" then turns.dispatch(show_bars, name) else show_bars(name) end
    else
      told = false
    end
    dt.control.sleep(LOOK_MS)
  end
end

local function start()
  if script_data.alive then return end
  script_data.alive = true
  dt.control.dispatch(watch)
end
start()

script_data.broken = broken
script_data.destroy = function() script_data.alive = false end
script_data.destroy_method = "hide"
script_data.restart = start
script_data.show = start

return script_data
