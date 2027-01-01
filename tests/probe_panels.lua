-- Albums and Deleted panels, run by tests/run.sh (collections | deleted)
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, shot, wait = T.check, T.shot, T.wait
local function plugin(name) return package.loaded["lightroom/" .. name] end

local parts = {}

function parts.collections()
  local t = plugin("collections").test
  T.library()
  local lib = dt.gui.libs["lightroom_collections"]
  check("collections panel visible in Library", lib and lib.visible)
  local all = {}
  for _, i in ipairs(dt.database) do all[#all + 1] = i end
  check("at least 3 photos in library", #all >= 3, #all)

  dt.gui.selection({ all[1], all[2] })
  t.entry.text = "Trip | one"
  t.create()
  check("collection created with 2 members", t.combo.value == "Trip one" and #dt.tags.find("Collections|Trip one") == 2, t.combo.value)

  dt.gui.selection({ all[3] })          -- a different selection must not matter
  t.export_all()
  check("visible after export", #dt.collection == 2, #dt.collection)

  -- wait until both JPGs are there (at most 45 s)
  local n, dir = 0, all[1].path .. "/darktable_exported/"
  for _ = 1, 90 do
    n = 0
    for i = 1, 2 do
      local f = io.open(dir .. all[i].filename:gsub("%.%w+$", ".jpg"), "rb")
      if f then if f:seek("end") > 0 then n = n + 1 end f:close() end
    end
    if n == 2 then break end
    wait(500)
  end
  check("2 jpgs exported", n == 2, n)
  wait(1500)
  t.back()
  wait(1000)
  check("Back shows all photos again", #dt.collection == #all, #dt.collection)

  dt.gui.selection({ all[1] })
  t.remove_selected()
  check("remove leaves 1 in collection", #dt.tags.find("Collections|Trip one") == 1, #dt.tags.find("Collections|Trip one"))

  -- from Edit: add the open photo, then export (switches to the Library by itself)
  T.edit(all[3].filename) wait(1500)
  t.entry.text = "From edit" t.create() wait(500)
  check("new collection from Edit", t.combo.value == "From edit" and #dt.tags.find("Collections|From edit") == 1 and dt.gui.current_view().id == "darkroom", t.combo.value)
  t.export_all()
  check("export from Edit switches to Library", dt.gui.current_view().id == "lighttable" and #dt.collection == 1, dt.gui.current_view().id .. " " .. #dt.collection)
  local f
  for _ = 1, 40 do
    f = io.open(dir .. all[3].filename:gsub("%.%w+$", ".jpg"), "rb")
    if f and f:seek("end") > 0 then f:close() break end
    if f then f:close() f = nil end
    wait(500)
  end
  check("jpg exported from Edit", f ~= nil)
  dt.gui.selection({})
  shot("collections")
end

function parts.deleted()
  local t = plugin("deleted").test
  T.library()
  local all = {}
  for _, i in ipairs(dt.database) do all[#all + 1] = i end
  local N = #all
  check("at least 3 photos", N >= 3, N)

  all[1].rating = 3
  dt.gui.selection({ all[1], all[2] })
  t.move() wait(1000)
  check("after move: visible and rating", #dt.collection == N - 2 and all[1].rating == -1, #dt.collection .. " " .. all[1].rating)
  t.delete_expired()
  check("nothing expired: library unchanged", #dt.database == N, #dt.database)
  t.show()
  check("show displays 2 in Deleted", #dt.collection == 2, #dt.collection)
  dt.gui.selection({ all[1] }) t.restore() wait(500)
  check("restored rating", all[1].rating == 3, all[1].rating)
  t.back() wait(800)
  check("back: visible", #dt.collection == N - 1, #dt.collection)

  -- the guard
  dt.gui.selection({ all[1], all[3] }) wait(300)
  check("guard rejects wrong set", not t.would_delete_only({ all[2] }))

  -- age photo 2 to 31 days, photo 3 to 29 days
  local function age(img, d)
    for _, g in ipairs(dt.tags.get_tags(img)) do
      if g.name:match("^Deleted|") then dt.tags.detach(g, img) end
    end
    dt.tags.attach(dt.tags.create("Deleted|" .. os.date("%Y-%m-%d", os.time() - d * 86400) .. "|0"), img)
  end
  age(all[2], 31) age(all[3], 29)
  local gone = all[2].filename
  t.delete_expired() wait(2500)
  check("expired photo deleted", #dt.database == N - 1, gone .. " left=" .. #dt.database)
  check("view after delete", #dt.collection == N - 2, #dt.collection)

  -- Edit: delete the open photo, the other one opens; undo brings it back
  for _, i in ipairs(dt.database) do
    i.rating = 2
    for _, g in ipairs(dt.tags.get_tags(i)) do
      if g.name:match("^Deleted|") then dt.tags.detach(g, i) end
    end
  end
  wait(500)
  local one, two = dt.database[1], dt.database[2]
  local open = dt.gui.views.darkroom.display_image
  T.edit(one.filename) wait(1500)
  check("deleted panel visible in Edit", dt.gui.current_view().id == "darkroom" and dt.gui.libs["lightroom_deleted"].visible)
  t.move() wait(1500)
  check("move in Edit opens next photo", one.rating == -1 and open() == two and dt.gui.current_view().id == "darkroom", one.rating)
  t.undo() wait(1500)
  check("undo in Edit restores photo", one.rating == 2 and open() == one, one.rating)

  -- stress: no pauses, as with fast key presses
  for _ = 1, 12 do t.move() t.undo() end
  check("12 x move + undo", one.rating == 2 and two.rating == 2, one.rating .. " " .. two.rating)
  local left = #dt.database
  for _ = 1, left do t.move() end
  wait(1500)
  check("last photo moved returns to Library", dt.gui.current_view().id == "lighttable" and t.info.label:find("^" .. left .. " in Deleted") ~= nil, dt.gui.current_view().id .. " " .. t.info.label)
  check("files still in database", #dt.database == left, #dt.database)
  t.undo() wait(500)
  T.edit(two.filename) wait(1000)
  shot("deleted")
end

T.run(parts)
