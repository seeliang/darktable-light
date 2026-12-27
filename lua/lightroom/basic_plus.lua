--[[
  lightroom basic+ : a Lightroom-style develop panel for darktable 5.8

  Part of darktable-light (https://github.com/seeliang/darktable-light).
  See docs/basic-plus.md for what each slider drives and how to tune it.

  Sections (they fold; "one section at a time" keeps only one open):
    basic          temp, tint, exposure, contrast, highlights, shadows, whites,
                   blacks, texture, clarity, dehaze, vibrance, saturation
    tone curve     highlights, lights, darks, shadows   (tone equalizer zones)
    hsl / color    hue / saturation / luminance x 8 colours (color equalizer)
    color grading  shadows / midtones / highlights / global, blending, balance
                   (color balance rgb)

  How it works
    Every slider moves a real darktable module through dt.gui.action(), so a
    change lands in the history stack, undoes with ctrl+z and copies with
    ctrl+c / ctrl+v like any other edit.

    Lua sliders in darktable 5.8 have no change callback (only buttons,
    combo boxes, check buttons, entries and file choosers do), so a background
    job reads the sliders of the open section a few times a second while you
    are in darkroom and pushes changes. Going the other way, the panel re-reads
    darktable's values when an image is loaded and when the history changes.

  Install: scripts/apply.py --only panel (copies this file to
  <config>/lua/lightroom/ and enables it in the script manager).
]]

local dt = require "darktable"

local MODULE = "lightroom_basic_plus"
local LABEL = "lightroom basic+"
local POLL_MS = 150          -- how often the open section is checked in darkroom
local IDLE_MS = 1000         -- how often the job wakes up outside darkroom
local SYNC_DELAY_MS = 250    -- debounce for darktable -> panel sync

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- script manager integration
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local script_data = {}
script_data.metadata = {
  name = "lightroom basic+",
  purpose = "Lightroom-style basic, tone curve, HSL and color grading panel",
  author = "darktable-light",
  help = "https://github.com/seeliang/darktable-light/blob/main/docs/basic-plus.md",
}
script_data.destroy = nil
script_data.destroy_method = nil
script_data.restart = nil
script_data.show = nil

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- preferences (lua options tab)
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

dt.preferences.register(MODULE, "placement", "enum",
  "lightroom basic+: panel side",
  "right: under the histogram and module tabs, above the module list (Lightroom-like).\n" ..
  "left: in the left panel, like other Lua plugins.\nrestart darktable after changing.",
  "right", "right", "left")

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- control definitions
--
--   kind  "native"  panel shows darktable's own value (K, EV, degrees)
--         "linear"  dt = base + lr * k
--         "log2"    dt = base * 2 ^ (lr * k)
--   base  a number, or "capture": the slider's value when an image is loaded
--         and the slider is still at its default (fallback if it isn't)
--   module   if set and that module is switched off, the panel shows off_value
--   paths    one or more darktable action paths; all get the same value
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local LR = { -100, 100 }

local BASIC = {
  { label = "temp (K)", paths = { "iop/temperature/temperature" }, kind = "native",
    soft = { 2000, 12000 }, hard = { 1901, 25000 }, digits = 0, step = 50 },
  { label = "tint", paths = { "iop/temperature/tint" }, kind = "log2", base = 1.0, k = -1 / 150,
    soft = { -150, 150 } },
  { label = "exposure (EV)", paths = { "iop/exposure/exposure" }, kind = "native",
    soft = { -3, 4 }, hard = { -18, 18 }, digits = 2, step = 0.05 },
  { label = "contrast", paths = { "iop/agx/curve/contrast" }, kind = "log2",
    base = "capture", fallback = 3.0, k = 1 / 100 },
  { label = "highlights", paths = { "iop/contrastntexture/highlights" }, kind = "linear",
    base = 0, k = 1 / 100, module = "contrastntexture" },
  { label = "shadows", paths = { "iop/contrastntexture/shadows" }, kind = "linear",
    base = 0, k = 1 / 100, module = "contrastntexture" },
  { label = "whites", paths = { "iop/agx/white relative exposure" }, kind = "linear",
    base = "capture", fallback = 6.5, k = -3 / 100 },
  { label = "blacks", paths = { "iop/agx/black relative exposure" }, kind = "linear",
    base = "capture", fallback = -10, k = -5 / 100 },
  { label = "texture", paths = { "iop/contrastntexture/fine details" }, kind = "linear",
    base = 0, k = 0.5 / 100, module = "contrastntexture" },
  { label = "clarity", paths = { "iop/contrastntexture/medium details" }, kind = "linear",
    base = 0, k = 0.5 / 100, module = "contrastntexture" },
  { label = "dehaze", paths = { "iop/hazeremoval/strength" }, kind = "linear",
    base = 0, k = 1 / 100, module = "hazeremoval" },
  { label = "vibrance", paths = { "iop/colorbalancergb/global vibrance" }, kind = "linear",
    base = 0, k = 0.5 / 100, module = "colorbalancergb" },
  { label = "saturation", paths = { "iop/colorbalancergb/global saturation" }, kind = "linear",
    base = 0, k = 0.5 / 100, module = "colorbalancergb" },
}

local TE = "iop/toneequal/simple/"
local TONE = {
  { label = "highlights", paths = { TE .. "+0 EV", TE .. "-1 EV" }, kind = "linear",
    base = 0, k = 1 / 100, module = "toneequal" },
  { label = "lights", paths = { TE .. "-2 EV" }, kind = "linear",
    base = 0, k = 1 / 100, module = "toneequal" },
  { label = "darks", paths = { TE .. "-3 EV", TE .. "-4 EV" }, kind = "linear",
    base = 0, k = 1 / 100, module = "toneequal" },
  { label = "shadows", paths = { TE .. "-5 EV", TE .. "-6 EV" }, kind = "linear",
    base = 0, k = 1 / 100, module = "toneequal" },
}

-- HSL: one set of 8 sliders; the "adjust" combo box picks the page
local HSL_COLOURS = {
  { "red", "red" }, { "orange", "orange" }, { "yellow", "yellow" }, { "green", "green" },
  { "aqua", "cyan" }, { "blue", "blue" }, { "purple", "lavender" }, { "magenta", "magenta" },
}
local HSL_PAGES = {
  { name = "hue", page = "hue", base = 0, k = 30 / 100 },            -- +-100 -> +-30 degrees
  { name = "saturation", page = "saturation", base = 1, k = 1 / 100 },  -- +-100 -> x0..x2
  { name = "luminance", page = "brightness", base = 1, k = 0.5 / 100 }, -- +-100 -> x0.5..x1.5
}

-- color grading: one set of hue / saturation / luminance; "range" picks the wheel
local CB = "iop/colorbalancergb/"
local GRADE_RANGES = {
  { name = "shadows", sect = "lift", chroma = 0.5, lum = 0.5 },
  { name = "midtones", sect = "power", chroma = 0.1, lum = 0.25 },
  { name = "highlights", sect = "gain", chroma = 0.2, lum = 0.5 },
  { name = "global", sect = "offset", chroma = 0.01, lum = 0.05 },
}
local GRADE_FIXED = {
  { label = "blending", paths = { CB .. "shadows fall-off", CB .. "highlights fall-off" },
    kind = "linear", base = 0, k = 1 / 50, soft = { 5, 100 }, off_value = 50,
    module = "colorbalancergb" },
  { label = "balance", paths = { CB .. "mask middle-gray fulcrum" }, kind = "log2",
    base = 0.1845, k = -1 / 50, module = "colorbalancergb" },
}

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- state
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local running = true
local syncing = false
local sync_gen = 0
local sync_pending = false
local sections = {}          -- ordered list of section tables
local hsl_page = 1
local grade_range = 1

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- darktable access
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function in_darkroom()
  local v = dt.gui.current_view()
  return v ~= nil and v.id == "darkroom"
end

local function read_value(path)
  return dt.gui.action(path, "value", "set", "")        -- read only
end

local function at_default(path)
  return dt.gui.action(path, "value", "reset", "") == 0  -- 1 = differs
end

local function module_on(module)
  return dt.gui.action("iop/" .. module, "enable", "", "") == 1
end

local function is_nan(v) return v == nil or v ~= v end

local function clamp(v, lo, hi)
  if v < lo then return lo elseif v > hi then return hi else return v end
end

local function base_of(c)
  if c.base ~= "capture" then return c.base end
  if c.captured then return c.captured end
  local v = read_value(c.paths[1])
  if not is_nan(v) and at_default(c.paths[1]) then
    c.captured = v
    return v
  end
  return c.fallback
end

local function to_dt(c, lr)
  if c.kind == "native" then return lr end
  local base = base_of(c)
  if c.kind == "log2" then return base * 2 ^ (lr * c.k) end
  return base + lr * c.k
end

local function to_lr(c, v)
  if c.kind == "native" then return v end
  local base = base_of(c)
  if c.kind == "log2" then
    if v <= 0 or base <= 0 then return 0 end
    return math.log(v / base, 2) / c.k
  end
  return (v - base) / c.k
end

local function push(c, lr)
  local v = to_dt(c, lr)
  for _, path in ipairs(c.paths) do
    dt.gui.action(path, "value", "set", v)
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- controls
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function make_slider(c)
  local soft = c.soft or LR
  local hard = c.hard or soft
  c.widget = dt.new_widget("slider"){
    label = c.label,
    soft_min = soft[1], soft_max = soft[2],
    hard_min = hard[1], hard_max = hard[2],
    step = c.step or 1,
    digits = c.digits or 0,
    value = c.off_value or 0,
  }
  c.last = c.widget.value
  c.stale = true            -- not read from darktable yet: never pushed
  return c.widget
end

local function set_widget(c, lr)
  c.widget.value = lr
  c.last = c.widget.value  -- what the slider really holds after rounding
  c.stale = false
end

-- read darktable -> panel for one control; on = per-sync cache of module state
local function sync_control(c, on)
  if c.module and on[c.module] == nil then on[c.module] = module_on(c.module) end
  local lr
  if c.module and not on[c.module] then
    lr = c.off_value or 0
  else
    local v = read_value(c.paths[1])
    if is_nan(v) then return end
    lr = to_lr(c, v)
  end
  local hard = c.hard or c.soft or LR
  lr = clamp(lr, hard[1], hard[2])
  local tol = (c.kind == "native") and (10 ^ -(c.digits or 0)) / 2 or 0.5
  if c.stale or math.abs(lr - c.last) > tol then set_widget(c, lr) end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- HSL and grading: re-point the shared sliders at the selected page / range
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local hsl_controls = {}
for i, col in ipairs(HSL_COLOURS) do
  hsl_controls[i] = { label = col[1], dt_name = col[2], kind = "linear", module = "colorequal" }
end

local function point_hsl()
  local p = HSL_PAGES[hsl_page]
  for _, c in ipairs(hsl_controls) do
    c.paths = { "iop/colorequal/" .. p.page .. "/" .. c.dt_name }
    c.base, c.k = p.base, p.k
  end
end
point_hsl()

local grade_controls = {
  { label = "hue", kind = "native", soft = { 0, 360 }, digits = 0, module = "colorbalancergb" },
  { label = "saturation", kind = "linear", base = 0, soft = { 0, 100 }, module = "colorbalancergb" },
  { label = "luminance", kind = "linear", base = 0, module = "colorbalancergb" },
}

local function point_grade()
  local r = GRADE_RANGES[grade_range]
  grade_controls[1].paths = { CB .. r.sect .. "/hue" }
  grade_controls[2].paths = { CB .. r.sect .. "/chroma" }
  grade_controls[2].k = r.chroma / 100
  grade_controls[3].paths = { CB .. r.sect .. "/luminance" }
  grade_controls[3].k = r.lum / 100
end
point_grade()

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- sync darktable -> panel
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function sync_open()
  if not in_darkroom() then return end
  syncing = true
  sync_gen = sync_gen + 1
  local on = {}
  for _, s in ipairs(sections) do
    if s.open then
      for _, c in ipairs(s.controls) do sync_control(c, on) end
    end
  end
  sync_gen = sync_gen + 1
  syncing = false
end

local function request_sync()
  if sync_pending then return end
  sync_pending = true
  dt.control.dispatch(function()
    dt.control.sleep(SYNC_DELAY_MS)
    sync_pending = false
    sync_open()
  end)
end

local function forget_captured()
  for _, c in ipairs(BASIC) do c.captured = nil end
end

local function mark_stale(controls)
  for _, c in ipairs(controls) do c.stale = true end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- poll panel -> darktable
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function poll_once()
  for _, s in ipairs(sections) do
    if s.open then
      for _, c in ipairs(s.controls) do
        if syncing then return end
        if c.stale then goto next_control end
        local gen = sync_gen
        local v = c.widget.value
        if syncing or gen ~= sync_gen then return end
        if math.abs(v - c.last) > 1e-4 then
          c.last = v
          push(c, v)
        end
        ::next_control::
      end
    end
  end
end

local function poll_loop()
  while running and not dt.control.ending do
    if in_darkroom() then
      poll_once()
      dt.control.sleep(POLL_MS)
    else
      dt.control.sleep(IDLE_MS)
    end
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- buttons
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local AUTO_TUNE = "iop/agx/exposure range/auto tune levels"

local function auto()
  if not in_darkroom() then return end
  dt.print("lightroom basic+: auto tune levels (AgX whites / blacks)...")
  dt.gui.action(AUTO_TUNE, "", "on", 1)
  dt.control.sleep(2500)    -- give the pipeline time to deliver the picker data
  dt.gui.action(AUTO_TUNE, "", "off", 1)
  forget_captured()
  request_sync()
end

local function all_paths()
  local list, seen = {}, {}
  local function add(path, module)
    if not seen[path] then seen[path] = true; list[#list + 1] = { path, module } end
  end
  for _, c in ipairs(BASIC) do for _, p in ipairs(c.paths) do add(p, c.module) end end
  for _, c in ipairs(TONE) do for _, p in ipairs(c.paths) do add(p, c.module) end end
  for _, pg in ipairs(HSL_PAGES) do
    for _, col in ipairs(HSL_COLOURS) do add("iop/colorequal/" .. pg.page .. "/" .. col[2], "colorequal") end
  end
  for _, r in ipairs(GRADE_RANGES) do
    for _, w in ipairs({ "hue", "chroma", "luminance" }) do add(CB .. r.sect .. "/" .. w, "colorbalancergb") end
  end
  for _, c in ipairs(GRADE_FIXED) do for _, p in ipairs(c.paths) do add(p, c.module) end end
  return list
end

local function reset_panel()
  if not in_darkroom() then return end
  local on = {}
  local n = 0
  for _, item in ipairs(all_paths()) do
    local path, module = item[1], item[2]
    if module and on[module] == nil then on[module] = module_on(module) end
    if (not module or on[module]) and not at_default(path) then
      dt.gui.action(path, "value", "reset", 1)
      n = n + 1
    end
  end
  dt.print("lightroom basic+: reset " .. n .. " slider(s); ctrl+z undoes it")
  forget_captured()
  request_sync()
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- layout: foldable sections
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local solo = dt.new_widget("check_button"){
  label = "one section at a time",
  value = not dt.preferences.read(MODULE, "solo_off", "bool"),
  tooltip = "opening a section folds the others, like Lightroom's solo mode",
  clicked_callback = function(self)
    dt.preferences.write(MODULE, "solo_off", "bool", not self.value)
  end,
}

local function apply_fold(s)
  s.header.label = (s.open and "▾  " or "▸  ") .. s.title
  s.stack.active = s.open and 2 or 1
end

local function save_open()
  local names = {}
  for _, s in ipairs(sections) do if s.open then names[#names + 1] = s.name end end
  dt.preferences.write(MODULE, "open_sections", "string", table.concat(names, ","))
end

local function set_open(s, open)
  if open and solo.value then
    for _, o in ipairs(sections) do
      if o ~= s and o.open then o.open = false; apply_fold(o) end
    end
  end
  s.open = open
  apply_fold(s)
  save_open()
  if open then request_sync() end
end

local function add_section(name, title, controls, extra_top)
  local s = { name = name, title = title, controls = controls, open = false }
  local body = dt.new_widget("box"){ orientation = "vertical" }
  if extra_top then body[#body + 1] = extra_top end
  for _, c in ipairs(controls) do body[#body + 1] = make_slider(c) end
  s.stack = dt.new_widget("stack"){
    h_size_fixed = false,
    v_size_fixed = false,
    dt.new_widget("box"){ orientation = "vertical" },   -- page 1: folded (empty)
    body,                                               -- page 2: open
  }
  s.header = dt.new_widget("button"){
    label = "▸  " .. title,
    halign = "start",
    tooltip = "click to fold / unfold",
    clicked_callback = function() set_open(s, not s.open) end,
  }
  sections[#sections + 1] = s
  return s
end

local hsl_combo = dt.new_widget("combobox"){
  label = "adjust",
  tooltip = "which HSL page the 8 colour sliders change",
  selected = 1,
  changed_callback = function(self)
    hsl_page = self.selected
    point_hsl()
    mark_stale(hsl_controls)
    request_sync()
  end,
  "hue", "saturation", "luminance",
}

local grade_combo = dt.new_widget("combobox"){
  label = "range",
  tooltip = "which colour wheel the hue / saturation / luminance sliders change",
  selected = 1,
  changed_callback = function(self)
    grade_range = self.selected
    point_grade()
    mark_stale(grade_controls)
    request_sync()
  end,
  "shadows", "midtones", "highlights", "global",
}

-- the grading section shows range + 3 shared sliders + blending / balance
local grade_all = {}
for _, c in ipairs(grade_controls) do grade_all[#grade_all + 1] = c end
for _, c in ipairs(GRADE_FIXED) do grade_all[#grade_all + 1] = c end

add_section("basic", "basic", BASIC)
add_section("tone", "tone curve", TONE)
add_section("hsl", "hsl / color", hsl_controls, hsl_combo)
add_section("grade", "color grading", grade_all, grade_combo)

local function restore_open()
  local saved = dt.preferences.read(MODULE, "open_sections", "string")
  if saved == nil or saved == "" then saved = "basic" end
  for _, s in ipairs(sections) do
    s.open = string.find("," .. saved .. ",", "," .. s.name .. ",", 1, true) ~= nil
  end
end
restore_open()

local buttons = dt.new_widget("box"){
  orientation = "horizontal",
  dt.new_widget("button"){
    label = "auto",
    tooltip = "AgX auto tune levels: sets whites and blacks from the image",
    clicked_callback = function() auto() end,
  },
  dt.new_widget("button"){
    label = "reset panel",
    tooltip = "reset every slider this panel controls (not crop, lens, denoise...).\nctrl+z undoes it",
    clicked_callback = function() reset_panel() end,
  },
}

local main = dt.new_widget("box"){ orientation = "vertical", buttons, solo }
for _, s in ipairs(sections) do
  main[#main + 1] = s.header
  main[#main + 1] = s.stack
end

-- GtkStack only switches to a page that is already shown, so the fold state is
-- applied again shortly after darktable has shown the panel
local function apply_all_folds_later(ms)
  dt.control.dispatch(function()
    dt.control.sleep(ms)
    for _, s in ipairs(sections) do apply_fold(s) end
  end)
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- register
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local placement = dt.preferences.read(MODULE, "placement", "enum")
local container = placement == "left"
  and { "DT_UI_CONTAINER_PANEL_LEFT_CENTER", 99 }
  -- right top holds the histogram (1000) and the module tabs (999); with 1000
  -- the panel lands under the tabs and search box, above the module list
  -- (checked with tests/run-probe.sh). darktable moves right-center libs to
  -- the left in darkroom (dt_lib_get_container), so right top is the only way.
  or { "DT_UI_CONTAINER_PANEL_RIGHT_TOP", 1000 }

dt.register_lib(
  MODULE, LABEL, true, true,
  { [dt.gui.views.darkroom] = container },
  main,
  function(self, old_view, new_view)   -- view_enter
    apply_all_folds_later(300)
    request_sync()
  end,
  nil
)

main.reset_callback = function() reset_panel() end
apply_all_folds_later(300)

local function on_image_loaded(event, clean, image)
  forget_captured()
  for _, sec in ipairs(sections) do mark_stale(sec.controls) end
  request_sync()
end

local function on_history_changed(event, image)
  request_sync()
end

local function start()
  running = true
  dt.register_event(MODULE, "darkroom-image-loaded", on_image_loaded)
  dt.register_event(MODULE, "darkroom-image-history-changed", on_history_changed)
  dt.control.dispatch(poll_loop)
end
start()

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- script manager: hide / show
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function destroy()
  running = false
  dt.gui.libs[MODULE].visible = false
  dt.destroy_event(MODULE, "darkroom-image-loaded")
  dt.destroy_event(MODULE, "darkroom-image-history-changed")
end

local function restart()
  if not running then start() end
  dt.gui.libs[MODULE].visible = true
end

-- used by tests/probe.lua; harmless otherwise
script_data.panel = { sections = sections, set_open = set_open, auto = auto, reset = reset_panel }

script_data.destroy = destroy
script_data.destroy_method = "hide"
script_data.restart = restart
script_data.show = restart

return script_data
