-- Probe for lua/lightroom/collections.lua, run by tests/run-panel-probe.sh
-- inside a throw-away darktable. Writes <configdir>/probe.txt, last line DONE.
local dt = require "darktable"
local sd = require "lightroom/collections"
local t = sd.test
local out = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
local function log(...)
  local s = {}
  for _, v in ipairs({ ... }) do s[#s + 1] = tostring(v) end
  out:write(table.concat(s, "\t"), "\n") out:flush()
end
local function check(name, got, want)
  log(got == want and "PASS" or "FAIL", name, got == want and "" or tostring(got) .. " instead of " .. tostring(want))
end

local function probe()
  dt.control.sleep(4000)
  log("BEGAN")
  dt.gui.current_view(dt.gui.views.lighttable)
  dt.control.sleep(2000)
  local lib = dt.gui.libs["lightroom_collections"]
  check("Albums shows in the Library", lib and lib.visible, true)
  local all = {}
  for _, i in ipairs(dt.database) do all[#all + 1] = i end
  dt.gui.selection({ all[1], all[2] })
  t.entry.text = "Trip | one"
  t.create()
  check("a new album", t.combo.value, "Trip one") check("with 2 photos", #dt.tags.find("Collections|Trip one"), 2)
  dt.gui.selection({ all[3] })          -- a different selection must not matter
  t.export_all()
  check("Export all shows the album", #dt.collection, 2)
  -- wait until both JPGs are there (at most 45 s)
  local n, dir = 0, all[1].path .. "/darktable_exported/"
  for _ = 1, 90 do
    n = 0
    for i = 1, 2 do
      local f = io.open(dir .. all[i].filename:gsub("%.%w+$", ".jpg"), "rb")
      if f then if f:seek("end") > 0 then n = n + 1 end f:close() end
    end
    if n == 2 then break end
    dt.control.sleep(500)
  end
  check("2 JPGs", n, 2)
  dt.control.sleep(1500)
  t.back()
  dt.control.sleep(1000)
  check("back: all photos", #dt.collection, #all)
  dt.gui.selection({ all[1] })
  t.remove_selected()
  check("one taken out of it", #dt.tags.find("Collections|Trip one"), 1)
  -- from Edit: add the open photo, then export (switches to the Library by itself)
  local open = dt.gui.views.darkroom.display_image
  dt.gui.selection({ all[3] }) open(all[3]) dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(4000)
  t.entry.text = "From edit" t.create() dt.control.sleep(500)
  check("Edit: a new album", t.combo.value .. " " .. dt.gui.current_view().id, "From edit darkroom") check("with the open photo", #dt.tags.find("Collections|From edit"), 1)
  t.export_all()
  check("Export all goes to the Library", dt.gui.current_view().id .. " " .. #dt.collection, "lighttable 1")
  local f
  for _ = 1, 40 do f = io.open(dir .. all[3].filename:gsub("%.%w+$", ".jpg"), "rb") if f and f:seek("end") > 0 then break end dt.control.sleep(500) end
  check("its JPG", f ~= nil, true)
  dt.gui.selection({})
  log("DONE")
end
dt.control.dispatch(function()
  local ok, err = pcall(probe)
  if not ok then log("ERROR", err) log("DONE") end
end)
