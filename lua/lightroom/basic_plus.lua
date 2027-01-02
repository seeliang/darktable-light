--[[
  lightroom basic+ : a Lightroom-style develop panel for darktable 5.8

  Part of darktable-light (https://github.com/seeliang/darktable-light).
  See docs/basic-plus.md for what each slider drives and how to tune it.

  Laid out like the newer Lightroom app's Edit panel: icons at the right edge, and one
  page at a time beside them.
    edit           the sliders below
    versions       darktable's panel in the left column; also keywords, info, history
    crop, remove   own pages (lib/crop.lua, lib/remove.lua); darktable's own module does the work
    masking        a page of its own
    "..."          show all darktable panels, preferences, reset and a few switches

  The sliders:
    top            auto, black & white, tone mapper (Lightroom's Profile)
    light          exposure, contrast, highlights, shadows, whites, blacks
      curve        highlights, lights, darks, shadows   (tone equalizer zones)
    color          temp, tint, vibrance, saturation
      color mixer    hue / saturation / luminance x 8 colours (color equalizer)
      color grading  shadows / midtones / highlights / global (color balance rgb)
    effects        texture, clarity, dehaze, glow, vignette, grain
    detail         sharpening, radius, masking, noise reduction
    optics         remove chromatic aberration, defringe, lens corrections
    geometry       rotate, vertical, horizontal; straighten automatically opens
                   darktable's perspective tool
    calibration    red / green / blue primary hue and saturation (rgb primaries)

  Masks: a darktable mask limits a whole module, so each mask is its own copy of
  color balance rgb, which can do all the mask's sliders. Every slider in the
  sections addresses the first copy of its module (FIRST), never a mask's.

  How it works
    Every slider moves a real darktable module through dt.gui.action(), so a
    change lands in the history stack, undoes with ctrl+z and copies with
    ctrl+c / ctrl+v like any other edit.

    Lua sliders in darktable 5.8 have no change callback (only buttons,
    combo boxes, check buttons, entries and file choosers do), so a background
    job reads the sliders of the open section a few times a second while you
    are in darkroom and pushes changes. Going the other way, the panel re-reads
    darktable's values when an image is loaded and after every edit (the
    preview pipe finishing), so darktable sliders and ctrl+z show up here too.

  Install: scripts/apply.py --only panel (copies this file to
  <config>/lua/lightroom/ and enables it in the script manager).
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"     -- every job and callback that talks to the window
local window = require "lightroom/lib/window"
local icon = require "lightroom/lib/icon"
local photos = require "lightroom/lib/photos"
local presets_mod = require "lightroom/lib/presets"

local MODULE = "lightroom_basic_plus"
local LABEL = "lightroom basic+"
local POLL_MS = 150          -- how often the open section is checked in darkroom
local IDLE_MS = 1000         -- how often the job wakes up outside darkroom
local SYNC_DELAY_MS = 250    -- debounce for darktable -> panel sync
local FIRST = 1               -- module copy the panel drives: the first one, not a mask's
local AUTO_SHORTCUT = "lightroom basic+ auto"   -- action path lua/<this>

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- script manager integration
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local script_data = {}
script_data.metadata = {
  name = "lightroom basic+",
  purpose = "Lightroom-style Edit panel: light, color, effects, detail, optics, geometry, calibration",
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

dt.preferences.register(MODULE, "max_rows", "integer",
  "lightroom basic+: most slider rows open at once (right side)",
  "the right column's top part doesn't scroll, so too many open sections don't fit on\n" ..
  "the screen. opening a section past this folds the one opened longest ago.\n" ..
  "a section counts its rows + 1 for the header (light = 7). 0 = no limit.\n" ..
  "not used on the left side.",
  20, 0, 200)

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

-- labels are shown in sentence case, like Lightroom and darktable's sentence-case
-- languages (en@truecase, en@lightroom); tables and tests keep lowercase names.
-- (darktable translates a Lua label that matches one of its own strings, so
-- without this some labels came out capitalized and others not)
local SHOWN = { ["black & white"] = "B&W", ["temp (K)"] = "Temp (K)" }
local function cap(s)
  return SHOWN[s] or (s:gsub("^%l", string.upper))
end

-- tone mappers the "tone mapper" switch offers (Lightroom's Profile spot). Exactly
-- one should be on: picking one switches it on and every other tone mapper off.
-- contrast / whites / blacks drive whichever is active.
local TONE_MAPPERS = {
  { name = "AgX", module = "agx",
    contrast = "iop/agx/curve/contrast", contrast_base = 3.0,
    whites = "iop/agx/white relative exposure", whites_base = 6.5,
    blacks = "iop/agx/black relative exposure", blacks_base = -10 },
  { name = "filmic", module = "filmicrgb",
    contrast = "iop/filmicrgb/contrast", contrast_base = 1.0,
    whites = "iop/filmicrgb/white relative exposure", whites_base = 4.0,
    blacks = "iop/filmicrgb/black relative exposure", blacks_base = -8.0 },
}
-- also tone curves over the whole image: switched off when a tone mapper is picked
local OTHER_TONE_MODULES = { "sigmoid", "basecurve" }

local BASIC = {
  -- darktable's monochrome module; it runs after HSL, so the HSL luminance
  -- sliders act as Lightroom's B&W mix
  { label = "black & white", kind = "toggle", module = "monochrome" },
  { label = "temp (K)", paths = { "iop/temperature/temperature" }, kind = "native",
    soft = { 2000, 12000 }, hard = { 1901, 25000 }, digits = 0, step = 50, css_name = "lr_temp" },
  { label = "tint", paths = { "iop/temperature/tint" }, kind = "log2", base = 1.0, k = -1 / 150,
    soft = { -150, 150 }, css_name = "lr_tint", as_shot = true },
  -- 0 = darktable's starting exposure (+0.7 EV for raws), like Lightroom's 0
  { label = "exposure", paths = { "iop/exposure/exposure" }, kind = "linear",
    base = "capture", fallback = 0.7, not_raw = 0, k = 1, soft = { -5, 5 }, hard = { -18, 18 },
    digits = 2, step = 0.05 },
  { label = "contrast", tm = "contrast", paths = { "iop/agx/curve/contrast" }, kind = "log2",
    base = "capture", fallback = 3.0, k = 1 / 100 },
  { label = "highlights", paths = { "iop/contrastntexture/highlights" }, kind = "linear",
    base = 0, k = 1 / 100, module = "contrastntexture" },
  { label = "shadows", paths = { "iop/contrastntexture/shadows" }, kind = "linear",
    base = 0, k = 1 / 100, module = "contrastntexture" },
  { label = "whites", tm = "whites", paths = { "iop/agx/white relative exposure" }, kind = "linear",
    base = "capture", fallback = 6.5, k = -3 / 100 },
  { label = "blacks", tm = "blacks", paths = { "iop/agx/black relative exposure" }, kind = "linear",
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

local basic_by_label = {}
for _, c in ipairs(BASIC) do basic_by_label[c.label] = c end
local act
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

-- detail: sharpen + denoise (profiled)
local DETAIL = {
  { label = "sharpening", paths = { "iop/sharpen/amount" }, kind = "linear",
    base = 0, k = 1 / 100, soft = { 0, 150 }, module = "sharpen" },
  { label = "radius", paths = { "iop/sharpen/radius" }, kind = "native",
    soft = { 0.5, 6 }, hard = { 0, 99 }, digits = 1, step = 0.1 },
  { label = "masking", paths = { "iop/sharpen/threshold" }, kind = "linear",
    base = 0, k = 0.1, soft = { 0, 100 }, module = "sharpen" },
  { label = "noise reduction", paths = { "iop/denoiseprofile/strength" }, kind = "linear",
    base = 0, k = 1 / 50, soft = { 0, 100 }, hard = { 0, 200 }, module = "denoiseprofile" },
}

-- lens corrections + transform: two module switches, then rotate and perspective
local LENS = {
  { label = "enable profile corrections", kind = "toggle", module = "lens" },
  { label = "remove chromatic aberration", kind = "toggle", module = "cacorrectrgb" },
  -- how much of it: 25 is what the switch above starts with
  { label = "defringe", paths = { "iop/cacorrectrgb/strength" }, kind = "linear",
    base = 0, k = 2 / 100, soft = { 0, 100 }, module = "cacorrectrgb" },
  { label = "rotate", paths = { "iop/ashift/rotation" }, kind = "linear",
    base = 0, k = -1, soft = { -10, 10 }, hard = { -45, 45 }, digits = 1, step = 0.1,
    module = "ashift" },  -- k = -1: darktable shows rotation with factor -1
  { label = "vertical", paths = { "iop/ashift/lens shift (vertical)" }, kind = "linear",
    base = 0, k = 1 / 100, module = "ashift" },
  { label = "horizontal", paths = { "iop/ashift/lens shift (horizontal)" }, kind = "linear",
    base = 0, k = 1 / 100, module = "ashift" },
  { label = "aspect", paths = { "iop/ashift/aspect adjust" }, kind = "log2",
    base = 1, k = 1 / 100, module = "ashift", nan_as_zero = true,
    before_push = function()
      if act("iop/ashift/lens model", "selection", "", "") == -1 then
        act("iop/ashift/lens model", "selection", "last", 1)
      end
    end },
  { label = "constrain crop", kind = "toggle", module = "ashift",
    tooltip = "automatically crop away black edges after perspective correction",
    get = function() return act("iop/ashift/automatic cropping", "selection", "", "") ~= -1 end,
    set = function(on)
      act("iop/ashift/automatic cropping", "selection", "first", 1)              -- off
      if on then act("iop/ashift/automatic cropping", "selection", "next", 1) end  -- largest area
    end },
}

-- effects: post-crop vignette (vignetting) and grain
local GRAIN_SCALE_FACTOR = 213.2   -- src/iop/grain.c: coarseness is stored as ISO / 213.2
local EFFECTS = {
  -- only the bright parts glow: darktable starts at 90 % brightness, which is hardly visible
  { label = "glow", paths = { "iop/bloom/strength" }, kind = "linear",
    base = 0, k = 0.5, soft = { 0, 100 }, module = "bloom", also = { ["iop/bloom/threshold"] = 75 } },
  { label = "glow size", paths = { "iop/bloom/size" }, kind = "linear",
    base = 0, k = 1, soft = { 0, 100 }, off_value = 20, module = "bloom",
    before_push = function()                       -- alone it changes nothing, like in Lightroom
      if act("iop/bloom", "enable", "", "") ~= 1 then act("iop/bloom/strength", "value", "set", 0) end
    end },
  { label = "vignette amount", paths = { "iop/vignette/brightness" }, kind = "linear",
    base = 0, k = 1 / 100, module = "vignette",
    also = { ["iop/vignette/saturation"] = 0 } },  -- Lightroom's vignette doesn't desaturate
  { label = "midpoint", paths = { "iop/vignette/fall-off start" }, kind = "linear",
    base = 0, k = 1.6, soft = { 0, 100 }, off_value = 50, module = "vignette" },
  { label = "roundness", paths = { "iop/vignette/shape" }, kind = "log2",
    base = 1, k = -1 / 100, module = "vignette" },
  { label = "feather", paths = { "iop/vignette/fall-off radius" }, kind = "linear",
    base = 0, k = 1, soft = { 0, 100 }, off_value = 50, module = "vignette" },
  { label = "grain amount", paths = { "iop/grain/strength" }, kind = "linear",
    base = 0, k = 1, soft = { 0, 100 }, module = "grain" },
  { label = "grain size", paths = { "iop/grain/coarseness" }, kind = "log2",
    base = 100 / GRAIN_SCALE_FACTOR, k = 6 / 100, soft = { 0, 100 }, no_reset = true },
}

-- calibration: rgb primaries (hue +-100 -> +-20 degrees, saturation +-100 -> purity x0.5..x1.5)
local CALIB = {}
do
  local DEG20 = 20 * math.pi / 180
  for _, col in ipairs({ "red", "green", "blue" }) do
    CALIB[#CALIB + 1] = { label = col .. " hue", paths = { "iop/primaries/" .. col .. " hue" },
      kind = "linear", base = 0, k = DEG20 / 100, module = "primaries" }
    CALIB[#CALIB + 1] = { label = col .. " saturation", paths = { "iop/primaries/" .. col .. " purity" },
      kind = "linear", base = 1, k = 0.5 / 100, module = "primaries" }
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- state
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local running = true
local syncing = false
local sync_gen = 0
local sync_pending = false
local sections = {}          -- ordered list of section tables
local open_counter = 0       -- order in which sections were opened (for the row cap)
local hsl_page = 1
local tm_index = 1           -- tone mapper the panel drives (TONE_MAPPERS index)
local tm_shown = 1           -- entry the switch shows; then "pick one", "Original"
local tm_warn_pending = false
local grade_range = 1
local mask = { on = false }  -- the masking tool; filled in below
local top_controls = {}      -- shown above the sections; filled with the layout below

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- darktable access
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function in_darkroom()
  local v = turns.view()
  return v ~= nil and v.id == "darkroom"
end

-- every module access goes through here, so it always means the first copy
act = function(path, element, effect, size)
  return dt.gui.action(path, FIRST, element, effect, size)
end

local function read_value(path)
  return act(path, "value", "set", "")        -- read only
end

local function at_default(path)
  return act(path, "value", "reset", "") == 0  -- 1 = differs
end

local function module_on(module)
  return act("iop/" .. module, "enable", "", "") == 1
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
  if c.not_raw then                            -- darktable starts a JPG somewhere else
    local photo = photos.open()
    if photo then c.captured = photo.is_raw and c.fallback or c.not_raw return c.captured end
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

local reset, eye               -- lib/reset.lua, lib/eye.lua: set sliders back, hide a section's edits
local function push(c, lr)
  if c.paths then eye.touched(c) end
  if c.before_push then c.before_push() end
  local v = to_dt(c, lr)
  for _, path in ipairs(c.paths) do
    act(path, "value", "set", v)
  end
  for path, fixed in pairs(c.also or {}) do
    local cur = read_value(path)
    if not is_nan(cur) and math.abs(cur - fixed) > 1e-6 then
      act(path, "value", "set", fixed)
    end
  end
end

local function set_module(module, on)
  if module_on(module) ~= on then
    act("iop/" .. module, "enable", on and "on" or "off", 1)
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- controls
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function make_slider(c)
  local soft = c.soft or LR
  local hard = c.hard or soft
  c.widget = dt.new_widget("slider"){
    label = reset.own_name(c),
    soft_min = soft[1], soft_max = soft[2],
    hard_min = hard[1], hard_max = hard[2],
    step = c.step or 1,
    digits = c.digits or 0,
    value = c.off_value or 0,
  }
  c.widget.name = c.css_name or "lr_slider"
  c.last = c.widget.value
  c.stale = true            -- not read from darktable yet: never pushed
  return reset.named(c)
end

-- module switch: a check button has a click callback, so no polling needed. Setting .value from
-- sync also "clicks" it, and that click can come when the next photo is open already: only a
-- value that sync hasn't set (c.shown) is yours.
local function make_toggle(c)
  c.widget = dt.new_widget("check_button"){
    label = cap(c.label),
    tooltip = c.tooltip,
    value = false,
    clicked_callback = turns.callback(function(self)
      if c.stale or self.value == c.shown or not in_darkroom() then return end
      c.shown = self.value
      eye.touched(c)
      if c.set then c.set(c.shown) else set_module(c.module, c.shown) end
    end),
  }
  return c.widget
end

local function set_widget(c, lr)
  c.widget.value = lr
  c.last = c.widget.value  -- what the slider really holds after rounding
  c.stale = false
end

-- half the last shown digit: smaller differences are rounding, not edits
local function tol_of(c)
  return (10 ^ -(c.digits or 0)) / 2
end

-- read darktable -> panel for one control; on = per-sync cache of module state
local function sync_control(c, on)
  if c.module and on[c.module] == nil then on[c.module] = module_on(c.module) end
  if c.kind == "toggle" then
    if not c.stale and c.shown ~= nil and c.widget.value ~= c.shown then return end  -- clicked, and not done yet
    c.shown = on[c.module] and (not c.get or c.get())
    c.stale = false
    if c.widget.value ~= c.shown then c.widget.value = c.shown end
    return
  end
  -- a panel change the poller hasn't pushed yet (slider being dragged): leave it
  if not c.stale and math.abs(c.widget.value - c.last) > 1e-4 then return end
  local lr
  if c.module and not on[c.module] then
    lr = c.off_value or 0
  else
    local v = read_value(c.paths[1])
    if is_nan(v) then
      if c.nan_as_zero then lr = c.off_value or 0 else return end
    else
      lr = to_lr(c, v)
    end
  end
  local hard = c.hard or c.soft or LR
  lr = clamp(lr, hard[1], hard[2])
  if c.stale or math.abs(lr - c.last) > tol_of(c) then set_widget(c, lr) end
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

local function point_tone_mapper(i)
  tm_index = i
  local tm = TONE_MAPPERS[i]
  for _, c in ipairs(BASIC) do
    if c.tm then
      local path = tm[c.tm]
      if c.paths[1] ~= path then
        c.paths = { path }
        c.fallback = tm[c.tm .. "_base"]
        c.captured = nil
        c.stale = true
      end
    end
  end
end

local tm_switch   -- the combobox, created with the layout below
local wb = { shown = 1 }
-- Camera Raw's values. Its Tint counts from the color of a glowing body, darktable's from daylight
-- (above 4000 K): Adobe's +10 is our 0 there, and one of our steps is about 2.5 of Adobe's
local WB_PRESETS = {
  { name = "As Shot", as_shot = true },
  { name = "Daylight", temp = 5500, tint = 0 },
  { name = "Cloudy", temp = 6500, tint = 0 },
  { name = "Shade", temp = 7500, tint = 0 },
  { name = "Tungsten", temp = 2850, tint = 0 },
  { name = "Fluorescent", temp = 3800, tint = 8 },
  { name = "Flash", temp = 5500, tint = -4 },
  { name = "Custom", custom = true },
}

local function wb_picker_on()
  return act("iop/temperature/settings/from image area", "", "", "") == 1
end

local function sync_wb()
  if wb.pick_icon then wb.pick_icon:show("eyedropper", in_darkroom() and wb_picker_on()) end
  if not wb.combo then return end
  local want
  if act("iop/temperature/settings/as shot", "", "", "") == 1 then
    want = 1
  else
    local temp = read_value("iop/temperature/temperature")
    local tint_v = read_value("iop/temperature/tint")
    if not is_nan(temp) and not is_nan(tint_v) then
      local tint_lr = to_lr(basic_by_label["tint"], tint_v)
      for i, p in ipairs(WB_PRESETS) do
        if p.temp and math.abs(temp - p.temp) <= 30 and math.abs(tint_lr - p.tint) < 2 then
          want = i
          break
        end
      end
    end
    want = want or #WB_PRESETS
  end
  if wb.shown ~= want then
    wb.shown = want
    wb.combo.selected = want
  end
end

-- which tone mappers are on; points the panel at the active one and shows it
-- in the switch ("pick one" when none or several are on). on = module cache.
local function sync_tone_mapper(on, photo)
  local function is_on(m)
    if on[m] == nil then on[m] = module_on(m) end
    return on[m]
  end
  local active = {}
  for i, tm in ipairs(TONE_MAPPERS) do
    if is_on(tm.module) then active[#active + 1] = i end
  end
  local others = {}
  for _, m in ipairs(OTHER_TONE_MODULES) do
    if is_on(m) then others[#others + 1] = m end
  end
  local ok = #active == 1 and #others == 0
  -- a jpg is finished already: none on is right, and Lightroom calls its profile Original
  local original = #active + #others == 0 and not photo.is_raw
  if #active >= 1 and active[1] ~= tm_index then
    -- several on: drive the first (AgX), so sliders keep working
    local keep = false
    for _, i in ipairs(active) do if i == tm_index then keep = true end end
    if not keep then point_tone_mapper(active[1]) end
  end
  local show = ok and active[1] or #TONE_MAPPERS + (original and 2 or 1)
  if tm_switch and tm_shown ~= show then
    tm_shown = show                -- set first: the callback compares against it
    tm_switch.selected = show
  end
  if tm_warn_pending and photos.open() == photo then     -- not if Edit was closed meanwhile
    tm_warn_pending = false
    if not ok and not original then
      local names = {}
      for _, i in ipairs(active) do names[#names + 1] = TONE_MAPPERS[i].module end
      for _, m in ipairs(others) do names[#names + 1] = m end
      dt.print("lightroom basic+: " .. (#names == 0 and "no tone mapper is on" or
        (table.concat(names, " + ") .. (#names == 1 and " is on" or #names == 2 and " are both on (tone-mapped twice)"
          or (" are all on (tone-mapped " .. #names .. " times)")))) ..
        ". pick one at the top of the panel")
    end
  end
end

local tool_open                -- the page or tool that is open, one of TOOLS
local crop_ui                  -- the Crop page
local remove_ui                -- the Remove page
local p3                       -- the pages of lib/presets.lua

local function sync_open()
  local photo = photos.open()
  if not photo then return end
  syncing = true
  sync_gen = sync_gen + 1
  local on = {}
  sync_tone_mapper(on, photo)
  sync_wb()
  for _, c in ipairs(top_controls) do sync_control(c, on) end
  for _, s in ipairs(sections) do
    if s.open and (not s.parent or s.parent.open) then
      for _, c in ipairs(s.controls) do sync_control(c, on) end
    end
  end
  if tool_open and tool_open.name == "crop" then crop_ui.sync(on) end
  if tool_open and tool_open.name == "favorites" then p3.sync_favorites(on) end
  if mask.on then mask.sync() end
  eye.show()
  sync_gen = sync_gen + 1
  syncing = false
end

local function request_sync()
  if sync_pending then return end
  sync_pending = true
  turns.dispatch(function()
    turns.nap(SYNC_DELAY_MS)
    sync_pending = false
    sync_open()
  end)
end

-- user picked a tone mapper: switch it on, every other tone mapper off
local function pick_tone_mapper(i)
  if not in_darkroom() then return end
  local tm = TONE_MAPPERS[i]
  set_module(tm.module, true)
  local off = {}
  for j, other in ipairs(TONE_MAPPERS) do
    if j ~= i and module_on(other.module) then set_module(other.module, false); off[#off + 1] = other.module end
  end
  for _, m in ipairs(OTHER_TONE_MODULES) do
    if module_on(m) then set_module(m, false); off[#off + 1] = m end
  end
  point_tone_mapper(i)
  tm_shown = i
  dt.print("lightroom basic+: tone mapper " .. tm.name ..
    (#off > 0 and (" (switched off: " .. table.concat(off, ", ") .. ")") or "") .. "; ctrl+z undoes it")
  request_sync()
end

local function forget_captured()
  for _, c in ipairs(BASIC) do c.captured = nil end
  crop_ui.photo_changed()
  p3.forget_favorites()
end

do
  local panel = { act = act, read_value = read_value, at_default = at_default, module_on = module_on,
    set_module = set_module, in_darkroom = in_darkroom, push = push, to_lr = to_lr, tol_of = tol_of, cap = cap,
    sections = function() return sections end, reset_controls = function(list) reset.controls(list, {}) end,
    request_sync = request_sync, changed = function() forget_captured() request_sync() end }
  eye = require("lightroom/lib/eye")(panel)
  panel.eye = eye
  reset = require("lightroom/lib/reset")(panel)
end

local function mark_stale(controls)
  for _, c in ipairs(controls) do c.stale = true end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- poll panel -> darktable
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function poll_control(c)
  if syncing or c.stale or c.kind == "toggle" then return end
  local gen = sync_gen
  local v = c.widget.value
  if syncing or gen ~= sync_gen then return end
  if math.abs(v - c.last) > 1e-4 then
    c.last = v
    push(c, v)
  end
end

local function poll_once()
  if mask.on and not syncing then mask.poll() end
  if tool_open and tool_open.name == "crop" then crop_ui.poll() end
  if tool_open and tool_open.name == "remove" and not tool_open.opening then remove_ui.poll() end
  if tool_open and tool_open.name == "favorites" then p3.poll_favorites() end
  for _, s in ipairs(sections) do
    if s.open then
      for _, c in ipairs(s.controls) do
        if syncing then return end
        poll_control(c)
      end
    end
  end
end

local check_applied, show_strip -- defined with the tools below
local function poll_loop()
  while running and not dt.control.ending do
    if in_darkroom() then
      poll_once()
      check_applied()
      show_strip()
      turns.nap(POLL_MS)
    else
      turns.nap(IDLE_MS)
    end
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- buttons
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

-- Auto: measure the photo, set the Light sliders, measure again. A plugin can't read
-- pixels, but it can export: a 240 px copy takes about half a second and is read here.
-- The numbers below are lightness, 0 (black) to 100 (white).
local AUTO_PX = 240
local AUTO_MIDDLE = 47        -- where the middle of the photo should end up...
local AUTO_STRENGTH = 0.7     -- ...going this much of the way, so a night stays a night
local auto_running = false

-- the photo as it looks now, edits included: a function lightness(percent), or nil
local function measure()
  -- asking for the photo also saves its latest edits, which the export reads
  local photo = photos.open()
  if not photo then return nil end
  local format = dt.new_format("ppm")
  format.max_width, format.max_height = AUTO_PX, AUTO_PX
  local name = dt.configuration.tmp_dir .. "/lightroom_auto_" .. photo.id .. ".ppm"
  local ok, data = pcall(turns.outside, function()
    if not format:write_image(photo, name, false) then return nil end
    local f = io.open(name, "rb")
    if not f then return nil end
    local d = f:read("a")
    f:close()
    return d
  end)
  os.remove(name)
  if not ok or not data then return nil end
  local w, h, max, first = data:match("^P6%s+(%d+)%s+(%d+)%s+(%d+)%s()")
  w, h, max = tonumber(w), tonumber(h), tonumber(max)
  if not w then return nil end
  local bytes = max > 255 and 6 or 3
  local unpack_as = max > 255 and ">I2I2I2" or "BBB"
  local pixels = math.min(w * h, (#data - first + 1) // bytes)
  if pixels < 1 then return nil end
  -- the export can be bigger when the user's own export setting is a scale
  local stride = math.max(1, pixels // (AUTO_PX * AUTO_PX))
  local function linear(v)
    v = v / max
    return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
  end
  local light, sat = {}, {}
  for i = 0, pixels - 1, stride do
    local r, g, b = string.unpack(unpack_as, data, first + bytes * i)
    local lr, lg, lb = linear(r), linear(g), linear(b)
    local y = 0.2126 * lr + 0.7152 * lg + 0.0722 * lb
    light[#light + 1] = y > 0.008856 and 116 * y ^ (1 / 3) - 16 or 903.3 * y
    local rn, gn, bn = r / max, g / max, b / max
    local hi, lo = math.max(rn, gn, bn), math.min(rn, gn, bn)
    if hi > 0.05 and lo < 0.95 then sat[#sat + 1] = (hi - lo) / hi end
  end
  table.sort(light)
  table.sort(sat)
  local function pct(tbl, percent)
    if #tbl == 0 then return 0 end
    return tbl[clamp(math.ceil(#tbl * percent / 100), 1, #tbl)]
  end
  return setmetatable({ sat = function(percent) return pct(sat, percent) end },
                      { __call = function(_, percent) return pct(light, percent) end })
end

local function auto_steps(photo)
  -- darktable opens another photo with a delay: chosen() names it at once, and open()
  -- only when it's loaded. A change made in between lands on the new one
  local function still_here()
    local now = photos.open()
    local asked = now and photos.chosen()[1]
    if not now or now.id ~= photo.id or (asked and asked.id ~= photo.id) then error("stopped", 0) end
  end
  local value = {}
  local function set(label, lr)
    still_here()
    lr = label == "exposure" and math.floor(lr * 20 + 0.5) / 20 or math.floor(lr + 0.5)
    if value[label] ~= lr then
      value[label] = lr
      push(basic_by_label[label], lr)
    end
  end
  local function look()
    still_here()
    local m = measure()
    if not m then error("couldn't measure the photo", 0) end
    return m
  end

  -- start from 0, so Auto gives the same result however often it's pressed.
  -- contrast, whites and blacks belong to the tone mapper: a jpg has none
  local toned = module_on(TONE_MAPPERS[tm_index].module)
  forget_captured()
  for _, label in ipairs({ "exposure", "contrast", "whites", "blacks" }) do
    local c = basic_by_label[label]
    if (label == "exposure" or toned) and not at_default(c.paths[1]) then act(c.paths[1], "value", "reset", 1) end
    value[label] = 0
  end
  local detail_on = module_on("contrastntexture")
  for _, label in ipairs({ "highlights", "shadows" }) do
    if detail_on then set(label, 0) else value[label] = 0 end
  end
  local cb_on = module_on("colorbalancergb")
  for _, label in ipairs({ "vibrance", "saturation" }) do
    if cb_on then set(label, 0) else value[label] = 0 end
  end

  -- exposure: the middle of the photo towards AUTO_MIDDLE. +1 is worth about 17
  local m = look()
  local before = m(50)
  local want = before + (AUTO_MIDDLE - before) * AUTO_STRENGTH
  local ev = clamp((want - before) / 17, -1.5, 1.5)
  if math.abs(ev) >= 0.1 then
    set("exposure", ev)
    m = look()
    local moved = m(50) - before
    if moved * ev > 0 then set("exposure", clamp(ev * clamp((want - before) / moved, 0.5, 1.5), -2, 2)) m = look() end
  end

  -- highlights down where the bright parts are near white, shadows up where the dark
  -- parts are near black. Going all the way moves them by about 10 and 13
  set("highlights", -clamp((m(95) - 78) * 5, 0, 60))
  set("shadows", clamp((10 - m(5)) * 5, 0, 50))
  m = look()

  if toned then
    -- contrast: a flat photo gets more
    set("contrast", clamp((68 - (m(95) - m(5))) * 1.5, 0, 30))
    m = look()
    -- the ends: something close to white and something close to black
    set("whites", clamp((92 - m(99.5)) * 4, 0, 60))
    set("blacks", -clamp((m(0.5) - 2) * 8, 0, 60))
  end

  if not module_on("monochrome") then
    if toned then m = look() end
    local s50, s90 = m.sat(50), m.sat(90)
    local vib = clamp((0.32 - s50) * 80, 0, 25)
    if s90 > 0.72 then vib = math.min(vib, clamp((0.82 - s90) * 150, 0, 25)) end
    local sat_v = s90 > 0.85 and -clamp((s90 - 0.85) * 80, 0, 10) or clamp((0.26 - s50) * 45, 0, 10)
    if vib >= 2 then set("vibrance", vib) end
    if math.abs(sat_v) >= 2 then set("saturation", sat_v) end
  end
  return value, toned
end

local function auto()
  if not in_darkroom() or auto_running then return end
  local photo = photos.open()
  if not photo then return end
  auto_running = true
  eye.back()
  dt.print("Auto: measuring the photo...")
  local ok, value, toned = pcall(auto_steps, photo)
  auto_running = false
  forget_captured()
  request_sync()
  if ok then
    local text = string.format("Auto: Exposure %+.2f, Highlights %+d, Shadows %+d", value.exposure, value.highlights, value.shadows)
    if toned then text = text .. string.format(", Contrast %+d, Whites %+d, Blacks %+d", value.contrast, value.whites, value.blacks) end
    if (value.vibrance or 0) ~= 0 or (value.saturation or 0) ~= 0 then
      text = text .. string.format(", Vibrance %+d, Saturation %+d", value.vibrance or 0, value.saturation or 0)
    end
    dt.print(text)
  else
    dt.print("Auto: " .. tostring(value))
  end
  return ok and value or nil
end

local FIXED_TABLES = { BASIC, TONE, GRADE_FIXED, DETAIL, LENS, EFFECTS, CALIB }
-- darktable's neutral values are ours too, on every page and wheel
local SHARED = { mixer = {}, grading = {} }
for _, pg in ipairs(HSL_PAGES) do
  for _, col in ipairs(HSL_COLOURS) do table.insert(SHARED.mixer, { "iop/colorequal/" .. pg.page .. "/" .. col[2], "colorequal" }) end
end
for _, r in ipairs(GRADE_RANGES) do
  for _, w in ipairs({ "hue", "chroma", "luminance" }) do table.insert(SHARED.grading, { CB .. r.sect .. "/" .. w, "colorbalancergb" }) end
end

-- reset = Lightroom's neutral, not darktable's module default (vignette -50 %,
-- grain 25 %, dehaze 0.2 and sharpen 0.5 are darktable defaults with a visible effect)
local function reset_panel()
  if not in_darkroom() then return end
  eye.back()
  local on, n = {}, 0
  for _, tbl in ipairs(FIXED_TABLES) do n = n + reset.controls(tbl, on) end
  n = n + reset.shared(SHARED.mixer, on) + reset.shared(SHARED.grading, on)
  dt.print("reset " .. n .. " slider(s); ctrl+z undoes it")
  forget_captured()
  request_sync()
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- layout: foldable sections
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local solo = dt.new_widget("check_button"){
  label = cap("one section at a time"),
  value = not dt.preferences.read(MODULE, "solo_off", "bool"),
  tooltip = "opening a section folds the others, like Lightroom's solo mode",
  clicked_callback = turns.callback(function(self)
    dt.preferences.write(MODULE, "solo_off", "bool", not self.value)
  end),
}

local function left_label(button, text)     -- a changed label is a new one, centered again
  button.label = text
  button.halign = "start"
end

local function apply_fold(s)
  left_label(s.header, (s.parent and "    " or "") .. (s.open and "▾  " or "▸  ") .. cap(s.title))
  s.stack.active = s.open and 2 or 1
end

local function save_open()
  local names = {}
  for _, s in ipairs(sections) do if s.open then names[#names + 1] = s.name end end
  dt.preferences.write(MODULE, "open_sections", "string", table.concat(names, ","))
end

local ON_RIGHT = dt.preferences.read(MODULE, "placement", "enum") ~= "left"

local function rows_of(s)
  return #s.controls + (s.extra_top and 1 or 0) + 1   -- + 1 for the header
end

-- fold the sections opened longest ago until the open rows fit the cap; keep
-- `keep` open. returns the titles folded.
local function enforce_cap(keep)
  local cap = ON_RIGHT and dt.preferences.read(MODULE, "max_rows", "integer") or 0
  local folded = {}
  if cap <= 0 then return folded end
  while true do
    local rows, oldest = 0, nil
    for _, o in ipairs(sections) do
      if o.open and (not o.parent or o.parent.open) then
        rows = rows + rows_of(o)
        if o ~= keep and o ~= keep.parent and (oldest == nil or o.opened_at < oldest.opened_at) then oldest = o end
      end
    end
    if rows <= cap or oldest == nil then return folded end
    oldest.open = false
    apply_fold(oldest)
    folded[#folded + 1] = oldest.title
  end
end

local refold_later             -- defined with the panel below

local set_open
set_open = function(s, open)
  if open and s.parent and not s.parent.open then set_open(s.parent, true) end
  if open and solo.value then
    for _, o in ipairs(sections) do
      if o ~= s and o ~= s.parent and o.open then o.open = false; apply_fold(o) end
    end
  end
  s.open = open
  if open then
    open_counter = open_counter + 1
    s.opened_at = open_counter
    local folded = enforce_cap(s)
    if #folded > 0 then
      dt.print("lightroom basic+: folded " .. table.concat(folded, ", ") ..
               " so the panel fits on the screen (limit: preferences > lua options)")
    end
  end
  apply_fold(s)
  save_open()
  if open then
    refold_later(100)          -- curve, mixer and grading sit inside their parent
    request_sync()
  end
end

-- subs = sections shown inside this one, below its sliders; last = a widget at the end
local function add_section(name, title, controls, extra_top, subs)
  local s = { name = name, title = title, controls = controls, open = false,
              extra_top = extra_top, opened_at = 0, subs = subs or {}, shared = SHARED[name],
              modules = ({ curve = { "tonecurve" }, geometry = { "ashift" } })[name],
              eyeless = name == "curve" or name == "mixer" or name == "grading" }       -- it's in Light or Color
  local body = dt.new_widget("box"){ orientation = "vertical" }
  if extra_top then body[#body + 1] = extra_top end
  for _, c in ipairs(controls) do
    c.section = s
    body[#body + 1] = (c.kind == "toggle") and make_toggle(c) or make_slider(c)
  end
  for _, sub in ipairs(s.subs) do
    sub.parent = s
    body[#body + 1] = sub.row
    body[#body + 1] = sub.stack
  end
  s.stack = dt.new_widget("stack"){
    h_size_fixed = false,
    v_size_fixed = false,
    dt.new_widget("box"){ orientation = "vertical" },   -- page 1: folded (empty)
    body,                                               -- page 2: open
  }
  s.header = dt.new_widget("button"){
    label = "▸  " .. cap(title),
    halign = "start",
    tooltip = "click to fold / unfold",
    clicked_callback = turns.callback(function() set_open(s, not s.open) end),
  }
  s.row = reset.heading(s)
  return s
end

local tm_entries = {}
for _, tm in ipairs(TONE_MAPPERS) do tm_entries[#tm_entries + 1] = cap(tm.name) end
tm_entries[#tm_entries + 1] = "⚠ pick one (none or two on)"
tm_entries[#tm_entries + 1] = "Original"
tm_switch = dt.new_widget("combobox"){
  label = cap("profile"),
  tooltip = "darktable's counterpart to Lightroom's profile: the module that fits the\n" ..
            "scene into the screen's range. exactly one should be on; picking one\n" ..
            "switches the others (and sigmoid / base curve) off. contrast, whites,\n" ..
            "blacks and auto follow it. ctrl+z undoes a switch.",
  selected = 1,
  changed_callback = turns.callback(function(self)
    local i = self.selected
    if i == tm_shown then return end           -- our own update from sync
    if i > #TONE_MAPPERS then                  -- "pick one" and "Original" only report
      tm_shown = -1
      request_sync()
      return
    end
    tm_shown = i
    pick_tone_mapper(i)
  end),
  table.unpack(tm_entries),
}

local hsl_combo = dt.new_widget("combobox"){
  label = cap("adjust"),
  tooltip = "which HSL page the 8 colour sliders change",
  selected = 1,
  changed_callback = turns.callback(function(self)
    hsl_page = self.selected
    point_hsl()
    mark_stale(hsl_controls)
    request_sync()
  end),
  cap("hue"), cap("saturation"), cap("luminance"),
}

local grade_combo = dt.new_widget("combobox"){
  label = cap("range"),
  tooltip = "which colour wheel the hue / saturation / luminance sliders change",
  selected = 1,
  changed_callback = turns.callback(function(self)
    grade_range = self.selected
    point_grade()
    mark_stale(grade_controls)
    request_sync()
  end),
  cap("shadows"), cap("midtones"), cap("highlights"), cap("global"),
}

-- the grading section shows range + 3 shared sliders + blending / balance
local grade_all = {}
for _, c in ipairs(grade_controls) do grade_all[#grade_all + 1] = c end
for _, c in ipairs(GRADE_FIXED) do grade_all[#grade_all + 1] = c end

-- pick controls by label out of the tables above
local function pick(tbl, labels)
  local out = {}
  for _, l in ipairs(labels) do
    for _, c in ipairs(tbl) do if c.label == l then out[#out + 1] = c end end
  end
  assert(#out == #labels, "lightroom panel: unknown control label")
  return out
end

local press_tool               -- defined with the tools below
local function toggle_wb_picker()
  if not in_darkroom() then return end
  act("iop/temperature/settings/from image area", "", wb_picker_on() and "off" or "on", 1)
  request_sync()
end

-- small buttons above a section's sliders, which open one of the tools below
local function tool_buttons(list)
  local box = dt.new_widget("box"){ orientation = "horizontal" }
  for _, b in ipairs(list) do
    box[#box + 1] = dt.new_widget("button"){ label = b[1], tooltip = b[2],
      clicked_callback = turns.callback(b.run or function() press_tool(b.open) end) }
  end
  return box
end

local wb_row do
  local wb_entries = {}
  for _, p in ipairs(WB_PRESETS) do wb_entries[#wb_entries + 1] = p.name end
  wb.combo = dt.new_widget("combobox"){
    label = cap("white balance"),
    tooltip = "white balance preset for raw photos",
    selected = 1,
    changed_callback = turns.callback(function(self)
      local i = self.selected
      if i == wb.shown then return end
      local p = WB_PRESETS[i]
      if not p or p.custom then wb.shown = -1; request_sync(); return end
      wb.shown = i
      if p.as_shot then
        act("iop/temperature/settings/as shot", "", "on", 1)
      else
        push(basic_by_label["temp (K)"], p.temp)
        push(basic_by_label["tint"], p.tint)
      end
      request_sync()
    end),
    table.unpack(wb_entries),
  }
  wb.pick_icon = icon("eyedropper", "Pick", "White balance eyedropper  (W)", turns.callback(toggle_wb_picker))
  local wb_pick_box = dt.new_widget("box"){ orientation = "horizontal", wb.pick_icon.widget }
  wb_pick_box.name = "lr_icons"
  wb_row = dt.new_widget("box"){ orientation = "horizontal", wb.combo, wb_pick_box }
end

-- Upright: darktable finds lines in the photo, or you draw them (Guided), and it straightens them
local pipe_runs = 0            -- how often darktable has drawn the open photo
local run_upright, toggle_guided do
  local VALUES = { "rotation", "lens shift (vertical)", "lens shift (horizontal)", "shear" }
  for i, name in ipairs(VALUES) do VALUES[i] = "iop/ashift/" .. name end
  local function values()
    local t = {}
    for i, path in ipairs(VALUES) do t[i] = read_value(path) end
    return t, table.concat(t, " ")
  end

  -- starts from a photo that isn't straightened yet. darktable needs two lines for each direction:
  -- if there aren't, it does only the direction that has them. Nothing found: as it was
  local function fit(effect, ...)
    local old = values()
    for _, path in ipairs(VALUES) do act(path, "value", "reset", 1) end
    local _, before = values()
    for _, direction in ipairs({ ... }) do
      act("iop/ashift/fit/" .. direction, "", effect, 1)
      local _, after = values()
      if after ~= before then return true end
    end
    for i, path in ipairs(VALUES) do act(path, "value", "set", old[i]) end
    return false
  end

  local function finish()
    act("iop/ashift", "focus", "off", 1)       -- shows the result, without the lines
    request_sync()
  end

  local busy = false
  run_upright = function(mode)
    local photo = not busy and in_darkroom() and photos.open()
    if not photo then return end
    busy = true
    dt.print("Upright: finding lines...")
    local was_on, runs = module_on("ashift"), pipe_runs
    act("iop/ashift/structure/auto", "", "on", 1)    -- the fit buttons only work while this is on
    local done
    for try = 1, 2 do
      for _ = 1, 100 do                        -- it needs the photo drawn with the tool on
        if was_on or try > 1 or pipe_runs > runs then break end
        turns.nap(100)
      end
      turns.nap(try == 1 and 300 or 1500)
      local open = photos.open()
      if not open or open.id ~= photo.id then busy = false return end      -- you went on to another one
      if mode == "vertical" then done = fit("activate", "vertical")
      elseif mode == "level" then done = fit("ctrl-activate", "both", "vertical", "horizontal")   -- only turns it
      else done = fit("activate", "both", "vertical", "horizontal") end
      if done then break end
    end
    if done and mode == "auto" then
      for _, c in ipairs(LENS) do if c.label == "constrain crop" and not c.get() then c.set(true) end end
    end
    busy = false
    dt.print("Upright: " .. (done and cap(mode) or "not enough straight lines in this photo"))
    finish()
  end

  -- the first press lets you draw the lines, the second one straightens them
  toggle_guided = function()
    if not in_darkroom() then return end
    if act("iop/ashift/structure/lines", "", "", "") ~= 1 then
      act("iop/ashift/structure/lines", "", "on", 1)
      act("iop/ashift", "focus", "on", 1)
      dt.print("Guided: drag along two or more edges that should be straight,\nthen press Guided again")
      return
    end
    if fit("activate", "both", "vertical", "horizontal") then dt.print("Upright: Guided") end
    finish()
  end
end

local upright_row do
  local function upright_btn(label, tip, fn)
    return dt.new_widget("button"){ label = label, tooltip = tip, clicked_callback = turns.callback(fn) }
  end
  upright_row = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("label"){ label = "Upright", halign = "start" },
    dt.new_widget("box"){ orientation = "horizontal",
      upright_btn("Auto", "straighten lines and crop black edges", function() run_upright("auto") end),
      upright_btn("Level", "level horizontal lines", function() run_upright("level") end),
      upright_btn("Vertical", "fix vertical perspective", function() run_upright("vertical") end),
      upright_btn("Full", "fix vertical and horizontal perspective", function() run_upright("full") end),
      upright_btn("Guided", "drag along edges that should be straight, then press this again  (Shift+G)", toggle_guided),
    }
  }
end

local curve = add_section("curve", "curve", TONE, tool_buttons({
  { "Graph", "a curve you draw yourself: darktable's tone curve", open = "curve" },
  { "On the photo", "point at the photo and turn the mouse wheel to make that tone lighter or darker", open = "tones" } }))
local mixer = add_section("mixer", "color mixer", hsl_controls, dt.new_widget("box"){ orientation = "vertical",
  tool_buttons({
    { "On the photo", "point at the photo and turn the mouse wheel to change that color", open = "colors" },
    { "Point Color", "pick one color on the photo and change only that: a mask with a color range  (Shift+C)",
      run = function() mask.point_color() end } }),
  hsl_combo })
local grading = add_section("grading", "color grading", grade_all, grade_combo)
local effects = pick(BASIC, { "texture", "clarity", "dehaze" })
for _, c in ipairs(EFFECTS) do effects[#effects + 1] = c end

sections = {
  add_section("light", "light", pick(BASIC, { "exposure", "contrast", "highlights", "shadows",
                                              "whites", "blacks" }), nil, { curve }),
  curve,
  add_section("color", "color", pick(BASIC, { "temp (K)", "tint", "vibrance", "saturation" }), wb_row,
              { mixer, grading }),
  mixer, grading,
  add_section("effects", "effects", effects),
  add_section("detail", "detail", DETAIL),
  add_section("optics", "optics", pick(LENS, { "remove chromatic aberration", "defringe", "enable profile corrections" })),
  add_section("geometry", "geometry", pick(LENS, { "rotate", "vertical", "horizontal", "aspect", "constrain crop" }),
              upright_row),
  add_section("calibration", "calibration", CALIB),
}

-- always visible, above the sections
top_controls = pick(BASIC, { "black & white" })

-- section names before the 2026-12-31 layout
local OLD_NAMES = { basic = "light", tone = "curve", hsl = "mixer", grade = "grading", lens = "optics" }

local function restore_open()
  local saved = dt.preferences.read(MODULE, "open_sections", "string")
  if saved == nil or saved == "" then saved = "light" end
  saved = saved:gsub("%a+", OLD_NAMES)
  for _, s in ipairs(sections) do
    s.open = string.find("," .. saved .. ",", "," .. s.name .. ",", 1, true) ~= nil
    if s.open then open_counter = open_counter + 1; s.opened_at = open_counter end
  end
  -- a saved set can be over the cap (limit lowered, or saved on the left side):
  -- keep the top sections, fold from the bottom
  local cap = ON_RIGHT and dt.preferences.read(MODULE, "max_rows", "integer") or 0
  if cap > 0 then
    local rows = 0
    for _, s in ipairs(sections) do
      if s.open and (not s.parent or s.parent.open) then
        if rows > 0 and rows + rows_of(s) > cap then s.open = false else rows = rows + rows_of(s) end
      end
    end
  end
end
restore_open()

local auto_button = dt.new_widget("button"){
  label = cap("auto"),
  tooltip = "sets the Light and Color sliders from the photo: exposure, contrast,\nhighlights, shadows, whites, blacks, vibrance and saturation. takes about 3 seconds",
  clicked_callback = turns.callback(auto),
}

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- tools: a page in place of the sliders. All but masking are darktable's own modules,
-- opened below the page
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local TOOLS = {
  { name = "crop", module = "crop", custom_page = 5 },
  { name = "remove", module = "retouch", custom_page = 11 },
  { name = "masking", module = "colorbalancergb", mask = true },
  { name = "perspective", module = "ashift", hint = "Press one of the buttons\nnext to “fit” below.", slider = true },
  { name = "curve", module = "tonecurve", hint = "Click on the line and drag it.\nRight-click takes a point away.", slider = true },
  { name = "tones", title = "Light on the photo", module = "toneequal", slider = true,
    hint = "Point at the photo and turn the\nmouse wheel: that tone gets\nlighter or darker." },
  { name = "colors", title = "Color on the photo", module = "colorequal", slider = true,
    hint = "Choose hue, saturation or brightness\nbelow. Then point at the photo\nand turn the mouse wheel." },
  { name = "presets", custom_page = 6 },
  { name = "versions", custom_page = 7 },
  { name = "favorites", custom_page = 8 },
  { name = "info", custom_page = 9 },
  { name = "keywords", custom_page = 10 },
}
-- - - masking: Lightroom's Masks panel. Each mask is a copy of color balance rgb
-- that stays folded; darktable's mask tools work on the copy that has the focus.
local MCB = "iop/colorbalancergb"
local LAST = -1
local MASK_MARK = 10           -- white fulcrum of our copies (EV), to tell them from the
                               -- user's own; it changes nothing by itself
local GAIN_EV = MASK_MARK - math.log(0.1845, 2)
local MAX_MASKS = 8
local DISPLAY = "iop/blend/tools/display mask"
local EDIT = "iop/blend/tools/edit on canvas"
local PICK = "iop/blend/pickers/set range"     -- only answers while a color or luminance range is there
local RANGES = { color = "hz", luminance = "Jz" }   -- darktable's hue and luminance channels

-- darktable turns to the page of a module that is shown or folded. The first page holds one
-- module nobody needs here, made invisible by config/hide-darktable.css, so it is empty
-- (page order: TOOLS in scripts/apply.py). Takes the focus away
local EMPTY_PAGE = "iop/rasterfile"
local function empty_list()
  dt.gui.action(EMPTY_PAGE, FIRST, "show", "on", 1)
  dt.gui.action(EMPTY_PAGE, FIRST, "show", "off", 1)
  dt.gui.action(EMPTY_PAGE, FIRST, "focus", "off", 1)
end

mask.list = {}                 -- which copy each mask is
mask.sel = 0                   -- the selected one, 0 = none
mask.placed = false            -- it has a shape; without one a slider would change the whole photo

local function shape_act(path, effect) return dt.gui.action(path, 0, "", effect or "", effect and 1 or "") end
local function copy_focus(i, effect) return dt.gui.action(MCB, i, "focus", effect or "", effect and 1 or "") end
local function copy_get(i, name) return dt.gui.action(MCB .. "/" .. name, i, "value", "set", "") end
local function copy_set(i, name, v) dt.gui.action(MCB .. "/" .. name, i, "value", "set", v) end
local function is_mask(i) return math.abs(copy_get(i, "white fulcrum") - MASK_MARK) < 1e-3 end
local function ctl_get(name) return dt.gui.action("iop/blend/controls/" .. name, 0, "value", "set", "") end
local function ctl_set(name, v) dt.gui.action("iop/blend/controls/" .. name, 0, "value", "set", v) end

-- power p and contrast p together are a pure gain of p * GAIN_EV; real contrast k
-- comes on top as (1 + p) * (1 + k) - 1 (process() in darktable's colorbalancergb.c)
local function set_tone(i, p, k)
  copy_set(i, "power/luminance", p)
  copy_set(i, "contrast", clamp((1 + p) * (1 + k) - 1, -1, 1))
end
local function get_tone(i)
  local p = copy_get(i, "power/luminance")
  return p, (1 + copy_get(i, "contrast")) / (1 + p) - 1
end
local function plain(label, name, k)
  return { label = label, get = function(i) return copy_get(i, name) / k end,
           set = function(i, v) copy_set(i, name, v * k) end }
end
-- white balance of a mask: a gain per color channel, from the hue and chroma of the power
-- stage. The steps come from daylight colors (specs/001-lightroom-layout/research.md, R14):
-- Temp 100 = 80 mired (balanced for 9800 K instead of 5500 K), Tint 100 = 0.02 Duv
local TEMP_STEP, TINT_STEP = 0.85e-4, 0.8e-4
local wb_set = {}              -- what was asked for: darktable rounds what it stores, by up to 1 step
local function get_wb(i)
  local c, deg = copy_get(i, "power/chroma"), copy_get(i, "power/hue")
  if wb_set.i == i and wb_set.c == c and wb_set.deg == deg then return wb_set.temp, wb_set.tint end
  local h = math.rad(deg - 30)
  local r, g = c * math.cos(h), c * math.sin(h)
  return r / TEMP_STEP, (r - g) / TINT_STEP
end
local function set_wb(i, temp, tint)
  local r = temp * TEMP_STEP
  local g = r - tint * TINT_STEP
  copy_set(i, "power/hue", (math.deg(math.atan(g, r)) + 30) % 360)
  copy_set(i, "power/chroma", math.sqrt(r * r + g * g))
  wb_set = { i = i, temp = temp, tint = tint, c = copy_get(i, "power/chroma"), deg = copy_get(i, "power/hue") }
end
-- each kind of shape has its own name for the soft edge
local FEATHER = {
  { "hardness", function(v) return 100 * (1 - v) end, function(lr) return 1 - lr / 100 end },
  { "fade-out border", function(v) return 100 * math.sqrt(v) end, function(lr) return (lr / 100) ^ 2 end },
  { "compression", function(v) return 100 * v end, function(lr) return lr / 100 end } }

local function has_range() return not is_nan(shape_act(PICK)) end
local function stop_picking() if has_range() and shape_act(PICK) == 1 then shape_act(PICK, "off") end end

-- a range alone is grainy; darktable's smoothing along the edges in the photo fixes that
local RANGE_FEATHER = 50
local function range_feather(v)
  if not v then return dt.gui.action("iop/blend/feathering radius", 0, "value", "set", "") end
  dt.gui.action("iop/blend/feathering radius", 0, "value", "set", v)
  dt.gui.action("iop/blend/blurring radius", 0, "value", "set", v / 10)
end

-- while a shape is being drawn, darktable's slider only knows whole percents: a step must be
-- big enough to reach the next one, and the exact size (keys [ and ]) is in its settings
local SIZE = { brush = "brush/border", ellipse = "ellipse/radius_a" }

mask.shape_controls = {        -- the shape being drawn, or the one picked on the photo
  { label = "size", soft = { 1, 100 }, step = 3,
    get = function()
      local key = SIZE[mask.drawing]
      return 100 * math.sqrt(key and dt.preferences.read("darktable", "plugins/darkroom/masks/" .. key, "float")
                             or ctl_get("size"))
    end,
    set = function(_, v) ctl_set("size", (v / 100) ^ 2) end },
  { label = "feather", soft = { 0, 100 },
    get = function()
      for _, f in ipairs(FEATHER) do
        local v = ctl_get(f[1])
        if not is_nan(v) then return f[2](v) end
      end
      if has_range() then return range_feather() end
    end,
    set = function(_, v)
      for _, f in ipairs(FEATHER) do
        if not is_nan(ctl_get(f[1])) then ctl_set(f[1], clamp(f[3](v), 0.0001, 1)) return end
      end
      if has_range() then range_feather(v) end
    end } }
mask.controls = {
  { label = "exposure", soft = { -4, 4 }, digits = 2, step = 0.05,
    get = function(i) return (get_tone(i)) * GAIN_EV end,
    set = function(i, v) local _, k = get_tone(i) set_tone(i, v / GAIN_EV, k) end },
  { label = "contrast",
    get = function(i) local _, k = get_tone(i) return k * 200 end,
    set = function(i, v) set_tone(i, (get_tone(i)), v / 200) end },
  plain("highlights", "gain/luminance", 0.5 / 100),
  plain("shadows", "lift/luminance", 0.5 / 100),
  { label = "temp", get = function(i) return (get_wb(i)) end,
    set = function(i, v) local _, tint = get_wb(i) set_wb(i, v, tint) end },
  { label = "tint", get = function(i) local _, tint = get_wb(i) return tint end,
    set = function(i, v) set_wb(i, (get_wb(i)), v) end },
  { label = "hue", soft = { -180, 180 },
    get = function(i) return copy_get(i, "hue shift") end,
    set = function(i, v) copy_set(i, "hue shift", v) end },
  plain("saturation", "global saturation", 0.5 / 100),
  plain("vibrance", "global vibrance", 0.5 / 100) }

-- all of the mask's changes together. darktable's opacity ends at 100, Lightroom's Amount at 200
mask.amount = { label = "amount", soft = { 0, 100 }, off_value = 100,
  get = function() return dt.gui.action("iop/blend/opacity", 0, "value", "set", "") end,
  set = function(_, v) dt.gui.action("iop/blend/opacity", 0, "value", "set", v) end }
mask.controls[#mask.controls + 1] = mask.amount

local function armed()
  for _, n in ipairs({ "brush", "gradient", "ellipse" }) do
    if shape_act("iop/blend/shapes/add " .. n) == 1 then return n end
  end
end

-- finds the masks again and gives the selected one the focus. Copies can only be
-- counted by the focus: darktable answers for the wrong one past the last
function mask.scan(want)
  copy_focus(LAST, "on")
  local n
  for i = 1, 20 do if copy_focus(i) == 1 then n = i break end end
  mask.list = {}
  for i = FIRST + 1, n or 0 do if is_mask(i) then mask.list[#mask.list + 1] = i end end
  mask.sel = clamp(want or mask.sel, math.min(1, #mask.list), #mask.list)
  local i = mask.list[mask.sel]
  if i then copy_focus(i, "on") elseif n then copy_focus(n, "off") end
  for _, c in ipairs(mask.controls) do c.stale = true end
  for _, c in ipairs(mask.shape_controls) do c.stale = true end
  return n or 0
end

local function valid()
  local i = mask.list[mask.sel]
  return i ~= nil and copy_focus(i) == 1 and is_mask(i)
end

-- every change asks first: after ctrl+z the copy can be gone. If the masks aren't
-- the ones on screen any more, the change is dropped and the panel read again
function mask.ready()
  if valid() then return true end
  local count, sel = #mask.list, mask.sel
  mask.scan()
  local same = #mask.list == count and mask.sel == sel and valid()
  if not same then mask.refresh() request_sync() end
  return same
end

function mask.refresh()
  local n, m = #mask.list, mask
  for i, b in ipairs(m.rows) do
    b.visible = i <= n
    left_label(b, (i == m.sel and "●  " or "     ") .. "Mask " .. i)
  end
  m.chooser.active = m.adding and 2 or 1
  m.details.active = n > 0 and 2 or 1
  m.create_button.sensitive = n < MAX_MASKS
  m.add_button.sensitive = n > 0
  m.add_button.label = n > 0 and "Add to mask " .. m.sel or "Add"
  for _, w in ipairs(m.needs) do w.sensitive = n > 0 and m.placed end
  m.pick_stack.active = n > 0 and m.ranged and 2 or 1
  for _, c in ipairs(m.controls) do
    c.widget.sensitive = n > 0 and m.placed
    if n == 0 or not m.placed then set_widget(c, c.off_value or 0) c.stale = true end
  end
end

local function read_controls(list, i)
  for _, c in ipairs(list) do
    if c.stale or math.abs(c.widget.value - c.last) <= 1e-4 then
      local v = c.get(i)
      if not is_nan(v) and (c.stale or math.abs(v - c.last) > tol_of(c)) then set_widget(c, v) end
      if c.shape then c.widget.sensitive = not is_nan(v) end
    end
  end
end

function mask.check_placed()
  local now, drawing = false, nil
  if valid() then
    drawing = armed()
    if shape_act(EDIT) == 1 or has_range() then now = true     -- turning EDIT on stops the eyedropper
    elseif not drawing then now = shape_act(EDIT, "on") == 1
    else now = mask.placed end
    if mask.first_stroke and not drawing then                  -- done, or stopped with a right-click
      mask.first_stroke = false
      if now then shape_act("iop/blend/shapes/add brush", "ctrl-on") end
    end
  end
  mask.drawing = drawing
  local ranged = now and has_range()
  if now ~= mask.placed or ranged ~= mask.ranged then
    mask.placed, mask.ranged = now, ranged
    mask.refresh()
    request_sync()
  end
end

function mask.sync()
  if not valid() then
    if #mask.list == 0 then return end
    for _, m in ipairs({ "crop", "retouch", "ashift" }) do     -- the user went to another tool
      if dt.gui.action("iop/" .. m, FIRST, "focus", "", "") == 1 then return end
    end
    mask.scan()
    mask.check_placed()
    mask.refresh()
    if not valid() then return end
  end
  if mask.placed then read_controls(mask.controls, mask.list[mask.sel]) end
  local shown = shape_act(DISPLAY) == 1
  if mask.overlay.value ~= shown then mask.overlay.value = shown end
end

function mask.poll()
  if not valid() then
    for _, c in ipairs(mask.shape_controls) do c.widget.sensitive = false end
  else
    mask.check_placed()
    for _, c in ipairs(mask.shape_controls) do
      if not c.stale and math.abs(c.widget.value - c.last) > 1e-4 then
        c.last = c.widget.value
        c.set(0, c.last)
      end
    end
    read_controls(mask.shape_controls, 0)
  end
  for _, c in ipairs(mask.controls) do
    if syncing then return end
    local v = c.widget.value
    if not c.stale and mask.placed and math.abs(v - c.last) > 1e-4 then
      c.last = v
      if mask.ready() then c.set(mask.list[mask.sel], v) end
    end
  end
end

function mask.select(n)
  if not mask.on then return end
  local overlay = shape_act(DISPLAY) == 1
  if overlay then shape_act(DISPLAY, "off") end
  if valid() then stop_picking() end
  mask.adding = nil
  mask.placed = false
  mask.first_stroke = false
  mask.scan(n)
  if mask.sel == 0 then mask.adding = "new" end                -- nothing yet: offer the shapes
  if valid() and has_range() then shape_act(EDIT, "on") end    -- shapes in the same mask
  mask.check_placed()
  if overlay and mask.placed then shape_act(DISPLAY, "on") end
  mask.refresh()
  request_sync()
end

function mask.open()
  empty_list()
  mask.select(mask.sel)
end

function mask.close()
  if valid() then
    stop_picking()
    shape_act(DISPLAY, "off")
    copy_focus(mask.list[mask.sel], "off")
  end
  mask.adding = nil
end

-- "Create new mask" and "Add" open the same list of shapes
function mask.choose(what)
  if not mask.on then return end
  mask.adding = mask.adding ~= what and what or nil
  mask.refresh()
end

-- a shape was picked: make a mask for it, or use the selected one
function mask.prepare()
  if not in_darkroom() or not mask.on then return end
  local fresh = mask.adding ~= "add"
  if fresh and #mask.list > 0 and mask.ready() and not mask.placed then fresh = false end  -- still empty: use it
  if fresh then
    local before = mask.scan()
    if #mask.list >= MAX_MASKS then return end
    dt.gui.action(MCB, LAST, "instance", "new", 1)
    turns.nap(400)
    dt.gui.action(MCB, LAST, "show", "off", 1)                 -- darktable unfolds a new copy
    local n = mask.scan()
    if n ~= before + 1 then dt.print("masking: couldn't make a mask on this photo") return end
    copy_set(n, "white fulcrum", MASK_MARK)
    mask.placed = false
    empty_list()                                               -- hides darktable's rows; scan() brings the focus back
    mask.scan(MAX_MASKS)
  end
  if not mask.ready() then return end
  mask.adding = nil
  mask.refresh()
  local on = armed()
  if on then shape_act("iop/blend/shapes/add " .. on, "off") end
  stop_picking()
  return true
end

function mask.draw(shape)
  if not mask.prepare() then return end
  -- darktable doesn't tell when a brush that keeps painting has made its first
  -- stroke, so the first one is painted alone and check_placed() goes on from there
  mask.first_stroke = shape == "brush" and not mask.placed
  shape_act("iop/blend/shapes/add " .. shape, shape == "brush" and mask.placed and "ctrl-on" or "on")
  request_sync()
end

-- a range covers the whole photo until a color is picked from it
function mask.range(kind)
  if not mask.prepare() then return end
  mask.first_stroke = false
  shape_act("iop/blend/shapes/" .. RANGES[kind], "activate")
  for _ = 1, 50 do                                             -- takes longer while the photo is being drawn
    turns.nap(100)
    if has_range() then break end
  end
  if not has_range() then dt.print("masking: couldn't add a range on this photo") return end
  range_feather(RANGE_FEATHER)
  mask.check_placed()
  mask.pick()
end

function mask.pick()
  if not mask.ready() or not has_range() then return end
  if shape_act(PICK) == 1 then shape_act(PICK, "off") return end
  shape_act(PICK, "on")
  dt.print("drag a box over the color or brightness to select")
end

function mask.invert()
  if mask.placed and mask.ready() then shape_act("iop/blend/masks/invert output of selected group", "activate") end
end

function mask.delete()
  if #mask.list == 0 or not mask.ready() then return end       -- never the photo's own copy
  dt.gui.action(MCB, mask.list[mask.sel], "instance", "delete", 1)
  turns.nap(400)
  empty_list()
  mask.select(mask.sel)
end

-- Masks are found by giving one copy after the other the focus. So only one job may work on them
-- at a time: a refresh in the middle of "make a new mask" put the focus back on the first mask, and
-- the new shape went there. What the user asked for waits for its turn; a refresh is done afterwards
do
  local holder, missed
  local function one_at_a_time(name, can_wait)
    local f = mask[name]
    mask[name] = function(...)
      local me = coroutine.running()
      if holder == me then return f(...) end
      if holder and can_wait then missed = true return end
      while holder do turns.nap(20) end
      holder = me
      local result = table.pack(pcall(f, ...))
      holder = nil
      if missed and not can_wait then missed = false request_sync() end
      if not result[1] then error(result[2], 0) end
      return table.unpack(result, 2, result.n)
    end
  end
  for _, name in ipairs({ "sync", "poll" }) do one_at_a_time(name, true) end
  for _, name in ipairs({ "select", "open", "close", "choose", "draw", "range", "pick", "invert", "delete" }) do one_at_a_time(name) end
end

local function mask_button(label, tooltip, f, ...)
  local args = { ... }
  local b = dt.new_widget("button"){ label = label, tooltip = tooltip,
    clicked_callback = turns.callback(function() f(table.unpack(args)) end) }
  if label:sub(1, 1) == " " then b.halign = "start" end        -- indented: a list entry
  return b
end
local function empty_box() return dt.new_widget("box"){ orientation = "vertical" } end
mask.create_button = mask_button("+  Create new mask", "pick a shape for a new mask", mask.choose, "new")
mask.chooser = dt.new_widget("stack"){ h_size_fixed = false, v_size_fixed = false, empty_box(),
  dt.new_widget("box"){ orientation = "vertical",
    mask_button("     Brush", "paint the area to change; right-click stops", mask.draw, "brush"),
    mask_button("     Linear gradient", "for a sky or foreground: click or drag on the photo", mask.draw, "gradient"),
    mask_button("     Radial gradient", "an oval area: click on the photo", mask.draw, "ellipse"),
    mask_button("     Color range", "everything of one color: drag a small box over it on the photo", mask.range, "color"),
    mask_button("     Luminance range", "everything as bright as this: drag a small box over it on the photo", mask.range, "luminance") } }
mask.create_button.halign = "start"
mask.rows = {}
for i = 1, MAX_MASKS do mask.rows[i] = mask_button("Mask " .. i, "work on this mask", mask.select, i) end
mask.add_button = mask_button("Add", "add another shape to the selected mask", mask.choose, "add")
mask.overlay = dt.new_widget("check_button"){ label = "Show overlay", value = false,
  tooltip = "show the masked area in yellow, on a gray photo",
  clicked_callback = turns.callback(function(self)
    local want = self.value
    if mask.on and mask.placed and valid() and (shape_act(DISPLAY) == 1) ~= want then
      shape_act(DISPLAY, want and "on" or "off")
    end
  end) }
mask.pick_stack = dt.new_widget("stack"){ h_size_fixed = false, v_size_fixed = false, empty_box(),
  mask_button("Pick from photo", "drag a box over the color or brightness to select; a bigger box selects more.\npress again to stop", mask.pick) }
mask.needs = { mask.overlay,
  mask_button("Invert", "change everything outside the shapes instead", mask.invert) }
mask.delete_button = mask_button("Delete", "remove this mask and its changes", mask.delete)

do
  local mask_page = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("section_label"){ label = "Masking" }, mask.create_button, mask.chooser }
  for _, b in ipairs(mask.rows) do mask_page[#mask_page + 1] = b end
  local page = mask_page
  mask_page = dt.new_widget("box"){ orientation = "vertical" }   -- only when there is a mask
  mask.details = dt.new_widget("stack"){ h_size_fixed = false, v_size_fixed = false, empty_box(), mask_page }
  page[#page + 1] = mask.details
  mask_page[#mask_page + 1] = mask.add_button
  mask_page[#mask_page + 1] = mask.pick_stack
  mask_page[#mask_page + 1] = mask.overlay
  for _, c in ipairs(mask.shape_controls) do c.shape = true mask_page[#mask_page + 1] = make_slider(c) end
  mask_page[#mask_page + 1] = make_slider(mask.amount)
  for i, c in ipairs(mask.controls) do
    if c == mask.amount then break end
    if i == 1 or i == 5 then mask_page[#mask_page + 1] = dt.new_widget("section_label"){ label = i == 1 and "Light" or "Color" } end
    mask_page[#mask_page + 1] = make_slider(c)
  end
  mask_page[#mask_page + 1] = dt.new_widget("box"){ orientation = "horizontal", mask.needs[2], mask.delete_button,
    mask_button("Done", "back to the whole photo", function() if mask.on then mask.done() end end) }
  mask.stack = dt.new_widget("stack"){ h_size_fixed = false, v_size_fixed = false, empty_box(), page }
  mask.refresh()
end

local more_open = false        -- the "..." page
local show_page                -- shows the page that fits tool_open and more_open

-- opens or closes darktable's module for the tool; masking and custom pages have their own controls
local function show_tool(t, on)
  if t.mask then
    mask.on = on
    show_page()
    if on then mask.open() else mask.close() end
    return
  end
  if not t.module then
    if on then
      if t.name == "presets" then p3.refresh_presets()
      elseif t.name == "versions" then p3.refresh_versions()
      elseif t.name == "favorites" then request_sync() end
    end
    return
  end
  local inst = FIRST
  if t.custom_page then
    if on and t.name == "crop" then crop_ui.opened() end
    if not on and t.name == "remove" then remove_ui.closed() end
    dt.gui.action("iop/" .. t.module, inst, "show", "off", 1)
    dt.gui.action("iop/" .. t.module, inst, "focus", on and "on" or "off", 1)
    if on and t.name == "remove" then remove_ui.opened() end
    if on then request_sync() end
    return
  end
  dt.gui.action("iop/" .. t.module, inst, "show", on and "on" or "off", 1)
  dt.gui.action("iop/" .. t.module, inst, "focus", on and "on" or "off", 1)
  if t.name ~= "colors" then return end
  if on then                                   -- it only sees the photo while it's on
    t.was_off = not module_on(t.module)
    if t.was_off then set_module(t.module, true) end
  elseif t.was_off then
    for _, page in ipairs(HSL_PAGES) do
      for _, colour in ipairs(HSL_COLOURS) do
        if not at_default("iop/colorequal/" .. page.page .. "/" .. colour[2]) then return end
      end
    end
    set_module(t.module, false)
  end
end

local function close_tool(done)
  if not tool_open then return end
  local t = tool_open
  tool_open = nil
  if in_darkroom() then
    show_tool(t, false)
    if done then empty_list() end
  end
  if done then refold_later(100) request_sync() end
end

local function open_tool(t)
  more_open = false
  if tool_open == t then return end
  close_tool(false)
  tool_open = t
  if not t.mask then show_page() end
  t.opening = true             -- it hasn't got the focus yet
  show_tool(t, true)
  t.opening = false
end

local function show_sliders()
  more_open = false
  close_tool(true)
  show_page()
end

photos.leaving = function()    -- while the photo can still be changed
  if tool_open and tool_open.name == "remove" then show_sliders() end
end

local function tool(name)
  for _, t in ipairs(TOOLS) do if t.name == name then return t end end
end

-- an icon: opens its page, or goes back to the sliders
press_tool = function(name)
  if not in_darkroom() then return end
  if tool_open and tool_open.name == name then show_sliders() else open_tool(tool(name)) end
end

local function press_more()
  if not in_darkroom() then return end
  local open = not more_open
  show_sliders()
  more_open = open
  show_page()
end

-- Enter applies the crop by taking the focus from it: then the tool is done
check_applied = function()
  local t = tool_open
  if t and t.module == "crop" and not t.opening
     and dt.gui.action("iop/crop", FIRST, "focus", "", "") == 0 then close_tool(true) end
end

function mask.done() show_sliders() end

-- a key for a new mask, from anywhere in Edit
local function new_mask(f, kind)
  if not in_darkroom() then return end
  if not mask.on then open_tool(tool("masking")) end
  mask.adding = "new"
  f(kind)
end

mask.point_color = function() new_mask(mask.range, "color") end

-- the mask in yellow while Masking is open, otherwise darktable's guide lines
local function toggle_overlay()
  if not in_darkroom() then return end
  local path = "views/darkroom/guide lines/toggle"
  if mask.on then
    if not mask.placed or not valid() then return end
    path = DISPLAY
  end
  shape_act(path, shape_act(path) == 1 and "off" or "on")
  if mask.on then mask.sync() end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- History, and in the Library Info and Keywords: darktable's panels. They are folded, and the style
-- file makes them invisible while they are. In Edit darktable only has room for them in the
-- left column. Showing them with .visible instead would empty the undo list
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local panel_open, toggle_panel do
  local PANELS = { versions = "duplicate", keywords = "tagging", info = "metadata_view", history = "history" }
  local column_was_closed = false

  local function column(view) return view == "darkroom" and window.LEFT or window.RIGHT end

  panel_open = function(view, name)
    return window.setting("plugins/" .. view .. "/" .. PANELS[name] .. "/expanded")
           and window.visible(column(view))
  end

  toggle_panel = function(name)
    local view = window.view()
    if not view or window.put_away() then return end
    local open = not panel_open(view, name)
    if view == "darkroom" then                         -- one at a time, like Lightroom
      for other, id in pairs(PANELS) do
        if other ~= name and window.setting("plugins/darkroom/" .. id .. "/expanded") then dt.gui.libs[id].expanded = false end
      end
    end
    dt.gui.libs[PANELS[name]].expanded = open
    if open and not window.visible(column(view)) then
      window.show(column(view), true)
      column_was_closed = true
    elseif not open and column_was_closed then
      window.show(column(view), false)
      column_was_closed = false
    end
    show_strip()
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- the pages, and the strip of icons
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

-- everything for the whole photo: out of the way while a tool is open, like Lightroom
local ui = {}
ui.whole = dt.new_widget("box"){ orientation = "vertical",  auto_button, make_toggle(top_controls[1]), tm_switch }
for _, s in ipairs(sections) do
  if not s.parent then
    ui.whole[#ui.whole + 1] = s.row
    ui.whole[#ui.whole + 1] = s.stack
  end
end

ui.tool_title = dt.new_widget("section_label"){ label = "Crop" }
ui.tool_hint = dt.new_widget("label"){ label = TOOLS[1].hint, halign = "start" }
ui.tool_page = dt.new_widget("box"){ orientation = "vertical", ui.tool_title, ui.tool_hint,
  mask_button("Done", "back to the sliders", show_sliders) }

do
  local SCOPE = "views/darkroom/histogram/modes/"
  local function switch(path)
    return function() turns.alone(shape_act, path, shape_act(path) == 1 and "off" or "on") end
  end
  local function vectorscope()
    shape_act(SCOPE .. (shape_act(SCOPE .. "vectorscope") == 1 and "histogram" or "vectorscope"), "on")
  end
  ui.all_button = mask_button("Show all darktable panels", "darktable's bars, panels and modules, as they are without this plugin",
    function()
      local layout = window.plugin("layout")
      if layout then layout.toggle() end
    end)
  ui.more_page = dt.new_widget("box"){ orientation = "vertical", dt.new_widget("section_label"){ label = "More" },
    ui.all_button,
    mask_button("Darktable's preferences", "language, colors, storage and everything else", shape_act, "global/preferences", "activate"),
    mask_button("Reset all sliders", "set every slider to Lightroom's neutral value\n(module switches and crop are left alone). ctrl+z undoes it", reset_panel),
    mask_button("Vectorscope or histogram", "what the graph above shows", vectorscope),
    mask_button("Second window", "the photo in a window of its own, for a second screen", switch("views/darkroom/second window")),
    solo }
end

crop_ui = require("lightroom/lib/crop")({
  act = act, read_value = read_value, module_on = module_on, in_darkroom = in_darkroom,
  sync_control = sync_control, poll_control = poll_control, request_sync = request_sync,
  make_slider = make_slider, button = mask_button, show_sliders = show_sliders,
  pictures = function() return pipe_runs end,
})

remove_ui = require("lightroom/lib/remove")({
  in_darkroom = in_darkroom, make_slider = make_slider, button = mask_button, show_sliders = show_sliders,
  open = function() return tool_open ~= nil and tool_open.name == "remove" end,
})

do
  local all_controls = {}
  for _, tbl in ipairs(FIXED_TABLES) do
    for _, c in ipairs(tbl) do all_controls[#all_controls + 1] = c end
  end
  p3 = presets_mod.init({
    dt = dt, turns = turns, photos = photos, act = act, push = push,
    sync_control = sync_control, poll_control = poll_control,
    request_sync = request_sync, in_darkroom = in_darkroom,
    all_controls = all_controls, show_sliders = show_sliders,
    cap = cap, make_slider = make_slider, mask_button = mask_button,
  })
end

ui.info = require("lightroom/lib/info")({ button = mask_button, all_keywords = function() toggle_panel("keywords") end })

ui.whole_stack = dt.new_widget("stack"){
  h_size_fixed = false, v_size_fixed = false,
  empty_box(), ui.whole, ui.tool_page, ui.more_page, crop_ui.page,
  p3.presets_page, p3.versions_page, p3.favorites_page, ui.info.info_page, ui.info.keywords_page,
  remove_ui.page,
}

local strip = {
  favorites = icon("favorites", "Favorites", "Favorites", turns.callback(function() press_tool("favorites") end)),
  edit = icon("edit", "Edit", "Edit  (E)", turns.callback(show_sliders)),
  presets = icon("presets", "Presets", "Presets  (Shift+P)", turns.callback(function() press_tool("presets") end)),
  versions = icon("versions", "Versions", "Versions  (Shift+V)", turns.callback(function() press_tool("versions") end)),
  crop = icon("crop", "Crop", "Crop  (C)", turns.callback(function() press_tool("crop") end)),
  remove = icon("remove", "Remove", "Remove  (H)", turns.callback(function() press_tool("remove") end)),
  masking = icon("masking", "Masking", "Masking  (M)", turns.callback(function() press_tool("masking") end)),
  more = icon("more", "…", "More", turns.callback(press_more)),
  keywords = icon("keywords", "Keywords", "Keywords  (K)", turns.callback(function() press_tool("keywords") end)),
  info = icon("info", "Info", "Info  (I)", turns.callback(function() press_tool("info") end)),
  history = icon("history", "History", "History", turns.callback(function() toggle_panel("history") end)),
}
local main do
  local strip_box = dt.new_widget("box"){ orientation = "vertical" }
  strip_box.name = "lr_strip"
  for _, group in ipairs({ { "favorites", "edit", "presets", "versions" }, { "crop", "remove", "masking" }, { "more" }, { "keywords", "info", "history" } }) do
    local box = dt.new_widget("box"){ orientation = "vertical" }
    box.name = "lr_icons"
    for _, name in ipairs(group) do box[#box + 1] = strip[name].widget end
    strip_box[#strip_box + 1] = box
  end
  local pages = dt.new_widget("box"){ orientation = "vertical", mask.stack, ui.whole_stack }
  main = dt.new_widget("box"){ orientation = "horizontal", pages }
  main[#main + 1] = strip_box    -- appended, so it only gets the width it needs
end

local all_shown                -- what the button on the "..." page says
show_strip = function()
  local layout = window.plugin("layout")
  local all = layout ~= nil and layout.showing_all()
  if all_shown ~= all then
    all_shown = all
    ui.all_button.label = all and "Hide darktable's panels" or "Show all darktable panels"
  end
  local open = tool_open and tool_open.name
  strip.edit:show("edit", not more_open and (not open or tool_open.slider == true))
  strip.more:show("more", more_open)
  for _, name in ipairs({ "favorites", "presets", "versions", "crop", "remove", "masking", "keywords", "info" }) do strip[name]:show(name, open == name) end
  strip.history:show("history", in_darkroom() and panel_open("darkroom", "history"))
end

show_page = function()
  mask.stack.active = mask.on and 2 or 1
  mask.page = mask.on and 1 or (tool_open and (tool_open.custom_page or 3)) or more_open and 4 or 2
  if mask.page == 3 then
    ui.tool_title.label = tool_open.title or cap(tool_open.name)
    ui.tool_hint.label = tool_open.hint
  end
  ui.whole_stack.active = mask.page
  ui.info.show(tool_open and tool_open.name)
  if mask.on then mask.refresh() end
  show_strip()
end

-- GtkStack only switches to a page that is already shown, so the fold state is
-- applied again shortly after darktable has shown the panel
refold_later = function(ms)
  turns.dispatch(function()
    turns.nap(ms)
    for _, s in ipairs(sections) do apply_fold(s) end
    show_page()
  end)
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- register
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local placement = dt.preferences.read(MODULE, "placement", "enum")
local container = placement == "left"
  -- under Export (1200), above darktable's mask panel (1101 in config/layout.conf): that one
  -- can't be seen, but it takes room while you work on a mask
  and { "DT_UI_CONTAINER_PANEL_LEFT_CENTER", 1150 }
  -- right top holds the histogram (1000) and the module tabs (999); with 1000
  -- the panel lands under the tabs and search box, above the module list
  -- (checked with tests/run-probe.sh). darktable moves right-center libs to
  -- the left in darkroom (dt_lib_get_container), so right top is the only way.
  or { "DT_UI_CONTAINER_PANEL_RIGHT_TOP", 1000 }

dt.register_lib(
  MODULE, "Edit", true, true,
  { [dt.gui.views.darkroom] = container },
  main,
  function(self, old_view, new_view)   -- view_enter
    refold_later(300)
    request_sync()
  end,
  nil
)

main.reset_callback = turns.callback(reset_panel)
refold_later(300)

local function on_image_loaded(event, clean, image)
  turns.dispatch(function()    -- a tool closes, but the other pages stay, like in Lightroom
    ui.info.photo_changed()
    if not tool_open or tool_open.module then show_sliders()
    elseif tool_open.name == "versions" then p3.refresh_versions() end
  end)
  tm_warn_pending = true
  forget_captured()
  mark_stale(top_controls)
  for _, sec in ipairs(sections) do mark_stale(sec.controls) end
  turns.dispatch(eye.opened)
  request_sync()
end

local function on_history_changed(event, image)
  request_sync()
end

local function on_photo_drawn()
  pipe_runs = pipe_runs + 1
  request_sync()
end

local function toggle_bw()
  if not in_darkroom() then return end
  set_module("monochrome", not module_on("monochrome"))
  request_sync()
end

-- E: back to the sliders, and in the Library the photo opens in Edit
local function edit()
  if in_darkroom() then show_sliders() else window.edit() end
end

local function fold_key(name)
  return function()
    if not in_darkroom() then return end
    show_sliders()
    for _, s in ipairs(sections) do if s.name == name then set_open(s, not s.open) end end
  end
end

-- Actions that can have a key: lua/<name>, bound in config/shortcuts-lightroom.txt.
-- Registered a few seconds after start: darktable adds actions from the Lua
-- thread without a lock, which can crash it while the GUI is still loading.
local ACTIONS = {
  [AUTO_SHORTCUT] = auto,
  ["lightroom basic+ black and white"] = toggle_bw,
  ["lightroom edit"] = edit,
  ["lightroom overlay"] = toggle_overlay,
  ["lightroom info"] = function() if in_darkroom() then press_tool("info") else toggle_panel("info") end end,
  ["lightroom keywords"] = function() if in_darkroom() then press_tool("keywords") else toggle_panel("keywords") end end,
  ["lightroom wb picker"] = toggle_wb_picker,
  ["lightroom upright guided"] = toggle_guided,
  ["lightroom new version"] = function() p3.new_version() end,
}
for i, name in pairs({ "light", "color", "effects", "detail", "optics", [7] = "geometry" }) do
  ACTIONS["lightroom section " .. i] = fold_key(name)
end
for _, t in ipairs(TOOLS) do ACTIONS["lightroom tool " .. t.name] = function() press_tool(t.name) end end
for name, shape in pairs({ brush = "brush", linear = "gradient", radial = "ellipse" }) do
  ACTIONS["lightroom mask " .. name] = function() new_mask(mask.draw, shape) end
end
for name in pairs(RANGES) do ACTIONS["lightroom mask " .. name] = function() new_mask(mask.range, name) end end

local shortcuts_on = false
local function register_shortcuts()
  turns.nap(5000)
  if shortcuts_on or not running then return end
  shortcuts_on = true
  for name, f in pairs(ACTIONS) do dt.register_event(name, "shortcut", turns.callback(f), name) end
end

local function start()
  running = true
  script_data.alive = true
  dt.register_event(MODULE, "darkroom-image-loaded", on_image_loaded)
  dt.register_event(MODULE, "darkroom-image-history-changed", on_history_changed)
  -- "history-changed" only fires when leaving an image; the preview pipe finishes
  -- after every edit (darktable sliders, ctrl+z, styles), so follow that too
  dt.register_event(MODULE, "pixelpipe-processing-complete", on_photo_drawn)
  p3.start()
  turns.dispatch(register_shortcuts)
  turns.dispatch(poll_loop)
end
start()

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- script manager: hide / show
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function destroy()
  running = false
  script_data.alive = false
  main.visible = false         -- in both views; the panel's own .visible only counts for the open one
  dt.destroy_event(MODULE, "darkroom-image-loaded")
  dt.destroy_event(MODULE, "darkroom-image-history-changed")
  dt.destroy_event(MODULE, "pixelpipe-processing-complete")
  p3.destroy()
  if shortcuts_on then
    for name in pairs(ACTIONS) do dt.destroy_event(name, "shortcut") end
    shortcuts_on = false
  end
end

local function restart()
  if running then return end
  main.visible = true
  start()
  refold_later(300)
end

-- used by the tests
script_data.panel = { sections = sections, set_open = set_open, auto = auto, measure = measure, reset = reset_panel, resets = reset, eye = eye,
                      tm_switch = tm_switch, toggle_bw = toggle_bw,
                      wb_combo = wb.combo, toggle_wb_picker = toggle_wb_picker,
                      crop = crop_ui, remove = remove_ui, info = ui.info,
                      upright = run_upright, guided = toggle_guided,
                      p3 = p3.api,
                      mask = mask, view = function() return mask.page end, top_controls = top_controls, tools = TOOLS,
                      press_tool = press_tool, press_more = press_more, show_sliders = show_sliders, toggle_panel = toggle_panel,
                      overlay = toggle_overlay, new_mask = new_mask, edit = edit, strip = strip, actions = ACTIONS }

script_data.destroy = destroy
script_data.destroy_method = "hide"
script_data.restart = restart
script_data.show = restart

return script_data
