--[[
  style_file: a photo's edits as text, and text as a style of darktable's.

    style_file.read(photo)      the text of a style with the photo's whole history, or nil and why not
    style_file.folder()         a folder that Lua and darktable both can open

  A plugin can't ask darktable for the edits of a photo. But it can make a style of them, write
  that to a file and read it.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"

local M = {}
local made = 0

-- On Windows Lua can't open a folder with letters such as é in its name, and a user's own folders
-- can have them
function M.folder()
  local dir = dt.configuration.tmp_dir
  if dt.configuration.running_os == "windows" and dir:find("[\128-\255]") then dir = os.getenv("ProgramData") or dir end
  return dir
end

function M.read(photo)
  made = made + 1
  local work, dir = "lightroom_work_" .. os.time() .. "_" .. made, M.folder()
  local style = dt.styles.create(photo, work, "")
  if not style then return nil, "darktable couldn't read this photo's edits" end
  dt.styles.export(style, dir, true)
  dt.styles.delete(style)
  os.remove(dt.configuration.config_dir .. "/styles/" .. work .. ".dtstyle")            -- darktable keeps a copy of each style here
  local path = dir .. "/" .. work .. ".dtstyle"
  local f = io.open(path, "rb")
  local text = f and f:read("a")
  if f then f:close() end
  os.remove(path)
  if not text then return nil, "no access to " .. dir end
  return text
end

return M
