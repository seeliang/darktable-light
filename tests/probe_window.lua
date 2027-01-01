-- The Lightroom window (specs/002-lightroom-window), run by tests/run-window-probe.sh
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, wait, act = T.check, T.wait, T.act
local function plugin(name) return package.loaded["lightroom/" .. name] end
local function select(...) local l = {} for _, n in ipairs({ ... }) do l[#l + 1] = T.photo(n) end dt.gui.selection(l) wait(400) end

local parts = {}

-- stars and labels next to a busy panel: each of them could freeze darktable
function parts.freeze()
  local turns = require "lightroom/lib/turns"
  local function star(n) turns.alone(act, "views/thumbtable/rating", ({ "one", "two", "three", "four", "five" })[n]) end
  local function label(color) turns.alone(act, "views/thumbtable/color label", color) end
  local light for _, s in ipairs(plugin("basic_plus").panel.sections) do if s.name == "light" then light = s end end
  T.edit("lake-1")
  local busy, rounds = true, 60
  turns.dispatch(function()
    while busy do light.controls[1].widget.value = math.random(-20, 20) / 10 turns.nap(60) end
  end)
  local started = os.time()
  for i = 1, rounds do
    star(i % 5 + 1)
    label(({ "red", "green", "blue" })[i % 3 + 1])
    if i % 20 == 0 then T.log("", i .. " rounds", os.time() - started .. " s") end
  end
  check("stars and labels next to a moving slider", true)
  busy = false wait(500)
  for _, where in ipairs({ "Edit", "the Library" }) do
    if where == "the Library" then T.library() select("lake-1", "lake-2") end
    for i = 1, 20 do dt.control.dispatch(star, i % 5 + 1) wait(50) end       -- the last one is 1
    dt.control.dispatch(star, 4)
    wait(3000) check("21 quick presses in " .. where, T.photo("lake-1").rating == 4, T.photo("lake-1").rating)
  end
end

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
