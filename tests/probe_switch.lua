-- Stress test: switches photos in Edit again and again, to catch a rare crash.
-- PART=click   as one click in the strip does it (layout.lua)
-- PART=direct  by dt.gui.views.darkroom.display_image alone, without our one-click code
-- PART=slow    like direct, but waits until the photo is loaded and calm
-- PART=panels  like click, after switching "Show all darktable panels" on and off
-- PART=first   like click, each photo once: opening one for the first time is the risky moment
-- PART=quick   a second click while the first photo is still opening
-- PROBE=switch PART=click tests/run-layout-probe.sh 'G:\My Drive\photos' a.ARW b.ARW
local dt = require "darktable"
dt.preferences.register("probe", "part", "string", "probe part", "", "panels")
local out = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
local function log(...) out:write(table.concat({ ... }, "\t"), "\n") out:flush() end
dt.control.dispatch(function()
  local ok, err = pcall(function()
    dt.control.sleep(5000)
    log("BEGAN")
    local part = dt.preferences.read("probe", "part", "string")
    local room = dt.gui.views.darkroom
    if part == "direct" or part == "slow" then dt.preferences.write("lightroom_layout", "one_click", "bool", false) end
    dt.gui.selection({ dt.database[1] })
    room.display_image(dt.database[1])
    dt.gui.current_view(room) dt.control.sleep(4000)
    local last = os.time() + 38
    local n, moved = 0, 0
    while os.time() < last do
      local a, b = room.display_image(), nil
      for _, i in ipairs(dt.database) do if i.id ~= a.id then b = i end end
      if part == "first" then b = dt.database[n + 2] if not b then break end end
      n = n + 1
      log("switch", n, "to", b.id)
      if part == "panels" then
        local layout = require "lightroom/layout"
        layout.toggle() log("shown") layout.toggle() log("hidden")
      end
      if part == "click" or part == "panels" or part == "first" then dt.gui.selection({}) dt.gui.selection({ a, b })
      elseif part == "quick" then
        dt.gui.selection({}) dt.gui.selection({ a, b }) dt.control.sleep(150 + n * 37 % 600)
        local now = room.display_image()
        for _, i in ipairs(dt.database) do if i.id ~= a.id and i.id ~= b.id then b = i break end end
        dt.gui.selection({}) dt.gui.selection({ now, b })
      else room.display_image(b) end
      dt.control.sleep(part == "slow" and 4000 or 1300)
      if room.display_image().id == b.id then moved = moved + 1 end
    end
    log("PASS", "still running", n .. " switches, " .. moved .. " arrived")
  end)
  if not ok then log("FAIL", "error", tostring(err)) end
  log("DONE")
end)
