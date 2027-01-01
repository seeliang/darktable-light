--[[
  icon: a button with one of the pictures in lua/lightroom/icons.

  The style file picks the picture by the button's name: lr_crop shows crop.svg, and lr_crop_on
  shows it highlighted, or crop_on.svg if there is one (scripts/apply.py writes these rules).
  Without the style file the button shows its text.

    local crop = icon("crop", "Crop", "Crop  (C)", f)
    crop.widget                     the button
    crop:show("crop", true)         change the picture or the highlight

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"

local Icon = {}
Icon.__index = Icon

function Icon:show(picture, lit)
  local name = "lr_" .. picture .. (lit and "_on" or "")
  if name ~= self.name then                    -- only a change costs something
    self.name = name
    self.widget.name = name
  end
end

return function(picture, text, tooltip, clicked)
  local i = setmetatable({}, Icon)
  i.widget = dt.new_widget("button"){ label = text, tooltip = tooltip, clicked_callback = clicked }
  i:show(picture)
  return i
end
