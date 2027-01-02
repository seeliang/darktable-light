--[[
  reset: sets one slider or a whole section back, and makes the buttons for it.

  Like in Lightroom, they only show up while the mouse is over a name:
    a slider's name      turns into the word "Reset"; a click sets the slider back
    a section's name     an arrow at its right end; a click sets the whole section back.
                         Beside it the eye (lib/eye.lua)

  darktable doesn't tell a plugin where the mouse is, and a slider's name can't change by itself. So
  the slider gets no name, a button over its empty place shows it, and the style file swaps the
  words (config/hide-darktable.css, #lr_name and #lr_hover). Where the button lies, the slider
  can't be dragged: so it's as wide as the name and ends above the slider's handle. Without the
  style file the sliders have darktable's own name, and there is no reset.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local icon = require "lightroom/lib/icon"

local function has_style()
  local f = io.open(dt.configuration.config_dir .. "/user.css", "rb")
  if not f then return true end                -- Lua can't open every folder on Windows
  local text = f:read("a")
  f:close()
  return text:find("#lr_name", 1, true) ~= nil
end

local function box(name, orientation, ...)
  local b = dt.new_widget("box"){ orientation = orientation, ... }
  if name then b.name = name end
  return b
end

-- panel = what it needs from basic_plus.lua
return function(panel)
  local R = {}
  local act, module_on, cap = panel.act, panel.module_on, panel.cap
  local styled = has_style()

  -- darktable's own start value is the neutral one: as shot, for the white balance
  local function darktables(c) return c.paths and (c.kind == "native" or c.as_shot or c.no_reset) end

  local function back(path)
    if panel.at_default(path) then return 0 end
    act(path, "value", "reset", 1)
    return 1
  end

  -- Temp and Tint move each other a little. So with both set back the white balance isn't quite
  -- As Shot, and its list says something else: darktable's own button does it exactly
  local WB = "iop/temperature/"
  local OTHER = { [WB .. "temperature"] = WB .. "tint", [WB .. "tint"] = WB .. "temperature" }
  local function as_shot() act(WB .. "settings/as shot", "", "on", 1) end

  function R.slider(c)
    if not panel.in_darkroom() or c.stale or not c.widget.sensitive then return end
    if darktables(c) then
      local other = OTHER[c.paths[1]]
      local both = other and panel.at_default(other)
      for _, path in ipairs(c.paths) do back(path) end
      if both then as_shot() end
      panel.request_sync()
    else
      c.widget.value = c.off_value or 0        -- and from there like a slider you moved
    end
  end

  -- the name darktable writes on the slider: none if R.named does it
  function R.own_name(c)
    if not styled or c.shape then return cap(c.label) end
  end

  -- what goes on the page for a slider. Two boxes: an appended widget only gets the width it needs
  function R.named(c)
    if R.own_name(c) then return c.widget end
    local name = dt.new_widget("button"){ label = cap(c.label), ellipsize = "none", clicked_callback = turns.callback(R.slider, c) }
    name.name = "lr_name"
    name.halign = "start"                      -- its words; only works once it has them
    local word = dt.new_widget("label"){ label = "Reset", halign = "start" }
    word.name = "lr_name_reset"
    local line = box("lr_name_line", "horizontal")
    line[1] = box(nil, "vertical", name, word)
    return box(nil, "vertical", c.widget, line)
  end

  -- these sliders to Lightroom's neutral. on = which modules are on, asked for once
  function R.controls(list, on)
    local n, white_balance = 0, false
    for _, c in ipairs(list) do
      if c.module and on[c.module] == nil then on[c.module] = module_on(c.module) end
      if c.kind == "toggle" or c.no_reset or c.module and not on[c.module] then             -- nothing to do
      elseif darktables(c) then
        local before = n
        for _, path in ipairs(c.paths) do n = n + back(path) end
        white_balance = white_balance or n > before and OTHER[c.paths[1]] ~= nil
      else
        local v, neutral = panel.read_value(c.paths[1]), c.off_value or 0
        if v == v and math.abs(panel.to_lr(c, v) - neutral) > panel.tol_of(c) then panel.push(c, neutral) n = n + 1 end
      end
    end
    if white_balance then as_shot() end
    return n
  end

  -- darktable's sliders { path, module } that share one of ours: the colors, the wheels
  function R.shared(list, on)
    local n = 0
    for _, item in ipairs(list or {}) do
      if on[item[2]] == nil then on[item[2]] = module_on(item[2]) end
      if on[item[2]] then n = n + back(item[1]) end
    end
    return n
  end

  local function whole(s, on)
    for _, c in ipairs(s.controls) do
      if c.kind == "toggle" and module_on(c.module) and (not c.get or c.get()) then
        if c.set then c.set(false) else panel.set_module(c.module, false) end
      end
    end
    for _, module in ipairs(s.modules or {}) do            -- it has more than our sliders show
      if module_on(module) then
        act("iop/" .. module, "reset", "activate", 1)
        panel.set_module(module, false)
      end
      on[module] = false
    end
    R.controls(s.controls, on)
    R.shared(s.shared, on)
    for _, sub in ipairs(s.subs) do whole(sub, on) end
  end

  function R.section(s)
    if not panel.in_darkroom() then return end
    local top = s
    while top.parent do top = top.parent end
    panel.eye.back(top)
    whole(s, {})
    dt.print(cap(s.title) .. " is reset. Ctrl+Z undoes it")
    panel.changed()
  end

  function R.heading(s)
    if not styled then return s.header end
    s.header.name = "lr_head"
    s.reset_icon = icon("reset", "Reset", "reset " .. cap(s.title), turns.callback(R.section, s))
    local row = box(nil, "horizontal", s.header)
    local icons = box(s.eyeless and "lr_hover" or "lr_hover2", "horizontal")
    if not s.eyeless then icons[1] = panel.eye.icon(s) end
    icons[#icons + 1] = s.reset_icon.widget
    row[#row + 1] = icons
    return row
  end

  return R
end
