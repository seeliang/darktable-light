--[[
  lightroom collections: Lightroom-style collections for darktable 5.8 lighttable,
  with "export all to JPG". See docs/collections-export.md.

  A collection is an ordinary darktable tag, "Collections|<name>", so it is also
  saved in the XMP sidecars and visible in the tagging and collections modules.
  Exporting uses darktable's own export module (its size, quality, folder and
  metadata settings); this panel only picks the photos.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"

local MODULE = "lightroom_collections"
local PREFIX = "Collections|"
local NONE = "(no albums yet)"

local names = {}          -- collection names, in the order of the combobox
local previous_rules      -- what the lighttable showed before "show"
local combo, entry
local chosen              -- the album the list was last set to, by us or by the user
local filling = 0         -- refills going on: the selected entry jumps around meanwhile

local function say(fmt, ...) dt.print("albums: " .. string.format(fmt, ...)) end

local function in_view(id)
  local v = turns.view()
  return v ~= nil and v.id == id
end

-- Edit (darkroom): the open photo; Library: the selected ones
local function targets()
  if in_view("darkroom") then return { photos.open() } end
  return dt.gui.selection()
end

local function to_library()
  if in_view("lighttable") then return end
  turns.view(dt.gui.views.lighttable)
  turns.nap(1000)
end

local function clean(name)
  -- | is the tag separator, "," splits tags, % and * are wildcards in filters
  return (name or ""):gsub("[|,%%%*]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
end

local function refresh(select_name)
  local want = select_name or chosen     -- not combo.selected: another refill may be going on
  local found = {}
  for _, tag in ipairs(dt.tags) do
    if tag.name:sub(1, #PREFIX) == PREFIX then found[#found + 1] = tag.name:sub(#PREFIX + 1) end
  end
  table.sort(found, function(a, b) return a:lower() < b:lower() end)
  if chosen and want == chosen and table.concat(found, "|") == table.concat(names, "|") then return end
  filling = filling + 1
  names = found
  local shown = #found > 0 and found or { NONE }
  for i = #combo, #shown + 1, -1 do combo[i] = nil end
  for i, n in ipairs(shown) do combo[i] = n end
  local pick = 1
  for i, n in ipairs(found) do if n == want then pick = i end end
  chosen = found[pick]
  combo.selected = pick
  filling = filling - 1
end

local function current()
  local name = names[combo.selected]
  if not name then say("make an album first") return end
  local tag = dt.tags.find(PREFIX .. name)
  if not tag then refresh() say("'%s' no longer exists", name) return end
  return name, tag
end

local function in_deleted(img)      -- in the Deleted group (deleted.lua)
  for _, t in ipairs(dt.tags.get_tags(img)) do
    if t.name:sub(1, 8) == "Deleted|" then return true end
  end
end

local function members(tag)
  local t = {}
  for i = 1, #tag do if not in_deleted(tag[i]) then t[#t + 1] = tag[i] end end
  return t
end

local function add_selected(name)
  local sel = targets()
  if #sel == 0 then say("select some photos first") return false end
  local tag = dt.tags.create(PREFIX .. name)
  for _, img in ipairs(sel) do dt.tags.attach(tag, img) end
  refresh(name)
  say("%d photo(s) added to '%s', %d in total", #sel, name, #tag)
  return true
end

local function create()
  local name = clean(entry.text)
  if name == "" then say("type a name first") return end
  if add_selected(name) then entry.text = "" end
end

local function remove_selected()
  local name, tag = current()
  if not name then return end
  local sel = targets()
  if #sel == 0 then say("select the photos to take out first") return end
  for _, img in ipairs(sel) do dt.tags.detach(tag, img) end
  say("took the selected photos out of '%s', %d left (no files deleted)", name, #tag)
end

-- show the collection in the lighttable; returns its images
local function show()
  local name, tag = current()
  if not name then return end
  to_library()
  local collect = dt.gui.libs.collect
  local rule = collect.new_rule()
  rule.mode = "DT_LIB_COLLECT_MODE_AND"
  rule.item = "DT_COLLECTION_PROP_TAG"
  rule.data = PREFIX .. name
  local before = collect.filter()
  local ours = #before == 2 and before[1].data:sub(1, #PREFIX) == PREFIX
  if not ours then previous_rules = before end
  local hide = collect.new_rule()
  hide.mode = "DT_LIB_COLLECT_MODE_AND_NOT"
  hide.item = "DT_COLLECTION_PROP_TAG"
  hide.data = "Deleted|%"
  collect.filter({ rule, hide })
  turns.nap(500)          -- the lighttable refreshes after the callback
  return members(tag), name
end

local function back()
  if not previous_rules then say("nothing to go back to") return end
  dt.gui.libs.collect.filter(previous_rules)
  previous_rules = nil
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
  local images, name = show()
  if not images then return end
  if #images == 0 then say("'%s' is empty", name) return end
  -- darktable only exports photos that are visible; a filter would silently leave some out
  local visible = {}
  for _, img in ipairs(dt.collection) do visible[img.id] = true end
  for _, img in ipairs(images) do
    if not visible[img.id] then
      say("not exported: a filter hides part of '%s'. clear it (Filter, under the photos) and try again", name)
      return
    end
  end
  dt.gui.selection(images)
  turns.nap(300)
  say("exporting %d photo(s) from '%s' to JPG", #images, name)
  dt.gui.action("lib/export/start export", 0, "", "", 1.0)
end

local function button(label, tooltip, fn)
  return dt.new_widget("button"){ label = label, tooltip = tooltip,
                                  clicked_callback = turns.callback(function() fn() end) }
end

combo = dt.new_widget("combobox"){
  label = "Album",
  tooltip = "an album is a darktable tag: Collections|<name>",
  selected = 1,
  -- darktable also calls this, a moment later, when we fill the list: not a pick
  changed_callback = turns.callback(function()
    local name = combo and names[combo.selected]
    if filling > 0 or not name or name == chosen then return end
    chosen = name
    if in_view("lighttable") then show() end
  end),
  NONE,
}
entry = dt.new_widget("entry"){ text = "", placeholder = "new album name", editable = true }

local main = dt.new_widget("box"){
  orientation = "vertical",
  combo,
  dt.new_widget("box"){ orientation = "horizontal",
    button("Show", "show only this album in the Library", show),
    button("Back", "show what was there before", back) },
  dt.new_widget("box"){ orientation = "horizontal",
    button("Add photo", "add the open photo (Edit) or the selected photos (Library)",
           function() local n = current(); if n then add_selected(n) end end),
    button("Remove photo", "take the open or selected photos out of this album.\nno files are deleted",
           remove_selected) },
  button("Export all to JPG",
         "export every photo in this album as JPG, with the size, quality and\n" ..
         "folder set in the export module", export_all),
  entry,
  button("Create album", "new album with the open photo (Edit) or the selected photos (Library)", create),
}

dt.register_lib(MODULE, "Albums", true, true,
  { [dt.gui.views.lighttable] = { "DT_UI_CONTAINER_PANEL_RIGHT_CENTER", 900 },
    [dt.gui.views.darkroom] = { "DT_UI_CONTAINER_PANEL_LEFT_CENTER", 1000 } },
  main, turns.callback(function() refresh() end), nil)
refresh()

local script_data = { alive = true }
script_data.metadata = {
  name = "lightroom albums",
  purpose = "Lightroom-style albums with export to JPG",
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
-- for tests/probe_panels.lua
script_data.test = { create = create, export_all = export_all, back = back,
                     remove_selected = remove_selected, entry = entry, combo = combo }
return script_data
