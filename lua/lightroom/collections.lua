--[[
  lightroom collections: the Photos panel, as at the left of Lightroom's Library. All Photos,
  Recently Added, Recent Edits, By Date, Folders, Deleted, and the albums as a list with the
  number of photos in each. One click shows them. See docs/collections-export.md.

  An album is an ordinary darktable tag, "Collections|<name>", so it is also saved in the XMP
  sidecars and visible in darktable's tagging and collections modules. Exporting uses
  darktable's own export module (its size, quality, folder and metadata settings); this panel
  only picks the photos. The lists of dates and folders are darktable's collections module.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local icon = require "lightroom/lib/icon"
local window = require "lightroom/lib/window"

local MODULE = "lightroom_collections"
local PREFIX = "Collections|"
local DELETED = "Deleted|"
local PICKED = "Flags|Picked"    -- set by bar.lua
local RECENT_DAYS = 30
local NONE = "none"

local MAX_PAST = 50            -- how many steps Back can go
local AND, AND_NOT = "DT_LIB_COLLECT_MODE_AND", "DT_LIB_COLLECT_MODE_AND_NOT"
local P = "DT_COLLECTION_PROP_"
-- what each entry asks darktable for. list = darktable shows a list to pick from
local ENTRIES = {
  { id = "all", label = "All Photos", item = P .. "FILMROLL", tip = "every photo in the library" },
  { id = "added", label = "Recently Added", item = P .. "IMPORT_TIMESTAMP", days = RECENT_DAYS,
    tip = "added in the last " .. RECENT_DAYS .. " days" },
  { id = "edited", label = "Recent Edits", item = P .. "CHANGE_TIMESTAMP", days = RECENT_DAYS,
    tip = "changed in the last " .. RECENT_DAYS .. " days" },
  { id = "picked", label = "Picked", item = P .. "TAG", data = PICKED, tip = "photos with the pick flag  (Z)" },
  { id = "date", label = "By Date", item = P .. "DAY", list = true, tip = "pick a year, month or day from the list below" },
  { id = "folders", label = "Folders", item = P .. "FOLDERS", list = true, tip = "pick a folder from the list below" },
  { id = "deleted", label = "Deleted", tip = "photos wait here before they are deleted for good" },
}

local names = {}               -- the albums, sorted
local deleted = 0              -- photos in Deleted
local deleted_picks = 0        -- those of them that were picked
local open_id, open_album      -- what the grid shows: an entry's id, or "album" and its name
local entry_rows, album_rows = {}, {}
local albums_box, target_combo, entry
local target                   -- the album T works with
local filling = 0              -- refills going on: the selected entry jumps around meanwhile

dt.preferences.register(MODULE, "target", "string", "lightroom albums: target album",
  "the key T adds photos to it, or takes them out", "")

local function say(fmt, ...) dt.print("albums: " .. string.format(fmt, ...)) end

local function set_target(name)
  target = name
  dt.preferences.write(MODULE, "target", "string", name or "")
end

local function in_view(id)
  local v = turns.view()
  return v ~= nil and v.id == id
end

-- Edit: the open photo. Library: the selected ones, or the one shown large
local function chosen_photos() return photos.chosen() or {} end

local function to_library()
  if in_view("lighttable") then return end
  turns.view(dt.gui.views.lighttable)
  turns.nap(1000)
end

local function clean(name)
  -- | is the tag separator, "," splits tags, % and * are wildcards in filters
  return (name or ""):gsub("[|,%%%*]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- the list
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

-- what the grid shows now, from darktable's own rules: they can be changed without us
local function where(rules)
  local id, album
  for _, r in ipairs(rules or dt.gui.libs.collect.filter()) do
    local item, data = tostring(r.item), r.data
    if item == P .. "TAG" then
      if data:sub(1, #DELETED) == DELETED then
        if r.mode ~= AND_NOT then id = "deleted" end
      elseif data == PICKED then id = "picked"
      elseif data:sub(1, #PREFIX) == PREFIX then id, album = "album", data:sub(#PREFIX + 1)
      else id = "other" end
    elseif item == P .. "FILMROLL" then id = (data == "" or data == "%") and "all" or "folders"
    elseif item == P .. "FOLDERS" then id = "folders"
    elseif item == P .. "DAY" or item == P .. "MONTH" or item == P .. "TIME" then id = "date"
    elseif item == P .. "IMPORT_TIMESTAMP" then id = "added"
    elseif item == P .. "CHANGE_TIMESTAMP" then id = "edited"
    else id = "other" end
  end
  return id, album
end

-- the style file marks a row by its name
local function light(row, on)
  local name = on and "lr_row_on" or "lr_row"
  if row.name ~= name then
    row.name = name
    row.widget.name = name
  end
end

-- Back and Forward, as in a browser: every choice, also one made in darktable's own list
local past, here = {}, 0       -- here: the one in the grid
local arrows                   -- below
local function remember()
  local now, key = {}, ""
  for _, r in ipairs(dt.gui.libs.collect.filter()) do
    if not (r.mode == AND_NOT and r.data:sub(1, #DELETED) == DELETED) then      -- show() adds this one
      now[#now + 1] = { mode = r.mode, item = r.item, data = r.data }
      key = key .. tostring(r.mode) .. tostring(r.item) .. r.data .. "\n"
    end
  end
  if not past[here] or past[here].key ~= key then
    for i = #past, here + 1, -1 do past[i] = nil end
    past[here + 1] = { key = key, rules = now }
    if #past > MAX_PAST then table.remove(past, 1) end
    here = #past
  end
  arrows.back.widget.sensitive = here > 1
  arrows.forward.widget.sensitive = here < #past
end

local function mark()
  open_id, open_album = where()
  remember()
  for _, e in ipairs(ENTRIES) do light(entry_rows[e.id], e.id == open_id) end
  for _, row in ipairs(album_rows) do light(row, row.album ~= nil and row.album == open_album) end
end

local function set_label(row, text, count)
  local label = count and text .. "   " .. count or text
  if row.label ~= label then
    row.label = label
    row.widget.label = label
    row.widget.halign = "start"          -- darktable forgets it with every new text
  end
end

local function new_row(tip, clicked)
  local row = {}
  row.widget = dt.new_widget("button"){ label = "", tooltip = tip,
                                        clicked_callback = turns.callback(function() clicked(row) end) }
  light(row, false)
  return row
end

local function rule(mode, item, data)
  local r = dt.gui.libs.collect.new_rule()
  r.mode, r.item, r.data = mode, item, data
  return r
end

-- darktable shows a list for its last rule, so the one that hides deleted photos comes first
local function show(what, list, step)
  to_library()
  local rules = {}
  if deleted > 0 then rules[1] = rule(AND_NOT, P .. "TAG", DELETED .. "%") end
  for _, r in ipairs(what) do rules[#rules + 1] = rule(r.mode, r.item, r.data) end
  here = here + (step or 0)
  local collect = dt.gui.libs.collect
  collect.filter(rules)
  list = list or false
  -- collect.expanded says something else when it's read
  if window.setting("plugins/lighttable/collect/expanded") ~= list and not window.visible(window.TOP) then collect.expanded = list end
  turns.nap(500)               -- the grid refreshes after the callback
  mark()
end

local function open_entry(id)
  for _, e in ipairs(ENTRIES) do
    if e.id == id then
      if id == "deleted" then
        local plugin = window.plugin("deleted")
        if not plugin then say("the Deleted panel isn't running") return end
        plugin.open()
        mark()
        return
      end
      local data = e.days and ">=" .. os.date("%Y:%m:%d", os.time() - e.days * 86400) or e.data or ""
      show({ { mode = AND, item = e.item, data = data } }, e.list)
      return
    end
  end
end

local function show_album(name)
  if not dt.tags.find(PREFIX .. name) then say("'%s' no longer exists", name) return false end
  show({ { mode = AND, item = P .. "TAG", data = PREFIX .. name } })
  return true
end

local function go(step)
  local to = past[here + step]
  if not to then return end
  local id, list = where(to.rules), false
  if id == "deleted" then here = here + step open_entry(id) return end
  for _, e in ipairs(ENTRIES) do if e.id == id then list = e.list end end
  show(to.rules, list, step)
end

local function count_picked()
  local tag = dt.tags.find(PICKED)
  set_label(entry_rows.picked, "Picked", (tag and #tag or 0) - deleted_picks)
end

local refresh                  -- below
-- the numbers leave out photos that are in Deleted
local function fill()
  local found, count, in_deleted = {}, {}, 0
  local away, picks = {}, 0
  for _, tag in ipairs(dt.tags) do
    local name = tag.name
    if name:sub(1, #PREFIX) == PREFIX then
      found[#found + 1] = name:sub(#PREFIX + 1)
      count[found[#found]] = #tag
    elseif name:sub(1, #DELETED) == DELETED and #tag > 0 then
      in_deleted = in_deleted + #tag
      away[#away + 1] = tag
    end
  end
  for _, tag in ipairs(away) do
    for i = 1, #tag do
      for _, t in ipairs(dt.tags.get_tags(tag[i])) do
        local album = t.name:sub(1, #PREFIX) == PREFIX and t.name:sub(#PREFIX + 1)
        if album and count[album] then count[album] = count[album] - 1 end
        if t.name == PICKED then picks = picks + 1 end
      end
    end
  end
  table.sort(found, function(a, b) return a:lower() < b:lower() end)
  deleted, deleted_picks = in_deleted, picks
  set_label(entry_rows.all, "All Photos", #dt.database - deleted)
  set_label(entry_rows.deleted, "Deleted", deleted)
  count_picked()
  for i, name in ipairs(found) do
    if not album_rows[i] then
      album_rows[i] = new_row("show this album", function(row)
        if row.album and not show_album(row.album) then refresh() end
      end)
      albums_box[#albums_box + 1] = album_rows[i].widget
    end
    album_rows[i].album = name
    set_label(album_rows[i], name, count[name])
  end
  for i, row in ipairs(album_rows) do
    if i > #found then row.album = nil end
    if row.shown ~= (i <= #found) then
      row.shown = i <= #found
      row.widget.visible = row.shown
    end
  end
  local pick = 1
  for i, name in ipairs(found) do if name == target then pick = i + 1 end end
  if pick == 1 and target then set_target(nil) end             -- deleted or renamed elsewhere
  if table.concat(found, "|") ~= table.concat(names, "|") or target_combo.selected ~= pick then
    names = found
    filling = filling + 1
    for i = #target_combo, #names + 2, -1 do target_combo[i] = nil end
    for i, n in ipairs(names) do target_combo[i + 1] = n end
    target_combo.selected = pick
    filling = filling - 1
  end
  mark()
end

-- One at a time. darktable tells us that the Library opened while this plugin is still loading:
-- two of these at once both add the first row, and darktable refuses the second
local busy, again = false, false
refresh = function()
  again = true
  if busy then return end
  busy = true
  local ok, problem = true, nil
  while again and ok do
    again = false
    ok, problem = pcall(fill)
  end
  busy = false
  if not ok then error(problem, 0) end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- albums
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

-- the album in the grid
local function current()
  open_id, open_album = where()
  if not open_album then say("open an album first: click on it in the list") return end
  local tag = dt.tags.find(PREFIX .. open_album)
  if not tag then refresh() say("'%s' no longer exists", open_album) return end
  return open_album, tag
end

local function in_deleted(img)      -- in the Deleted group (deleted.lua)
  for _, t in ipairs(dt.tags.get_tags(img)) do
    if t.name:sub(1, #DELETED) == DELETED then return true end
  end
end

local function members(tag)
  local t = {}
  for i = 1, #tag do if not in_deleted(tag[i]) then t[#t + 1] = tag[i] end end
  return t
end

local function add_to(name)
  local list = chosen_photos()
  if #list == 0 then say("select some photos first") return false end
  local tag = dt.tags.create(PREFIX .. name)
  for _, img in ipairs(list) do dt.tags.attach(tag, img) end
  refresh()
  say("%d photo(s) added to '%s', %d in total", #list, name, #tag)
  return true
end

local function take_out(name, tag, list)
  for _, img in ipairs(list) do dt.tags.detach(tag, img) end
  if open_album == name and in_view("lighttable") then show_album(name) end      -- they leave the grid
  refresh()
  say("%d photo(s) taken out of '%s', %d left (no files deleted)", #list, name, #tag)
end

-- T: into the target album, or out of it if they are all in there
local function toggle_target()
  if not target then say("choose a target album first, in the Photos panel at the left") return end
  local list, inside = chosen_photos(), 0
  if #list == 0 then say("select some photos first") return end
  for _, img in ipairs(list) do
    for _, t in ipairs(dt.tags.get_tags(img)) do if t.name == PREFIX .. target then inside = inside + 1 break end end
  end
  if inside == #list then take_out(target, dt.tags.find(PREFIX .. target), list) else add_to(target) end
end

local function create()
  local name = clean(entry.text)
  if name == "" then say("type a name first") return end
  if add_to(name) then
    entry.text = ""
    if not target then set_target(name) refresh() end
  end
end

local function remove_selected()
  local name, tag = current()
  if not name then return end
  local list = chosen_photos()
  if #list == 0 then say("select the photos to take out first") return end
  take_out(name, tag, list)
end

local function pref(key)
  return dt.preferences.read("darktable", "plugins/lighttable/export/" .. key, "string")
end

local function export_all()
  local format, storage = pref("format_name"), pref("storage_name")
  if format ~= "" and format ~= "jpeg" then
    say("the export module is set to %s: set its file format to JPEG first", format)
    return
  end
  if storage ~= "" and storage ~= "disk" then
    say("the export module's target is not 'file on disk': change that first")
    return
  end
  local name, tag = current()
  if not name or not show_album(name) then return end
  local images = members(tag)
  if #images == 0 then say("'%s' is empty", name) return end
  -- darktable only exports photos that are visible; a filter would silently leave some out
  local visible = {}
  for _, img in ipairs(dt.collection) do visible[img.id] = true end
  for _, img in ipairs(images) do
    if not visible[img.id] then
      say("not exported: a filter or a closed stack hides part of '%s'. Look at Filter and Stacks under the photos", name)
      return
    end
  end
  dt.gui.selection(images)
  turns.nap(300)
  say("exporting %d photo(s) from '%s' to JPG", #images, name)
  dt.gui.action("lib/export/start export", 0, "", "", 1.0)
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- the panel
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function button(label, tooltip, fn)
  return dt.new_widget("button"){ label = label, tooltip = tooltip,
                                  clicked_callback = turns.callback(function() fn() end) }
end

arrows = { back = icon("back", "Back", "what the grid showed before", turns.callback(function() go(-1) end)),
           forward = icon("forward", "Forward", "the next one again", turns.callback(function() go(1) end)) }
local arrow_box = dt.new_widget("box"){ orientation = "horizontal" }
arrow_box.name = "lr_icons"
for _, name in ipairs({ "back", "forward" }) do
  arrows[name].widget.sensitive = false
  arrow_box[#arrow_box + 1] = arrows[name].widget
end
local entries_box = dt.new_widget("box"){ orientation = "vertical", dt.new_widget("box"){ orientation = "horizontal", arrow_box } }
for _, e in ipairs(ENTRIES) do
  local row = new_row(e.tip, function() open_entry(e.id) end)
  set_label(row, e.label)
  entry_rows[e.id] = row
  entries_box[#entries_box + 1] = row.widget
end
albums_box = dt.new_widget("box"){ orientation = "vertical" }
target_combo = dt.new_widget("combobox"){
  label = "Target album",
  tooltip = "T adds the selected photos (Edit: the open photo) to this album.\nPressed again, it takes them out",
  selected = 1,
  -- darktable also calls this, a moment later, when we fill the list: not a pick
  changed_callback = turns.callback(function()
    if filling > 0 or not target_combo then return end
    local name = names[target_combo.selected - 1]
    if name ~= target then set_target(name) end
  end),
  NONE,
}
entry = dt.new_widget("entry"){ text = "", placeholder = "new album name", editable = true,
                               activate_callback = turns.callback(create) }

local main = dt.new_widget("box"){
  orientation = "vertical",
  entries_box,
  dt.new_widget("section_label"){ label = "Albums" },
  albums_box,
  target_combo,
  button("Add photo to target album", "or take it out, if it's in there  (T)", toggle_target),
  dt.new_widget("box"){ orientation = "horizontal",
    button("Remove photo", "take the selected or open photos out of the album in the grid.\nno files are deleted",
           remove_selected),
    button("Export all to JPG",
           "export every photo of the album in the grid as JPG, with the size,\n" ..
           "quality and folder set in the export module", export_all) },
  entry,
  button("Create album", "new album with the selected photos (Library) or the open photo (Edit)", create),
}

dt.register_lib(MODULE, "Photos", true, true,
  { [dt.gui.views.lighttable] = { "DT_UI_CONTAINER_PANEL_RIGHT_CENTER", 900 },
    [dt.gui.views.darkroom] = { "DT_UI_CONTAINER_PANEL_LEFT_CENTER", 1000 } },
  main, turns.callback(function() refresh() end), nil)
target = dt.preferences.read(MODULE, "target", "string")
if target == "" then target = nil end
refresh()

-- "lua/lightroom target album": the key T. Registered after the start, like basic_plus.lua's
turns.dispatch(function()
  turns.nap(5000)
  dt.register_event(MODULE .. "_target", "shortcut", turns.callback(function()
    if window.view() then toggle_target() end
  end), "lightroom target album")
end)

-- new photos, and another choice in darktable's own list of dates or folders
dt.register_event(MODULE .. "_import", "post-import-film", turns.callback(function() refresh() end))
local marking = false
dt.register_event(MODULE .. "_mark", "collection-changed", turns.callback(function()
  if marking or not in_view("lighttable") then return end      -- darktable sends several at a time
  marking = true
  turns.nap(200)
  marking = false
  if in_view("lighttable") then mark() end
end))

local script_data = { alive = true }
script_data.metadata = {
  name = "lightroom albums",
  purpose = "Lightroom-style Photos panel: dates, folders, and albums with export to JPG",
  author = "darktable-light",
  help = "",
}
script_data.destroy = function() script_data.alive = false dt.gui.libs[MODULE].visible = false end
script_data.destroy_method = "hide"
script_data.restart = function()
  script_data.alive = true
  -- the script manager calls this at every start. Darktable builds all panels again each time
  if not dt.gui.libs[MODULE].visible then dt.gui.libs[MODULE].visible = true end
end
script_data.show = script_data.restart
script_data.refresh = refresh              -- for deleted.lua
script_data.picked = count_picked          -- for bar.lua
-- for the tests
script_data.test = { go = go, arrows = arrows, create = create, export_all = export_all, remove_selected = remove_selected, entry = entry,
                     target_combo = target_combo, toggle_target = toggle_target, open = open_entry, open_album = show_album,
                     state = function() return open_id, open_album end,
                     rows = function()
                       local t = {}
                       for _, e in ipairs(ENTRIES) do t[#t + 1] = entry_rows[e.id] end
                       for _, r in ipairs(album_rows) do if r.album then t[#t + 1] = r end end
                       return t
                     end }
return script_data
