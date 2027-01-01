-- The Lightroom window (specs/002-lightroom-window), run by tests/run-window-probe.sh
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, wait = T.check, T.wait
local function select(...) local l = {} for _, n in ipairs({ ... }) do l[#l + 1] = T.photo(n) end dt.gui.selection(l) wait(400) end

local parts = {}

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

T.run(parts)
