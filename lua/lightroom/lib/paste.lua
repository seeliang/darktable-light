--[[
  paste: pastes copied settings, but each photo keeps its own crop, as in Lightroom.

  darktable's Copy takes the crop along, and its Paste can't leave something out without asking.
  So darktable pastes, and then each photo gets its own crop back: the one it had, or none. That
  goes for straightening and perspective too: they are part of how a photo is framed.
  "Copy..." lets you choose, and what you choose there is pasted as it is.

    paste.copied(photo)     everything was copied from this photo; nil: only a choice
    paste.run(paste)        paste() is darktable's own

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local style_file = require "lightroom/lib/style_file"

local FRAME = { crop = true, clipping = true, ashift = true }
local NAME = "!lightroom paste"                -- first in the list, so it's found at once
local LOOK_MS, LONGEST_MS = 50, 60000          -- waiting for darktable: it pastes in the background

local M = {}
local source

function M.copied(photo) source = photo end

local function field(step, name) return step:match("<" .. name .. ">(.-)</" .. name .. ">") or "" end

-- the last step of each module that frames a photo
local function frame(photo)
  local last = {}
  if not photo.is_altered then return last end
  for step in (style_file.read(photo) or ""):gmatch("<plugin>.-</plugin>") do
    local module, n = field(step, "operation"), tonumber(field(step, "num")) or 0
    if FRAME[module] and field(step, "multi_priority") == "0" and (not last[module] or n > last[module].n) then
      last[module] = { n = n, step = step }
    end
  end
  return last
end

local function style(steps)
  local path = style_file.folder() .. "/lightroom_paste.dtstyle"
  local f = io.open(path, "wb")
  if not f then return end
  f:write('<?xml version="1.0" encoding="UTF-8"?>\n<darktable_style version="1.0"><info><name>' .. NAME
    .. "</name><description></description></info><style>" .. steps .. "</style></darktable_style>\n")
  f:close()
  dt.styles.import(path)
  os.remove(path)
  if dt.styles[1] and dt.styles[1].name == NAME then return dt.styles[1] end
  for _, s in ipairs(dt.styles) do if s.name == NAME then return s end end
end

-- does something that darktable finishes in the background, and waits until each photo has changed.
-- darktable notes the second of a change, in the computer's own format, and "" before the first one
local function and_wait(list, change)
  local before, waited = {}, 0
  local now, just = os.date("%M:%S"), os.date("%M:%S", os.time() - 1)
  local recent = false
  for _, photo in ipairs(list) do
    local last = photo.change_timestamp
    before[photo.id] = last
    recent = recent or last:find(now, 1, true) or last:find(just, 1, true)
  end
  if recent then turns.nap(2100) end
  turns.alone(change)
  local function busy()
    for _, photo in ipairs(list) do if photo.change_timestamp == before[photo.id] then return true end end
  end
  while busy() and waited < LONGEST_MS do turns.nap(LOOK_MS) waited = waited + LOOK_MS end
  turns.nap(3 * LOOK_MS)
end

-- the photos darktable's commands act on are exactly these
local function chosen_are(list)
  local chosen, ids = photos.chosen(), {}
  for _, photo in ipairs(list) do ids[photo.id] = true end
  for _, photo in ipairs(chosen) do if not ids[photo.id] then return false end end
  return #chosen == #list
end

-- Several at once are one step for Ctrl+Z. darktable does that only for the selected photos, or
-- for the one under the mouse; and if the Presets panel is set to "overwrite", it would delete
-- the other edits. In these cases one photo after the other
local function apply(s, list)
  local adds = dt.preferences.read("darktable", "plugins/lighttable/style/applymode", "integer") == 0
  if #list > 1 and adds then
    local selected = dt.gui.selection(list)
    local all = chosen_are(list)
    if all then and_wait(list, function() dt.gui.action("global/styles/" .. NAME, 0, "", "", 1) end) end
    dt.gui.selection(selected)
    if all then return end
  end
  for _, photo in ipairs(list) do turns.alone(dt.styles.apply, s, photo) end
end

function M.run(paste)
  photos.open()                                -- saves the latest edits of the open photo
  local there, pasted = pcall(function() return source and frame(source) or {} end)        -- or it was deleted
  if not there or not next(pasted) then turns.alone(paste) return end
  local list, steps = {}, {}
  for _, photo in ipairs(photos.chosen()) do
    if photo.id ~= source.id then
      local own, text = frame(photo), {}
      for module, its in pairs(pasted) do
        text[#text + 1] = own[module] and own[module].step or (its.step:gsub("<enabled>1</enabled>", "<enabled>0</enabled>"))
      end
      table.sort(text)
      list[#list + 1], steps[photo.id] = photo, table.concat(text)
    end
  end
  and_wait(list, paste)
  local made = {}                              -- most photos have no crop: one style for all of them
  for _, photo in ipairs(list) do made[steps[photo.id]] = made[steps[photo.id]] or {} table.insert(made[steps[photo.id]], photo) end
  for text, same in pairs(made) do
    local s = style(text)
    if s then
      apply(s, same)
      dt.styles.delete(s)
    end
  end
  dt.print(#list == 1 and "settings pasted, without the crop" or "settings pasted to " .. #list .. " photos, without the crop")
end

return M
