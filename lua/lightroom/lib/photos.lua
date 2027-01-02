--[[
  photos: the photos the lightroom plugins work with, asked for in darktable's window thread.

    chosen()       the photos darktable's commands act on: the selected ones in the grid, the
                   open one in Edit and Detail, the one you clicked in Compare
    open()         the photo that is open in Edit, or nil
    show(photo)    opens another photo in Edit. Does nothing if Edit is closed by then
    leaving()      set by the Edit panel: called before another photo or view opens from here

  Nothing else can happen in the window while its thread answers. That matters:
  - When Edit has just been closed, display_image() answers with a photo number 0. Asking that
    one for anything, even its name, crashes darktable.
  - dt.gui.action_images is made in the plugin's own thread, which throws the old list away.
    The window may be reading it at that moment.
  darktable runs only its own functions in that thread. One of them asks a table for its
  length, and a table can answer that with a function.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"

local M = {}
local asker = dt.new_widget("entry"){}         -- never shown

local function in_window_thread(f)
  local answer
  local question = setmetatable({}, { __len = function()
    answer = f()
    return 0
  end })
  pcall(function() asker.completion = question end)
  return answer
end

-- f, if Edit is open
local function in_edit(f)
  return in_window_thread(function()
    local view = dt.gui.current_view()
    return view and view.id == "darkroom" and f() or nil
  end)
end

function M.chosen()
  return in_window_thread(function() return dt.gui.action_images end) or dt.gui.action_images
end

function M.open()
  return in_edit(function() return dt.gui.views.darkroom.display_image() end)
end

M.leaving = function() end

function M.show(photo)
  M.leaving()
  in_edit(function() return dt.gui.views.darkroom.display_image(photo) end)
end

return M
