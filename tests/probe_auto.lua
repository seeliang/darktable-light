-- Auto button test: tests/run.sh auto [FOLDER PHOTO...] (or auto_stress)
-- Writes before_N.png / after_N.png of the whole window for looking at.
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, shot, wait, log = T.check, T.shot, T.wait, T.log

local PATHS = { "exposure/exposure", "agx/curve/contrast", "contrastntexture/highlights", "contrastntexture/shadows", "agx/white relative exposure", "agx/black relative exposure", "colorbalancergb/global vibrance", "colorbalancergb/global saturation" }
local function values() local t = {} for i, p in ipairs(PATHS) do t[i] = string.format("%.3f", dt.gui.action("iop/" .. p, 1, "value", "set", "")) end return table.concat(t, " ") end
local function show(m) local t = {} for i, p in ipairs({ 0.5, 5, 50, 95, 99.5 }) do t[i] = string.format("%.0f", m(p)) end return table.concat(t, " ") end
local function on(m) return dt.gui.action("iop/" .. m, 1, "enable", "", "") == 1 end
local function tags(img) local t = {} for i, g in ipairs(dt.tags.get_tags(img)) do t[i] = g.name end return table.concat(t, ",") end

local parts = {}

function parts.stress()
  local P = require("lightroom/basic_plus").panel
  local db = dt.database
  T.edit(db[1].filename)
  local neutral, done = values(), 0
  for _ = 1, 3 do if P.auto() then done = done + 1 end end
  check("3 Autos without a pause", done == 3, done)
  -- open another photo while Auto runs; first without Auto, to compare
  for _, with in ipairs({ false, true }) do
    local bad, stopped, n = 0, 0, 0
    for i = with and 4 or 1, with and #db - 1 or 3 do
      local from, to = db[i], db[i + 1]
      dt.gui.views.darkroom.display_image(from) wait(1500)
      local finished, result = not with, nil
      if with then dt.control.dispatch(function() result = P.auto() finished = true end) end
      wait(200 + 230 * (i % 6))
      dt.gui.views.darkroom.display_image(to)
      for _ = 1, 60 do if finished then break end wait(100) end
      wait(800)
      n = n + 1
      if not result then stopped = stopped + 1 end
      if values() ~= neutral then bad = bad + 1 log("note", "photo " .. i + 1, values()) end
    end
    check(with and "switching photos stops Auto, new photo untouched" or "switching without Auto, new photo untouched", bad == 0 and stopped > 0, n .. " switches, " .. stopped .. " stopped, " .. bad .. " changed")
  end
end

function parts.auto()
  local P = require("lightroom/basic_plus").panel
  for i, img in ipairs(dt.database) do
    dt.gui.views.darkroom.display_image(img)
    if i == 1 then dt.gui.current_view(dt.gui.views.darkroom) end
    wait(2500)
    local stamp, start, before = tags(img), values(), P.measure()
    if not before then check("photo can be measured", false) break end
    shot("before_" .. i)
    local t = os.time()
    local v = P.auto()
    t = os.time() - t
    if not v then check("auto finishes", false) break end
    local after = P.measure()
    log("photo " .. i, "from " .. show(before), "to " .. show(after), string.format("E%+.2f C%+d H%+d S%+d W%+d B%+d V%+d Sa%+d", v.exposure, v.contrast, v.highlights, v.shadows, v.whites, v.blacks, v.vibrance or 0, v.saturation or 0), t .. " s")
    wait(1200) shot("after_" .. i)
    local mid0, mid1 = before(50), after(50)
    check("middle no further from 47", math.abs(mid1 - 47) <= math.abs(mid0 - 47) + 4, string.format("%.0f -> %.0f", mid0, mid1))
    check("not blown out", after(95) < 95 and after(99.5) < 99.7 or after(99.5) <= before(99.5) + 0.5, string.format("%.1f", after(99.5)))
    if not img.is_raw then check("jpg gets no tone mapper", not on("agx") and not on("filmicrgb")) end
    if i == 1 then
      check("leaves no export mark", not tags(img):find("exported"), stamp .. " -> " .. tags(img))
      local once = values()
      P.auto() check("pressing again gives the same", values() == once, values())
      local n = 0
      while values() ~= start and n < 30 do n = n + 1 T.tap("u" .. n, "key", "0x7B", 1) wait(300) end
      check("undo goes back to the start", values() == start, n .. " presses for two Autos")
    end
  end
end

T.run(parts)
