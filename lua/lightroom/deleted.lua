--[[
  lightroom deleted: a "Deleted" group for darktable 5.8 lighttable, like
  "Recently deleted" on a phone. See docs/deleted-group.md.

  Moving a photo to Deleted only tags it, "Deleted|<date>|<stars>", and marks it
  rejected; no file is touched. After N days (default 30) "Delete expired"
  passes those photos to darktable's own delete (trash, asks first).
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local window = require "lightroom/lib/window"

local MODULE = "lightroom_deleted"
local PREFIX = "Deleted|"
local previous_rules
local info, expired_button

dt.preferences.register(MODULE, "days", "integer", "lightroom deleted: days to keep",
  "photos can be deleted for good after this many days in Deleted", 30, 1, 3650)

local function say(fmt, ...) dt.print("deleted: " .. string.format(fmt, ...)) end
local function days() return math.max(1, dt.preferences.read(MODULE, "days", "integer")) end

-- "Deleted|2026-12-30|3" -> time, stars. nil for any other tag
local function parse(name)
  local y, m, d, r = name:match("^Deleted|(%d%d%d%d)%-(%d%d)%-(%d%d)|(%-?%d)$")
  if not y then return end
  return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }), tonumber(r)
end

local function tag_of(img)
  for _, t in ipairs(dt.tags.get_tags(img)) do
    local when, stars = parse(t.name)
    if when then return t, stars end
  end
end

local function collect_images(only_expired)
  local limit, list = os.time() - days() * 86400, {}
  for _, t in ipairs(dt.tags) do
    local when = parse(t.name)
    if when and (not only_expired or when <= limit) then
      for i = 1, #t do list[#list + 1] = t[i] end
    end
  end
  return list
end

local function refresh()
  local all, old = #collect_images(false), #collect_images(true)
  info.label = string.format("%d in Deleted, %d older than %d days", all, old, days())
  expired_button.label = string.format("Delete expired (%d)", old)
  return old
end

-- after a change: the Photos panel shows numbers too (collections.lua)
local function changed()
  refresh()
  local albums = window.plugin("collections")
  if albums then albums.refresh() end
end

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

local function rule(mode)
  local r = dt.gui.libs.collect.new_rule()
  r.mode, r.item, r.data = mode, "DT_COLLECTION_PROP_TAG", PREFIX .. "%"
  return r
end

local function is_ours(r) return r.data == PREFIX .. "%" end

-- take the Deleted photos out of what the lighttable shows now
local function hide_deleted()
  local rules = dt.gui.libs.collect.filter()
  for _, r in ipairs(rules) do if is_ours(r) then return end end
  if #rules == 0 or #rules >= 10 then return end
  table.insert(rules, 1, rule("DT_LIB_COLLECT_MODE_AND_NOT"))    -- darktable shows a list for the last one
  dt.gui.libs.collect.filter(rules)
end

-- Open another photo in Edit and wait until darktable has really loaded it, or until Edit
-- is closed. Changing tags or ratings while it is still switching crashes darktable 5.8.
local loaded_id
dt.register_event(MODULE .. "_loaded", "darkroom-image-loaded",
  function(_, _, image) loaded_id = image and image.id end)

local function open_photo(img)
  loaded_id = nil
  photos.show(img)
  for _ = 1, 150 do                        -- at most 15 s
    if loaded_id == img.id or not in_view("darkroom") then turns.nap(300) return true end
    turns.nap(100)
  end
  return false
end

-- one action at a time: a second key press while one is running is ignored
local busy = false
local function exclusive(fn)
  return function(...)
    if busy then return end
    busy = true
    local ok, err = pcall(fn, ...)
    busy = false
    if not ok then say("error: %s", tostring(err)) end
  end
end

-- the photo to open after deleting `img` in Edit
local function neighbour(img)
  local list = dt.collection
  for i = 1, #list do
    if list[i].id == img.id then return list[i + 1] or (i > 1 and list[i - 1]) or nil end
  end
  return list[1]
end

local last = {}          -- ids moved by the last "move", for undo

local function move()
  local sel, n = targets(), 0
  if #sel == 0 then say("select some photos first") return end
  local editing = in_view("darkroom")
  -- not while the Deleted group itself is shown: nothing to do there, and
  -- changing that view under an open photo has crashed darktable in a test
  for _, r in ipairs(dt.gui.libs.collect.filter()) do
    if is_ours(r) and r.mode == "DT_LIB_COLLECT_MODE_AND" then
      say("you're looking at the Deleted group already")
      return
    end
  end
  if editing then        -- leave the photo first, so darktable saves its edits
    local nxt = neighbour(sel[1])
    if not nxt then
      to_library()
    elseif not open_photo(nxt) then
      say("nothing deleted: the next photo took too long to load, try again")
      return
    end
  end
  last = {}
  for _, img in ipairs(sel) do
    if not tag_of(img) then
      dt.tags.attach(dt.tags.create(PREFIX .. os.date("%Y-%m-%d") .. "|" .. img.rating), img)
      img.rating = -1
      n = n + 1
      last[n] = img
    end
  end
  if not editing then dt.gui.selection({}) end
  hide_deleted()
  changed()
  say("%d photo(s) moved to Deleted. restore them within %d days", n, days())
