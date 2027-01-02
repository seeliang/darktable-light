--[[
  editor: opens a photo in another program, with its edits, like Lightroom's "Edit in Photoshop".

  The program gets a copy beside the original, <name>-Edit.tif (16 bit). It is in the library at
  once, in a stack with the original. When the program has saved it, darktable shows it anew.

  Which program: the one chosen in darktable's preferences (Lua options), or the first of
  PROGRAMS that is installed. Windows only.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local window = require "lightroom/lib/window"

local MODULE = "lightroom_bar"
local LOOK_MS = 3000           -- how often a copy is looked at: did the program save it?
local CLICK_S = 5              -- or not more often than this, when it's clicked
local SAMPLES, PIECE = 64, 256
local MAX_COPIES = 50          -- of one photo

dt.preferences.register(MODULE, "editor", "file", "lightroom bar: program for \"Edit in\" (ctrl+shift+E)",
  "a photo opens in this program with its edits, as a TIFF. empty: Photoshop, Affinity or GIMP,\nwhichever is installed", "")

local PROGRAMS = {}            -- name and file below "Program Files"
for year = 2035, 2018, -1 do PROGRAMS[#PROGRAMS + 1] = { "Photoshop", "Adobe\\Adobe Photoshop " .. year .. "\\Photoshop.exe" } end
for _, p in ipairs({ { "Affinity", "Affinity\\Affinity\\Affinity.exe" }, { "Affinity Photo", "Affinity\\Photo 2\\Photo.exe" },
                     { "GIMP", "GIMP 3\\bin\\gimp-3.exe" }, { "GIMP", "GIMP 2\\bin\\gimp-2.10.exe" } }) do PROGRAMS[#PROGRAMS + 1] = p end

local M = {}

-- a plugin can open a file on Windows only if its name has nothing but English letters
local function plain(path) return not path:find("[\128-\255]") end
local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close() end
  return f ~= nil
end

-- name and file of the program, or nil
function M.program()
  local chosen = dt.preferences.read(MODULE, "editor", "file") or ""
  if chosen ~= "" then return (chosen:match("([^/\\]+)$"):gsub("%.%a+$", "")), chosen end
  local root = os.getenv("ProgramFiles") or "C:\\Program Files"
  for _, p in ipairs(PROGRAMS) do
    if exists(root .. "\\" .. p[2]) then return p[1], root .. "\\" .. p[2] end
  end
end

-- runs a command file, which Windows lets use every name, and gives back what it wrote to ANSWER.
-- A black window flashes up
local function quoted(s) return '"' .. s:gsub("%%", "%%%%") .. '"' end
local function command_file(lines)
  local dir = plain(dt.configuration.tmp_dir) and dt.configuration.tmp_dir or os.getenv("ProgramData")
  local script, answer = dir .. "\\lightroom_edit_in.bat", dir .. "\\lightroom_edit_in.txt"
  os.remove(answer)
  local f = io.open(script, "w")
  if not f then return end
  f:write("@echo off\nchcp 65001>nul\nset " .. quoted("ANSWER=" .. answer) .. "\n" .. lines)
  f:close()
  dt.control.execute('"' .. script .. '"')
  os.remove(script)
  f = io.open(answer)
  local said = f and f:read("n")
  if f then f:close() os.remove(answer) end
  return said
end

-- moves the picture beside the original, under the first free name, and starts the program
local function hand_over(picture, base, program)
  local function name(n) return base .. (n > 1 and "-" .. n or "") .. ".tif" end
  local lines = {}
  for n = 1, MAX_COPIES do
    local file = quoted(name(n))
    lines[n] = string.format('if not exist %s move /y %s %s >nul && (>"%%ANSWER%%" echo %d) && start "" %s %s && exit /b\n',
      file, quoted(picture), file, n, quoted(program), file)
  end
  local n = command_file(table.concat(lines))
  return n and name(n)
end

-- a plugin can't ask when a file was changed, so a few pieces of it are compared
local function fingerprint(path)
  local f = io.open(path, "rb")
  if not f then return end
  local size, parts = f:seek("end"), {}
  for i = 0, SAMPLES - 1 do
    f:seek("set", size * i // SAMPLES)
    parts[#parts + 1] = f:read(PIECE) or ""
  end
  f:close()
  return size .. table.concat(parts)
end

-- the same for a name that only Windows itself can open: when it was saved
local function saved_at(path)
  return command_file("set " .. quoted("COPY=" .. path) .. "\n"
    .. 'powershell -NoProfile -Command "(Get-Item -LiteralPath $env:COPY).LastWriteTimeUtc.Ticks" >"%ANSWER%"\n')
end

-- when darktable reads a new file for the first time, it also writes back the stars the photo had
-- when it began. So it reads the file before the photo gets its stars
local function add(path)
  local photo = dt.database.import(path)
  turns.outside(pcall, function() photo:generate_cache(false, 0, 0) end)
  return photo
end

local copies, watching = {}, false
local KEEP = { "rating", "red", "yellow", "green", "blue", "purple", "title", "description", "creator", "publisher", "rights", "notes" }

-- darktable keeps the old picture in its memory as long as the photo is in the library. So the copy
-- is taken out and added again, with all it had; its file stays. Gives back whether that's done
local function show_anew(c)
  local old, open = c.photo, photos.open()
  if open and open.id == old.id then return false end             -- when it's closed
  for _, other in ipairs(old:get_group_members()) do               -- versions share the file
    if other.id ~= old.id and other.filename == old.filename and other.path == old.path then return true end
  end
  -- its edits come back from the file beside it
  if old.is_altered and dt.preferences.read("darktable", "write_sidecar_files", "string") == "never" then return true end
  local had, tags, leader, selected = {}, dt.tags.get_tags(old), old.group_leader, dt.gui.selection()
  for _, k in ipairs(KEEP) do had[k] = old[k] end
  copies[old.id] = nil
  old:delete()
  local new = add(c.path)
  for k, v in pairs(had) do new[k] = v end
  for _, tag in ipairs(tags) do
    if not tag.name:find("^darktable|") then dt.tags.attach(tag, new) end
  end
  if leader.id ~= old.id then new:group_with(leader) end
  for i, photo in ipairs(selected) do
    if photo.id == old.id then selected[i] = new dt.gui.selection(selected) break end
  end
  c.photo, copies[new.id] = new, c
  return true
end

local function watch(photo, path)
  copies[photo.id] = { photo = photo, path = path, print = fingerprint(path), looked = os.time() }
  if not copies[photo.id].print then copies[photo.id].time = turns.outside(saved_at, path) end
  if watching then return end
  watching = true
  turns.dispatch(function()
    while true do
      turns.nap(LOOK_MS)
      local list = {}
      for _, c in pairs(copies) do list[#list + 1] = c end
      for _, c in ipairs(list) do
        local now = c.print and turns.outside(fingerprint, c.path)
        if now and now ~= c.print then c.print, c.changed = now, true end
        if c.changed then c.changed = not show_anew(c) end
      end
    end
  end)
end

-- a copy that can't be read from here is looked at when it's clicked
dt.register_event("lightroom_editor", "selection-changed", turns.callback(function()
  if not next(copies) then return end
  for _, photo in ipairs(photos.chosen() or {}) do
    local c = copies[photo.id]
    if c and not c.print and os.time() - c.looked > CLICK_S then
      c.looked = os.time()
      local now = turns.outside(saved_at, c.path)
      if now and now ~= c.time then c.time, c.changed = now, true end
    end
  end
end))

function M.open()
  local photo = photos.open() or (photos.chosen() or {})[1]        -- open() also saves the latest edits
  if not photo then dt.print("select a photo first") return end
  local name, program = M.program()
  if not program then
    dt.print("no program found. Choose one in Darktable's preferences > Lua options:\nprogram for \"Edit in\"")
    return
  end
  dt.print("making a copy of " .. photo.filename .. " for " .. name .. "...")
  local format = dt.new_format("tiff")
  format.bpp = 16
  format.max_width, format.max_height = 0, 0
  local picture = dt.configuration.tmp_dir .. "\\lightroom_edit_in.tif"
  local base = photo.path .. "\\" .. photo.filename:gsub("%.[^.]+$", "") .. "-Edit"
  local file = turns.outside(function()
    return format:write_image(photo, picture, false) and hand_over(picture, base, program)
  end)
  if not file then dt.print("couldn't make a copy beside " .. photo.filename) return end
  local copy = add(file)
  copy:group_with(photo)
  copy.rating = photo.rating
  watch(copy, file)
  local albums = window.plugin("collections")
  if albums then albums.refresh() end                      -- one photo more
  return copy, file
end

return M
