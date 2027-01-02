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
  check("Photos panel visible in Library", lib and lib.visible)
  local all = {}
  for _, i in ipairs(dt.database) do all[#all + 1] = i end
  check("at least 3 photos in library", #all >= 3, #all)
  local function row(text) for _, r in ipairs(t.rows()) do if r.label == text then return r end end end
  local function marked()
    local lit = {}
    for _, r in ipairs(t.rows()) do if r.name == "lr_row_on" then lit[#lit + 1] = r.label end end
    return table.concat(lit, ", ")
  end
  local function shows(name, entry, n, label)
    check(name, t.state() == entry and #dt.collection == n and marked() == label,
      string.format("%s, %d photos, marked: %s", tostring((t.state())), #dt.collection, marked()))
  end
  local everything = "All Photos   " .. #all
  t.open("all") shows("All Photos", "all", #all, everything)
  t.open("added") shows("Recently Added", "added", #all, "Recently Added")
  T.edit(all[1].filename) dt.gui.action("iop/exposure/exposure", 0, "value", "set", 0.5) wait(1500)
  T.library()
  t.open("edited") shows("Recent Edits has the edited photo", "edited", 1, "Recent Edits")
  t.open("all")

  dt.gui.selection({ all[1], all[2] })
  t.entry.text = "Trip | one"
  t.create() wait(300)
  check("an album made from 2 photos is in the list", row("Trip one   2") ~= nil and t.entry.text == "")
  t.open_album("Trip one") shows("one click opens it", "album", 2, "Trip one   2") shot("album")
  dt.gui.selection({ all[3] })
  t.open("all") dt.gui.selection({ all[3] }) wait(300)
  check("the first album is the target album", t.target_combo.value == "Trip one", t.target_combo.value)
  t.toggle_target() wait(500) check("T puts the selected photo in", row("Trip one   3") ~= nil)
  t.toggle_target() wait(500) check("T again takes it out", row("Trip one   2") ~= nil)
  dt.gui.selection({ all[2], all[3] }) wait(300)
  t.toggle_target() wait(500) check("with one in and one out, both are in after T", row("Trip one   3") ~= nil)
  t.open_album("Trip one") dt.gui.selection({ all[3] }) wait(300) t.remove_selected() wait(500)
  shows("Remove photo takes it out of the album in the grid", "album", 2, "Trip one   2")

  t.open("date") wait(700) shot("dates")
  check("By Date opens darktable's list", t.state() == "date" and dt.preferences.read("darktable", "plugins/lighttable/collect/expanded", "bool") and #dt.collection == #all, #dt.collection)
  t.open("folders") wait(700) shot("folders")
  check("Folders too", t.state() == "folders" and dt.preferences.read("darktable", "plugins/lighttable/collect/expanded", "bool"))
  t.open("all") wait(300) check("it goes away again", not dt.preferences.read("darktable", "plugins/lighttable/collect/expanded", "bool") and marked() == everything, marked())

  local back, forward = t.arrows.back.widget, t.arrows.forward.widget
  t.go(-1) wait(700) check("Back: Folders, with its list", t.state() == "folders" and dt.preferences.read("darktable", "plugins/lighttable/collect/expanded", "bool"), (t.state()))
  t.go(-1) wait(300) t.go(-1) wait(700) local id, album = t.state()
  check("and an album", album == "Trip one" and #dt.collection == 2 and forward.sensitive, album) shot("back")
  t.go(1) wait(700) check("Forward", t.state() == "date", (t.state()))
  t.open("all") wait(500) check("a new choice: nothing to go forward to", not forward.sensitive and back.sensitive)

  -- a photo in Deleted isn't shown or counted anywhere else
  local d = plugin("deleted").test
  dt.gui.selection({ all[2] }) d.move() wait(900)
  check("one photo in Deleted", row("Deleted   1") ~= nil and row("All Photos   " .. #all - 1) ~= nil and row("Trip one   1") ~= nil)
  t.open_album("Trip one") check("an album doesn't show it", #dt.collection == 1, #dt.collection)
  t.open("date") wait(500) shot("dates-deleted") check("nor does By Date", #dt.collection == #all - 1, #dt.collection)
  t.open("deleted") wait(300) shows("Deleted shows it", "deleted", 1, "Deleted   1")
  dt.gui.selection({ all[2] }) d.restore() wait(700)
  t.open("all") check("restored", row("Deleted   0") ~= nil and #dt.collection == #all and row("Trip one   2") ~= nil, #dt.collection)

  -- changed without us
  local r = dt.gui.libs.collect.new_rule()
  r.mode, r.item, r.data = "DT_LIB_COLLECT_MODE_AND", "DT_COLLECTION_PROP_TAG", "Collections|Trip one"
  dt.gui.libs.collect.filter({ r }) wait(1500)
  check("the mark follows darktable", marked() == "Trip one   2", marked())

  t.export_all()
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
  check("Export all to JPG: 2 photos", n == 2, n)
  wait(1500)

  -- from Edit
  T.edit(all[3].filename) wait(1500)
  t.entry.text = "From edit" t.create() wait(500)
  check("new album from Edit", row("From edit   1") ~= nil and dt.gui.current_view().id == "darkroom")
  for i = 1, #t.target_combo do if t.target_combo[i] == "From edit" then t.target_combo.selected = i end end wait(1500)
  check("another target album", dt.preferences.read("lightroom_collections", "target", "string") == "From edit")
  t.toggle_target() wait(500) check("T works on the open photo", row("From edit   0") ~= nil and dt.gui.current_view().id == "darkroom")
  t.toggle_target() wait(500)
  t.open_album("From edit")
  check("a click in Edit opens the Library with it", dt.gui.current_view().id == "lighttable" and #dt.collection == 1, #dt.collection)
  t.export_all()
  local f
  for _ = 1, 40 do
    f = io.open(dir .. all[3].filename:gsub("%.%w+$", ".jpg"), "rb")
    if f and f:seek("end") > 0 then f:close() break end
    if f then f:close() f = nil end
    wait(500)
  end
  check("and exports it", f ~= nil)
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
