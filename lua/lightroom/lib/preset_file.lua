--[[
  preset_file: makes a preset like Lightroom's out of a style file of darktable's.

  A plugin can only make a style of a photo's whole history, with every step in it. A slider you
  moved twice is in there twice, and both would work on the next photo. So this keeps the last
  step of each module, and leaves out:
  - crop, rotation, geometry, healing and masks, as Lightroom does
  - what only fits this photo or its camera
  - what darktable set by itself: the next photo has its own of that
  - the order of darktable's modules, which isn't the same for raw photos and others

    preset_file.make(text, name, description, white_balance)    the new text, or nil if nothing is left

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local M = {}

local LEFT_OUT = {}
for operation in ([[
  crop clipping flip ashift rotatepixels scalepixels liquify retouch spots mask_manager
  rawprepare demosaic highlights colorin colorout gamma
]]):gmatch("%S+") do LEFT_OUT[operation] = true end

local ESCAPED = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" }
local function escape(text) return (text:gsub("[&<>]", ESCAPED)) end

local function field(step, name)
  local value = step:match("<" .. name .. ">(.-)</" .. name .. ">") or ""
  return value ~= "(null)" and value or ""
end

function M.make(text, name, description, white_balance)
  local last = {}
  for step in text:gmatch("<plugin>.-</plugin>") do
    local operation, number, copy = field(step, "operation"), tonumber(field(step, "num")) or 0, field(step, "multi_name")
    -- a mask is a second copy of a module: darktable numbers them, or someone gave it a name
    local second = copy:match("^[1-9]%d*$") or field(step, "multi_name_hand_edited") == "1"
    local wanted = not LEFT_OUT[operation] and (operation ~= "temperature" or white_balance)
    if wanted and not second and (not last[operation] or number > last[operation].number) then
      last[operation] = { number = number, step = step, automatic = copy:match("^_builtin") ~= nil }
    end
  end
  local kept = {}
  for _, one in pairs(last) do if not one.automatic then kept[#kept + 1] = one end end
  if #kept == 0 then return nil end
  table.sort(kept, function(a, b) return a.number < b.number end)
  for i, one in ipairs(kept) do
    kept[i] = one.step:gsub("<multi_priority>%d*</multi_priority>", "<multi_priority>0</multi_priority>")
  end
  return '<?xml version="1.0" encoding="UTF-8"?>\n<darktable_style version="1.0"><info><name>' .. escape(name)
    .. "</name><description>" .. escape(description) .. "</description></info><style>" .. table.concat(kept)
    .. "</style></darktable_style>\n"
end

return M
