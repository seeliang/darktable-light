--[[
  panorama: makes one wide photo out of several that overlap, like Lightroom's Photo Merge.

  darktable can't do that, but the free program Hugin can, and its tools also work without its
  window. They get a copy of each photo with its edits (TIFF, 16 bit) and make <name>-Pano.tif
  beside the first one. It runs in the background: a black window waits in the taskbar.

  Hugin isn't part of this. It's found by itself where its installer puts it. Windows only.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local window = require "lightroom/lib/window"
local style_file = require "lightroom/lib/style_file"

local LOOK_MS = 500
local MOST = 30                -- photos in one panorama
local MAX_NAMES = 50           -- <name>-Pano.tif, <name>-Pano-2.tif ...
local WHERE = "hugin.sourceforge.io"
local PREFIX = "lightroom_"    -- of the files in the temporary folder

local M = { stop = function() end }
local busy = false

local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close() end
  return f ~= nil
end

-- the folder with Hugin's tools, or nil
function M.hugin()
  for _, root in ipairs({ os.getenv("ProgramW6432") or false, os.getenv("ProgramFiles") or false, "C:\\Program Files",
                          (os.getenv("LOCALAPPDATA") or "") .. "\\Programs" }) do
    if root and exists(root .. "\\Hugin\\bin\\hugin_executor.exe") then return root .. "\\Hugin\\bin" end
  end
end

-- what the tools do, one after the other. Each says which step it is, for the progress bar
local STEPS = {
  { 10, '"%BIN%\\pto_gen.exe" -o PREFIXpano.pto FILES' },
  { 20, '"%BIN%\\cpfind.exe" --multirow -o PREFIXpano.pto PREFIXpano.pto' },                     -- the same places in two photos
  { 40, '"%BIN%\\cpclean.exe" -o PREFIXpano.pto PREFIXpano.pto' },
  { 45, '"%BIN%\\checkpto.exe" PREFIXpano.pto', problem = "apart" },                    -- each photo overlaps another one
  { 50, '"%BIN%\\linefind.exe" -o PREFIXpano.pto PREFIXpano.pto', may_fail = true },             -- upright lines keep it level
  { 55, '"%BIN%\\autooptimiser.exe" -a -m -l -s -o PREFIXpano.pto PREFIXpano.pto' },
  { 60, '"%BIN%\\pano_modify.exe" --canvas=AUTO --crop=AUTO -o PREFIXpano.pto PREFIXpano.pto' },
  { 65, '"%BIN%\\hugin_executor.exe" --stitching --prefix=PREFIXresult PREFIXpano.pto' },
}

local function quoted(s) return '"' .. s:gsub("%%", "%%%%") .. '"' end

-- the command file. Windows lets it use every name; Lua can't open all of them
local function script(bin, count, base)
  local files, lines = {}, {}
  for i = 1, count do files[i] = PREFIX .. i .. ".tif" end
  local function add(text) lines[#lines + 1] = (text:gsub("PREFIX", PREFIX)) end
  add('@echo off\nchcp 65001>nul\ntitle Panorama\ncd /d "%~dp0"\nset ' .. quoted("BIN=" .. bin))
  add("call :make >PREFIXlog.txt 2>&1\nexit\n:make")
  for _, s in ipairs(STEPS) do
    add("if exist PREFIXstop.txt goto stopped\n>PREFIXstate.txt echo " .. s[1])
    add(s[2]:gsub("FILES", table.concat(files, " ")) .. (s.may_fail and "" or " || goto " .. (s.problem or "failed")))
  end
  add("if exist PREFIXstop.txt goto stopped\nif not exist PREFIXresult.tif goto failed")
  for n = 1, MAX_NAMES do
    local name = quoted(base .. (n > 1 and "-" .. n or "") .. ".tif")
    lines[#lines + 1] = string.format("if not exist %s move /y %sresult.tif %s && (>%sstate.txt echo done %d) && exit /b", name, PREFIX, name, PREFIX, n)
  end
  for _, word in ipairs({ "failed", "apart", "stopped" }) do add(":" .. word .. "\n>PREFIXstate.txt echo " .. word .. "\nexit /b") end
  return table.concat(lines, "\n") .. "\n"
end

local function read(path)
  local f = io.open(path, "rb")
  local text = f and f:read("a") or ""
  if f then f:close() end
  return text
end

-- exports the photos and waits for the tools. Gives back the new file, or nil and what went wrong
local function make(list, bin, base, job)
  local work = style_file.folder():gsub("/", "\\") .. "\\" .. PREFIX
  local function clean()
    for i = 1, MOST do os.remove(work .. i .. ".tif") end
    for _, name in ipairs({ "pano.pto", "state.txt", "log.txt", "over.txt", "stop.txt", "make.bat", "result.tif" }) do os.remove(work .. name) end
  end
  local function wanted() return turns.job(function() return job.valid end) end
  local function progress(x) turns.job(function() if job.valid then job.percent = x end end) end
  local function done(file, problem) clean() return file, problem end
  clean()
  local format = dt.new_format("tiff")
  format.bpp = 16
  format.max_width, format.max_height = 0, 0
  for i, photo in ipairs(list) do
    if not wanted() then return done(nil, "stopped") end
    if not format:write_image(photo, work .. i .. ".tif", false) then return done(nil, "failed") end
    progress(0.4 * i / #list)
  end
  local f = io.open(work .. "make.bat", "w")
  if not f then return done(nil, "failed") end
  f:write(script(bin, #list, base)) f:close()
  dt.control.execute('start "Panorama" /min "' .. work .. 'make.bat"')
  local asked = false
  while true do
    dt.control.sleep(LOOK_MS)
    if not asked and (dt.control.ending or not wanted()) then
      asked = io.open(work .. "stop.txt", "w")                 -- it stops before the next tool
      if asked then asked:close() end
    end
    if dt.control.ending then return nil, "stopped" end
    -- a file that is open can't be renamed: if this one can, the tools have finished, or someone closed the window
    local over = os.rename(work .. "log.txt", work .. "over.txt")
    local state = read(work .. "state.txt")
    local n, word = state:match("^done (%d+)"), state:match("^%a+")
    if over and n then return done(base .. (n ~= "1" and "-" .. n or "") .. ".tif") end
    if over then
      dt.print_log("panorama: " .. read(work .. "over.txt"):sub(-3000))
      return done(nil, word or "stopped")
    end
    progress(0.4 + 0.6 * (tonumber(state:match("^%d+")) or 0) / 100)
  end
end

-- the albums all of these photos are in
local function shared_tags(list)
  local count, shared = {}, {}
  for _, photo in ipairs(list) do
    for _, tag in ipairs(dt.tags.get_tags(photo)) do
      if tag.name:find("^Collections|") then count[tag.name] = (count[tag.name] or 0) + 1 if count[tag.name] == #list then shared[#shared + 1] = tag end end
    end
  end
  return shared
end

local PROBLEM = { failed = "Hugin couldn't make a panorama of these photos",
                  apart = "these photos don't overlap enough for a panorama",
                  stopped = "the panorama was stopped" }

function M.merge()
  if window.view() ~= "lighttable" then dt.print("select the photos in the Library first") return end
  local list = {}
  for _, photo in ipairs(photos.chosen() or {}) do list[#list + 1] = photo end
  if #list < 2 then dt.print("select two or more photos that overlap") return end
  if #list > MOST then dt.print("a panorama can have up to " .. MOST .. " photos") return end
  local bin = M.hugin()
  if not bin then dt.print("a panorama needs the free program Hugin: " .. WHERE .. "\nInstall it, then try again") return end
  if busy then dt.print("a panorama is being made already") return end
  busy = true
  table.sort(list, function(a, b) return a.filename < b.filename end)
  local first, albums = list[1], shared_tags(list)
  dt.print("making a panorama of " .. #list .. " photos...")
  local job = dt.gui.create_job("panorama", true, function(j) j.valid = false end)
  M.stop = function() job.valid = false end
  local ok, file, problem = pcall(turns.outside, make, list, bin, first.path .. "\\" .. first.filename:gsub("%.[^.]+$", "") .. "-Pano", job)
  busy = false
  if job.valid then job.valid = false end
  if not ok then dt.print(PROBLEM.failed) error(file, 0) end
  if not file then dt.print(PROBLEM[problem] or PROBLEM.failed) return nil, problem end
  local photo = dt.database.import(file)
  for _, tag in ipairs(albums) do dt.tags.attach(tag, photo) end
  local panel = window.plugin("collections")
  if panel then panel.refresh() end
  if window.view() == "lighttable" then dt.gui.selection({ photo }) end
  dt.print("the panorama is ready: " .. photo.filename)
  return photo, file
end

return M
