-- Auto button test: PROBE=auto tests/run-layout-probe.sh FOLDER PHOTO...
-- Writes before_N.png / after_N.png of the whole window for looking at.
local dt = require "darktable"
local dir = dt.configuration.config_dir
local out = io.open(dir .. "/probe.txt", "w")
local function log(...) local t = {} for _, v in ipairs({ ... }) do t[#t + 1] = tostring(v) end out:write(table.concat(t, "\t"), "\n") out:flush() end
local function check(name, ok, info) log(ok and "PASS" or "FAIL", name, info or "") end
local function wait_for(kind, n) for _ = 1, 40 do dt.control.sleep(250) local f = io.open(dir .. "/" .. kind .. "_" .. n) if f then f:close() return end end end
local function shot(n) io.open(dir .. "/shot_" .. n, "w"):close() wait_for("done", n) end
local function undo(n, times)
  local f = io.open(dir .. "/tap_" .. n .. ".tmp", "w") f:write("key 0x7B ", times, " ") f:close()    -- F12: undo
  os.rename(dir .. "/tap_" .. n .. ".tmp", dir .. "/tap_" .. n) wait_for("tapped", n)
end
local PATHS = { "exposure/exposure", "agx/curve/contrast", "contrastntexture/highlights", "contrastntexture/shadows", "agx/white relative exposure", "agx/black relative exposure" }
local function values() local t = {} for i, p in ipairs(PATHS) do t[i] = string.format("%.3f", dt.gui.action("iop/" .. p, 1, "value", "set", "")) end return table.concat(t, " ") end
local function show(m) local t = {} for i, p in ipairs({ 0.5, 5, 50, 95, 99.5 }) do t[i] = string.format("%.0f", m(p)) end return table.concat(t, " ") end
local function on(m) return dt.gui.action("iop/" .. m, 1, "enable", "", "") == 1 end
local function tags(img) local t = {} for i, g in ipairs(dt.tags.get_tags(img)) do t[i] = g.name end return table.concat(t, ",") end
dt.preferences.register("probe", "part", "string", "probe part", "", "panels")
dt.control.dispatch(function()
  local ok, err = pcall(function()
    dt.control.sleep(6000)
    log("BEGAN")
    local P = require("lightroom/basic_plus").panel
    if dt.preferences.read("probe", "part", "string") == "stress" then
      local db = dt.database
      dt.gui.views.darkroom.display_image(db[1]) dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(2500)
      local neutral, done = values(), 0
      for _ = 1, 3 do if P.auto() then done = done + 1 end end
      check("3 Autos without a pause", done == 3, done)
      -- open another photo while Auto runs; first without Auto, to compare
      for _, with in ipairs({ false, true }) do
        local bad, stopped, n = 0, 0, 0
        for i = with and 4 or 1, with and #db - 1 or 3 do
          local from, to = db[i], db[i + 1]
          dt.gui.views.darkroom.display_image(from) dt.control.sleep(1500)
          local finished, result = not with, nil
          if with then dt.control.dispatch(function() result = P.auto() finished = true end) end
          dt.control.sleep(200 + 230 * (i % 6))
          dt.gui.views.darkroom.display_image(to)
          for _ = 1, 60 do if finished then break end dt.control.sleep(100) end
          dt.control.sleep(800)
          n = n + 1
          if not result then stopped = stopped + 1 end
          if values() ~= neutral then bad = bad + 1 log("note", "photo " .. i + 1, values()) end
        end
        check(with and "switching photos stops Auto, new photo untouched" or "switching without Auto, new photo untouched", bad == 0 and stopped > 0, n .. " switches, " .. stopped .. " stopped, " .. bad .. " changed")
      end
      log("DONE") return
    end
    for i, img in ipairs(dt.database) do
      dt.gui.views.darkroom.display_image(img)
      if i == 1 then dt.gui.current_view(dt.gui.views.darkroom) end
      dt.control.sleep(2500)
      local stamp, start, before = tags(img), values(), P.measure()
      if not before then check("photo can be measured", false) break end
      shot("before_" .. i)
      local t = os.time()
      local v = P.auto()
      t = os.time() - t
      if not v then check("auto finishes", false) break end
      local after = P.measure()
      log("photo " .. i, "from " .. show(before), "to " .. show(after), string.format("E%+.2f C%+d H%+d S%+d W%+d B%+d", v.exposure, v.contrast, v.highlights, v.shadows, v.whites, v.blacks), t .. " s")
      dt.control.sleep(1200) shot("after_" .. i)
      local mid0, mid1 = before(50), after(50)
      check("middle no further from 47", math.abs(mid1 - 47) <= math.abs(mid0 - 47) + 4, string.format("%.0f -> %.0f", mid0, mid1))
      check("not blown out", after(95) < 95 and after(99.5) < 99.7 or after(99.5) <= before(99.5) + 0.5, string.format("%.1f", after(99.5)))
      if not img.is_raw then check("jpg gets no tone mapper", not on("agx") and not on("filmicrgb")) end
      if i == 1 then
        check("leaves no export mark", not tags(img):find("exported"), stamp .. " -> " .. tags(img))
        local once = values()
        P.auto() check("pressing again gives the same", values() == once, values())
        local n = 0
        while values() ~= start and n < 30 do n = n + 1 undo("u" .. n, 1) dt.control.sleep(300) end
        check("undo goes back to the start", values() == start, n .. " presses for two Autos")
      end
    end
  end)
  if not ok then log("FAIL", "error", err) end
  log("DONE")
end)
return {}