end

local function restore(list)
  local n = 0
  for _, img in ipairs(list or targets()) do
    local t, stars = tag_of(img)
    if t then
      dt.tags.detach(t, img)
      img.rating = stars
      n = n + 1
    end
  end
  changed()
  say(n > 0 and "%d photo(s) restored" or "click Show, then select the photos to restore", n)
end

local function undo()
  if #last == 0 then say("nothing to undo") return end
  local list = last
  last = {}
  restore(list)
  if in_view("darkroom") then open_photo(list[1]) end
end
move, undo = exclusive(move), exclusive(undo)

local function show()
  to_library()
  local before = dt.gui.libs.collect.filter()
  if not (#before == 1 and is_ours(before[1])) then previous_rules = before end
  dt.gui.libs.collect.filter({ rule("DT_LIB_COLLECT_MODE_AND") })
  turns.nap(500)
end

local function back()
  if not previous_rules then say("nothing to go back to") return end
  dt.gui.libs.collect.filter(previous_rules)
  previous_rules = nil
end

local function ids(list)
  local t, n = {}, 0
  for _, i in ipairs(list) do if not t[i.id] then t[i.id] = true; n = n + 1 end end
  return t, n
end

-- the photos darktable would delete now must be exactly the expected ones:
-- it prefers the photo under the mouse, and can add hidden group members
local function would_delete_only(expected)
  local a, na = ids(expected)
  local b, nb = ids(photos.chosen())
  if na ~= nb then return false end
  for id in pairs(b) do if not a[id] then return false end end
  return true
end

local function delete_expired()
  local old = collect_images(true)
  if #old == 0 then say("nothing is older than %d days", days()) return end
  show()
  dt.gui.selection(old)
  turns.nap(300)
  if not would_delete_only(old) then
    dt.gui.selection({})
    say("nothing deleted: clear the filters (Filter, under the photos), ungroup or expand groups, keep the mouse on the button, try again")
    return
  end
  dt.gui.action("lib/image/delete", 0, "", "", 1.0)
  turns.nap(1500)
  if previous_rules then back() turns.nap(500) end   -- don't stay in an empty view
  changed()
end

local function button(label, tooltip, fn)
  return dt.new_widget("button"){ label = label, tooltip = tooltip,
                                  clicked_callback = turns.callback(function() fn() end) }
end

info = dt.new_widget("label"){ label = "", halign = "start" }
expired_button = button("Delete expired", "delete the photos whose time is up, from disk (or Google Drive).\n" ..
                        "darktable asks first and uses the trash if possible", delete_expired)

local main = dt.new_widget("box"){
  orientation = "vertical",
  dt.new_widget("box"){ orientation = "horizontal",
    button("Move to Deleted", "Edit: the open photo, then the next one opens. Library: the selected photos.\n" ..
           "key: Delete. no file is touched until the time is up", move),
    button("Undo", "bring back what was moved last", undo) },
  dt.new_widget("box"){ orientation = "horizontal",
    button("Show", "show the photos in Deleted", show),
    button("Back", "show what was there before", back),
    button("Restore selected", "take the selected photos out of Deleted; their stars come back",
           function() restore() end) },
  info,
  expired_button,
}

local reminded = false
dt.register_lib(MODULE, "Deleted", true, true,
  -- in Edit darktable only allows the left column (or the crowded right top)
  { [dt.gui.views.lighttable] = { "DT_UI_CONTAINER_PANEL_RIGHT_CENTER", 899 },
    [dt.gui.views.darkroom] = { "DT_UI_CONTAINER_PANEL_LEFT_CENTER", 1001 } }, main,
  turns.callback(function()
    local old = refresh()
    if old > 0 and not reminded then
      reminded = true
      say("%d photo(s) are older than %d days: use 'Delete expired'", old, days())
    end
  end), nil)
-- "lua/lightroom move to Deleted": the Delete key. Registered after the start,
-- like basic_plus.lua's shortcuts
turns.dispatch(function()
  turns.nap(5000)
  dt.register_event(MODULE .. "_move", "shortcut", turns.callback(function()
    if in_view("darkroom") or in_view("lighttable") then move() end
  end), "lightroom move to Deleted")
end)
refresh()

local script_data = { alive = true }
script_data.metadata = {
  name = "lightroom deleted",
  purpose = "a Deleted group; photos can be deleted for good after 30 days",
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
script_data.open = show                    -- for the Photos panel
-- for tests/probe_panels.lua
script_data.test = { undo = undo, move = move, restore = restore, show = show, back = back, info = info,
                     delete_expired = delete_expired, would_delete_only = would_delete_only }
return script_data
