--[[
  The Crop page of basic_plus.lua: Lightroom's shapes, Straighten, turning and mirroring.

  darktable only keeps the shape while you drag the frame if it's chosen in its own list, so the
  page chooses it there.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local window = require "lightroom/lib/window"

return function(panel)         -- what it needs from basic_plus.lua
  local act, read_value, module_on, in_darkroom = panel.act, panel.read_value, panel.module_on, panel.in_darkroom
  local SHAPES = {             -- index: the place in darktable's list, d and n: how it writes the shape
    { name = "As Shot" },      -- not cropped
    { name = "Original", index = 1, d = 1, n = 0 },
    { name = "Free", index = 0, d = 0, n = 0 },
    { name = "1:1", index = 2, d = 1, n = 1 },
    { name = "4:5 (8×10)", index = 4, d = 5, n = 4 },
    { name = "4:3", index = 8, d = 4, n = 3 },
    { name = "5:7", index = 9, d = 7, n = 5 },
    { name = "2:3 (4×6)", index = 11, d = 3, n = 2 },
    { name = "16:10", index = 12, d = 16, n = 10 },
    { name = "16:9", index = 14, d = 16, n = 9 },
    { name = "Custom" },       -- one of darktable's other shapes
  }
  local AS_SHOT, FREE, CUSTOM = 1, 3, #SHAPES
  local LIST = "iop/crop/aspect"
  local shown, busy = AS_SHOT, false
  local flipped = false        -- upright in a wide photo, or the other way round
  local uncropped_after = 0    -- darktable has drawn the whole photo once this many pictures are done
  local aspect

  local function edges()
    return read_value("iop/crop/left"), read_value("iop/crop/top"), read_value("iop/crop/right"), read_value("iop/crop/bottom")
  end
  local function across(from, to)
    act("iop/crop/left", "value", "set", from)
    act("iop/crop/right", "value", "set", to)
  end
  local function down(from, to)
    act("iop/crop/top", "value", "set", from)
    act("iop/crop/bottom", "value", "set", to)
  end
  local function proportion() local l, t, r, b = edges() return (r - l) / (b - t) end

  local function current()
    if not module_on("crop") then return AS_SHOT end
    local index = -1 - act(LIST, "selection", "", "")
    local l, t, r, b = edges()
    if index == 0 and math.max(l, t, 1 - r, 1 - b) < 1e-3 then return AS_SHOT end
    for i, shape in ipairs(SHAPES) do if shape.index == index then return i end end
    return CUSTOM
  end

  local function nap_with(photo, ms)           -- false: another photo is open now
    turns.nap(ms)
    local open = photos.open()
    return open and open.id == photo.id
  end

  -- darktable takes over a choice from its list a moment later, and then remembers it in its settings
  local function choose(photo, index, d, n)
    act(LIST, "selection", "first", 1)
    if index > 0 then act(LIST, "selection", "next", index) end
    for _ = 1, 20 do
      if not nap_with(photo, 25) then return nil end
      if window.setting("plugins/darkroom/crop/ratio_d", "integer") == d
         and window.setting("plugins/darkroom/crop/ratio_n", "integer") == n then return true end
    end
    return false
  end

  -- The largest frame of this shape, in the middle. darktable puts a new frame at the right edge,
  -- so it starts with a small one in the middle, which is then pulled out to both sides
  local function frame(photo, shape)
    if not module_on("crop") then act("iop/crop", "enable", "on", 1) end
    act("iop/crop", "focus", "on", 1)
    for _ = 1, 20 do
      if panel.pictures() >= uncropped_after then break end
      if not nap_with(photo, 100) then return end
    end
    if choose(photo, 0, 0, 0) == nil or shape.index == 0 then return end
    across(0, 1) down(0, 1)
    across(0.45, 0.55) down(0.45, 0.55)
    for own = 0, 5 do                          -- shapes of your own in darktable's list move the others down
      local done = choose(photo, shape.index + own, shape.d, shape.n)
      if done == nil then return end
      if done then break end
    end
    if flipped then act(LIST, "button", "", 1) end
    act("iop/crop/right", "value", "set", 0.56)    -- darktable's numbers only follow after a change
    local width = math.min(1, proportion())
    across((1 - width) / 2, (1 + width) / 2)
  end

  local function reset()
    if not in_darkroom() then return end
    act("iop/crop", "reset", "", 1)
    if module_on("ashift") then act("iop/ashift/rotation", "value", "reset", 1) end
    flipped = false
    act("iop/crop", "focus", "on", 1)
    panel.request_sync()
  end

  local function apply(i)
    local photo = in_darkroom() and photos.open()
    if not photo or busy or not SHAPES[i].index then return end
    busy = true
    frame(photo, SHAPES[i])
    busy = false
  end

  local entries = {}
  for i, shape in ipairs(SHAPES) do entries[i] = shape.name end
  aspect = dt.new_widget("combobox"){
    label = "Aspect",
    tooltip = "shape of the frame",
    selected = AS_SHOT,
    changed_callback = turns.callback(function(self)
      local i = self.selected
      if i == shown or not in_darkroom() then return end
      shown = i
      if i == AS_SHOT then
        act("iop/crop", "reset", "", 1)
        act("iop/crop", "focus", "on", 1)
      end
      apply(i)
      panel.request_sync()
    end),
    table.unpack(entries),
  }

  local function flip()
    if not in_darkroom() then return end
    if shown == CUSTOM then act(LIST, "button", "", 1) return end
    if shown == AS_SHOT or shown == FREE then dt.print("Flip: choose a shape first") return end
    local before = proportion()
    for _ = 1, 2 do                            -- twice if it was flipped before the page opened
      flipped = not flipped
      apply(shown)
      if math.abs(proportion() / before - 1) > 0.01 then break end
    end
    panel.request_sync()
  end

  local straighten = { label = "straighten", paths = { "iop/ashift/rotation" }, kind = "linear",
    base = 0, k = -1, soft = { -10, 10 }, hard = { -45, 45 }, digits = 1, step = 0.1, module = "ashift" }

  local function flip_act(path)
    if in_darkroom() then act(path, "", "", 1) end
  end

  local button = panel.button
  local page = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("section_label"){ label = "Crop" },
    dt.new_widget("box"){ orientation = "horizontal",
      aspect,
      button("Flip", "an upright frame in a wide photo, or the other way round", flip) },
    panel.make_slider(straighten),
    dt.new_widget("box"){ orientation = "horizontal",
      button("↺ 90°", "rotate 90° counter-clockwise", flip_act, "iop/flip/rotate 90 degrees CCW"),
      button("↻ 90°", "rotate 90° clockwise", flip_act, "iop/flip/rotate 90 degrees CW"),
      button("Flip H", "flip horizontally", flip_act, "iop/flip/flip horizontally"),
      button("Flip V", "flip vertically", flip_act, "iop/flip/flip vertically") },
    dt.new_widget("box"){ orientation = "horizontal",
      button("Reset", "reset crop and straighten", reset),
      button("Done", "apply crop and return to sliders", panel.show_sliders) },
    dt.new_widget("label"){ label = "Drag the frame on the photo.\nEnter applies it.", halign = "start" },
  }

  return {
    page = page,
    aspect = aspect, flip = flip, straighten = straighten, reset = reset,
    opened = function()                        -- a cropped photo is drawn again, without the crop
      local l, t, r, b = edges()
      local cropped = module_on("crop") and math.max(l, t, 1 - r, 1 - b) > 1e-3
      uncropped_after = panel.pictures() + (cropped and 1 or 0)
    end,
    photo_changed = function() straighten.stale, flipped = true, false end,
    sync = function(on)
      panel.sync_control(straighten, on)
      local now = not busy and current()
      if now and now ~= shown then
        shown = now
        aspect.selected = now
      end
    end,
    poll = function() panel.poll_control(straighten) end,
    pick = function(name)                      -- for the tests
      for i, shape in ipairs(SHAPES) do if shape.name == name then aspect.selected = i end end
    end,
    rotate_ccw = function() flip_act("iop/flip/rotate 90 degrees CCW") end,
    rotate_cw = function() flip_act("iop/flip/rotate 90 degrees CW") end,
    flip_h = function() flip_act("iop/flip/flip horizontally") end,
    flip_v = function() flip_act("iop/flip/flip vertically") end,
  }
end
