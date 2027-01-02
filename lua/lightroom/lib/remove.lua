--[[
  The Remove page of basic_plus.lua: Lightroom's Heal and Clone. The work is done by darktable's
  retouch module, which stays folded: its tools only need the focus.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"

local TOOL = { heal = "iop/retouch/tools/activate healing tool", clone = "iop/retouch/tools/activate cloning tool" }
local SHAPE = { brush = "iop/retouch/shapes/add brush", circle = "iop/retouch/shapes/add circle" }
local SPOTS = "iop/retouch/editing/show and edit shapes on the current scale"
local OPACITY = "iop/retouch/mask opacity"     -- of the spot you clicked last; no number without one
local FOCUS_MS = 2000
local UNDO_MS = 300

return function(panel)         -- what it needs from basic_plus.lua
  local M = {}
  local buttons = {}

  local function ask(path) return dt.gui.action(path, 0, "", "", "") == 1 end
  local function press(path, effect) dt.gui.action(path, 0, "", effect, 1) end
  -- undo lets the window handle other events before it's done: see turns.lua
  local function step(which) turns.alone(press, "views/darkroom/" .. which, "") turns.nap(UNDO_MS) end
  local function opacity(v) return dt.gui.action(OPACITY, 0, "value", "set", v or "") end
  local function ready() return panel.in_darkroom() and panel.open() end

  local function shape()
    for name, path in pairs(SHAPE) do if ask(path) then return name end end
  end

  local function module_on() return dt.gui.action("iop/retouch", 1, "enable", "", "") == 1 end
  local photo, steps           -- the open one, and how many steps in its history are ours; nil if it had spots before

  -- draws one spot after the other, until a right-click
  local function draw(name)
    if not ready() then return end
    local now = shape()
    if now then press(SHAPE[now], "off") end
    press(SHAPE[name], "ctrl-on")
    M.poll()
  end
  local function choose(name)
    if not ready() then return end
    if not ask(TOOL[name]) then
      press(TOOL[name], "on")
      if steps then steps = steps + 1 end
    end
    M.poll()
  end
  local function spots()
    if not ready() then return end
    local now = shape()
    if now then press(SHAPE[now], "off") end
    if not ask(SPOTS) then press(SPOTS, "on") end
    if not ask(SPOTS) then dt.print("nothing has been removed from this photo yet") draw(now or "brush") end
    M.poll()
  end
  local function size(how) if ready() then press("views/darkroom/" .. how, "") end end
  local function reset()
    if not ready() then return end
    dt.gui.action("iop/retouch", 1, "reset", "", 1)
    turns.nap(300)
    draw("brush")
  end

  local function button(name, label, tooltip, f, ...)
    buttons[name] = { label = label, widget = panel.button(label, tooltip, f, ...) }
    return buttons[name].widget
  end
  local function light(name, on)
    local b = buttons[name]
    if b.on == on then return end
    b.on = on
    b.widget.label = (on and "●  " or "") .. b.label
  end
  local function row(...) return dt.new_widget("box"){ orientation = "horizontal", ... } end

  local slider = { label = "opacity", soft = { 5, 100 }, off_value = 100 }

  M.page = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("section_label"){ label = "Remove" },
    row(button("heal", "Heal", "another part of the photo, fitted to the colors around the spot", choose, "heal"),
        button("clone", "Clone", "an exact copy of another part of the photo", choose, "clone")),
    row(button("brush", "Brush", "paint over what should go. A right-click stops", draw, "brush"),
        button("circle", "Circle", "click on what should go. A right-click stops", draw, "circle"),
        button("spots", "Edit spots", "move a spot, or the place its picture comes from. A right-click on a spot deletes it.\nOpacity is for the spot you clicked. If it stays gray, click beside the spot and on it again", spots)),
    row(panel.button("Smaller", "a smaller brush or circle  ([, or the mouse wheel)", size, "decrease brush size"),
        panel.button("Larger", "a larger brush or circle  (], or the mouse wheel)", size, "increase brush size")),
    row(panel.button("Harder", "a sharper edge  (Shift + mouse wheel)", size, "increase brush hardness"),
        panel.button("Softer", "a softer edge  (Shift + mouse wheel)", size, "decrease brush hardness")),
    panel.make_slider(slider),
    dt.new_widget("label"){ label = "Click or paint on what should go.\nEdit spots: drag them, or right-click\nto delete one.", halign = "start" },
    row(panel.button("Reset", "delete all spots. ctrl+z undoes it", reset),
        panel.button("Done", "back to the sliders", panel.show_sliders)) }

  -- the brush is ready at once, like in Lightroom
  function M.opened()
    photo, steps = photos.open(), not module_on() and 1 or nil
    for _ = 1, FOCUS_MS // 50 do
      if dt.gui.action("iop/retouch", 1, "focus", "", "") == 1 then break end
      turns.nap(50)
    end
    draw("brush")
  end

  -- darktable switches its module on for the brush, and that counts as an edit. So it's taken back
  -- if nothing was removed
  function M.closed()
    local now, was, ours = photos.open(), photo, steps
    photo, steps = nil, nil
    if not (ours and now and was and now.id == was.id and module_on()) then return end
    local drawing = shape()
    if drawing then press(SHAPE[drawing], "off") end
    if not ask(SPOTS) then press(SPOTS, "on") end
    if ask(SPOTS) then return end
    local n = 0
    repeat
      step("undo")
      n = n + 1
    until n == ours or not module_on()
    if not module_on() then return end
    for _ = 1, n do step("redo") end           -- it was something else
    dt.gui.action("iop/retouch", 1, "enable", "off", 1)
  end

  function M.poll()
    local now = shape()
    for name in pairs(SHAPE) do light(name, name == now) end
    for name, path in pairs(TOOL) do light(name, ask(path)) end
    light("spots", not now and ask(SPOTS))
    local v = not now and opacity() or nil
    local usable = v ~= nil and v == v
    if slider.widget.sensitive ~= usable then slider.widget.sensitive = usable end
    if not usable then slider.stale = true return end
    local shown = slider.widget.value
    if not slider.stale and math.abs(shown - slider.last) > 1e-4 then
      slider.last = shown
      opacity(shown / 100)
    elseif slider.stale or math.abs(v * 100 - slider.last) > 0.5 then
      slider.widget.value = v * 100
      slider.last, slider.stale = slider.widget.value, false
    end
  end

  M.draw, M.choose, M.spots, M.size, M.reset, M.shape, M.slider, M.opacity = draw, choose, spots, size, reset, shape, slider, opacity
  return M
end
