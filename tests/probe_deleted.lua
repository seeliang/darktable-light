-- Probe for lua/lightroom/deleted.lua (PROBE=deleted tests/run-panel-probe.sh).
-- Works on throw-away copies of 3 photos and really deletes one of them.
local dt = require "darktable"
local t = require("lightroom/deleted").test
local out = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
local function log(...)
  local s = {}
  for _, v in ipairs({ ... }) do s[#s + 1] = tostring(v) end
  out:write(table.concat(s, "\t"), "\n") out:flush()
end
local function probe()
  dt.control.sleep(4000)
  dt.gui.current_view(dt.gui.views.lighttable)
  dt.control.sleep(2000)
  local all = {}
  for _, i in ipairs(dt.database) do all[#all + 1] = i end
  log("photos", #all, "expect 3")
  all[1].rating = 3
  dt.gui.selection({ all[1], all[2] })
  t.move() dt.control.sleep(1000)
  log("after move: visible", #dt.collection, "expect 1", t.info.label, "rating", all[1].rating)
  t.delete_expired()
  log("nothing expired: library", #dt.database, "expect 3")
  t.show() log("show", #dt.collection, "expect 2")
  dt.gui.selection({ all[1] }) t.restore() dt.control.sleep(500)
  log("restored rating", all[1].rating, "expect 3", t.info.label)
  t.back() dt.control.sleep(800)
  log("back: visible", #dt.collection, "expect 2")
  -- the guard
  dt.gui.selection({ all[1], all[3] }) dt.control.sleep(300)
  log("guard wrong set", t.would_delete_only({ all[2] }), "expect false")
  -- age photo 2 to 31 days, photo 3 to 29 days
  local function age(img, d)
    for _, g in ipairs(dt.tags.get_tags(img)) do
      if g.name:match("^Deleted|") then dt.tags.detach(g, img) end
    end
    dt.tags.attach(dt.tags.create("Deleted|" .. os.date("%Y-%m-%d", os.time() - d * 86400) .. "|0"), img)
  end
  age(all[2], 31) age(all[3], 29)
  local gone = all[2].filename
  t.delete_expired() dt.control.sleep(2500)
  log("deleted", gone, "library", #dt.database, "expect 2", t.info.label)
  -- Edit: delete the open photo, the other one opens; undo brings it back
  -- (same session as the real delete above; the view must be back to normal)
  log("view after delete", #dt.collection, "expect 1", dt.gui.libs.collect.filter()[1].data)
  for _, i in ipairs(dt.database) do i.rating = 2 for _, g in ipairs(dt.tags.get_tags(i)) do
    if g.name:match("^Deleted|") then dt.tags.detach(g, i) end end end
  local one, two = dt.database[1], dt.database[2]
  local open = dt.gui.views.darkroom.display_image
  open(one) dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(4000)
  log("edit: open", dt.gui.current_view().id, open().filename, "visible", dt.gui.libs["lightroom_deleted"].visible)
  t.move() dt.control.sleep(1500)
  log("edit: moved", one.filename, "rating", one.rating, "expect -1; open", open().filename, "expect", two.filename, dt.gui.current_view().id)
  t.undo() dt.control.sleep(1500)
  log("edit: undo rating", one.rating, "expect 2; open", open().filename, "expect", one.filename)
  -- stress: no pauses, as with fast key presses
  for i = 1, 12 do t.move() t.undo() end
  log("edit: 12 x move + undo", one.rating, two.rating, "expect 2 2", open().filename)
  t.move() t.move() dt.control.sleep(1500)
  dt.control.sleep(500)
  log("edit: last photo moved: view", dt.gui.current_view().id, "expect lighttable", t.info.label, "expect 2")
  log("files", #dt.database, "expect 2")
  t.undo() dt.control.sleep(500)
  dt.gui.selection({ two }) open(two) dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(3000)
  log("DONE")
end
dt.control.dispatch(function()
  local ok, err = pcall(probe)
  if not ok then log("ERROR", err) log("DONE") end
end)
