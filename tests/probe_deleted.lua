-- Probe for lua/lightroom/deleted.lua (PROBE=deleted tests/run-panel-probe.sh).
-- Works on throw-away copies of 3 or more photos and really deletes one of them.
local dt = require "darktable"
local t = require("lightroom/deleted").test
local out = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
local function log(...)
  local s = {}
  for _, v in ipairs({ ... }) do s[#s + 1] = tostring(v) end
  out:write(table.concat(s, "\t"), "\n") out:flush()
end
local function check(name, got, want)
  log(got == want and "PASS" or "FAIL", name, got == want and "" or tostring(got) .. " instead of " .. tostring(want))
end
local function waiting() return tonumber(t.info.label:match("^%d+")) end      -- "2 in Deleted, 0 older than 30 days"
local function probe()
  dt.control.sleep(4000)
  log("BEGAN")
  dt.gui.current_view(dt.gui.views.lighttable)
  dt.control.sleep(2000)
  local all = {}
  for _, i in ipairs(dt.database) do all[#all + 1] = i end
  local n = #all
  all[1].rating = 3
  dt.gui.selection({ all[1], all[2] })
  t.move() dt.control.sleep(1000)
  check("moved 2: they aren't shown", #dt.collection, n - 2)
  check("2 in Deleted", waiting(), 2) check("rejected", all[1].rating, -1)
  t.delete_expired()
  check("nothing is old enough to go", #dt.database, n)
  t.show() check("Show", #dt.collection, 2)
  dt.gui.selection({ all[1] }) t.restore() dt.control.sleep(500)
  check("restored, with its stars", all[1].rating, 3) check("1 in Deleted", waiting(), 1)
  t.back() dt.control.sleep(800)
  check("back: all but one", #dt.collection, n - 1)
  -- the guard
  dt.gui.selection({ all[1], all[3] }) dt.control.sleep(300)
  check("it never deletes other photos than these", t.would_delete_only({ all[2] }), false)
  -- age photo 2 to 31 days, photo 3 to 29 days
  local function age(img, d)
    for _, g in ipairs(dt.tags.get_tags(img)) do
      if g.name:match("^Deleted|") then dt.tags.detach(g, img) end
    end
    dt.tags.attach(dt.tags.create("Deleted|" .. os.date("%Y-%m-%d", os.time() - d * 86400) .. "|0"), img)
  end
  age(all[2], 31) age(all[3], 29)
  t.delete_expired() dt.control.sleep(2500)
  check("after 31 days it's gone, after 29 it isn't", #dt.database, n - 1) check("still 1 in Deleted", waiting(), 1)
  -- Edit: delete the open photo, the other one opens; undo brings it back
  -- (same session as the real delete above; the view must be back to normal)
  check("the same photos show afterwards", #dt.collection, n - 2)
  for _, i in ipairs(dt.database) do i.rating = 2 for _, g in ipairs(dt.tags.get_tags(i)) do
    if g.name:match("^Deleted|") then dt.tags.detach(g, i) end end end
  local one, two = dt.database[1], dt.database[2]
  local open = dt.gui.views.darkroom.display_image
  open(one) dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(4000)
  check("Edit: a photo is open", dt.gui.current_view().id .. " " .. open().filename, "darkroom " .. one.filename)
  t.move() dt.control.sleep(1500)
  check("moved: rejected, and the next one opens", one.rating .. " " .. open().filename, "-1 " .. two.filename)
  t.undo() dt.control.sleep(1500)
  check("undo: back, and open again", one.rating .. " " .. open().filename, "2 " .. one.filename)
  -- stress: no pauses, as with fast key presses
  for i = 1, 12 do t.move() t.undo() end
  check("12 times moved and back", one.rating .. " " .. two.rating .. " " .. open().filename, "2 2 " .. one.filename)
  for _ = 1, n - 1 do t.move() end dt.control.sleep(2000)
  check("no photo left: the Library opens", dt.gui.current_view().id, "lighttable") check("all in Deleted", waiting(), n - 1)
  check("none is deleted", #dt.database, n - 1)
  t.undo() dt.control.sleep(500)
  dt.gui.selection({ two }) open(two) dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(3000)
  log("DONE")
end
dt.control.dispatch(function()
  local ok, err = pcall(probe)
  if not ok then log("ERROR", err) log("DONE") end
end)
