--[[
  lightroom basic+ : a Lightroom-style develop panel for darktable 5.8

  Part of darktable-light (https://github.com/seeliang/darktable-light).
  See docs/basic-plus.md for what each slider drives and how to tune it.

  Sections (they fold; "one section at a time" keeps only one open):
    basic          temp, tint, exposure, contrast, highlights, shadows, whites,
                   blacks, texture, clarity, dehaze, vibrance, saturation
    tone curve     highlights, lights, darks, shadows   (tone equalizer zones)
    hsl / color    hue / saturation / luminance x 8 colours (color equalizer)
    tone mapper    AgX or filmic, exactly one on (at the top of basic)
    color grading  shadows / midtones / highlights / global, blending, balance
                   (color balance rgb)
    detail         sharpening, radius, masking, noise reduction
    lens corr.     enable profile corrections, remove chromatic aberration,
                   rotate, vertical, horizontal (lens correction, chromatic
                   aberrations, rotate and perspective)
    effects        vignette amount / midpoint / roundness / feather, grain
    calibration    red / green / blue primary hue and saturation (rgb primaries)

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

local MODULE = "lightroom_basic_plus"
local LABEL = "lightroom basic+"
local POLL_MS = 150          -- how often the open section is checked in darkroom
local IDLE_MS = 1000         -- how often the job wakes up outside darkroom
local SYNC_DELAY_MS = 250    -- debounce for darktable -> panel sync
local AUTO_SHORTCUT = "lightroom basic+ auto"   -- action path lua/<this>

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

dt.preferences.register(MODULE, "max_rows", "integer",
  "lightroom basic+: most slider rows open at once (right side)",
  "the right column's top part doesn't scroll, so too many open sections push the\n" ..
  "module list off screen. opening a section past this folds the one opened longest ago.\n" ..
  "a section counts its rows + 1 for the header (basic = 15). 15 leaves room for about\n" ..
  "five module rows on a 2160 px screen. 0 = no limit. not used on the left side.",
  15, 0, 200)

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
local SHOWN = { ["hsl / color"] = "HSL / color", ["temp (K)"] = "Temp (K)" }
local function cap(s)
  return SHOWN[s] or (s:gsub("^%l", string.upper))
end

-- tone mappers the "tone mapper" switch offers (Lightroom's Profile spot). Exactly
-- one should be on: picking one switches it on and every other tone mapper off.
-- contrast / whites / blacks / auto drive whichever is active.
local TONE_MAPPERS = {
  { name = "AgX", module = "agx",
    contrast = "iop/agx/curve/contrast", contrast_base = 3.0,
    whites = "iop/agx/white relative exposure", whites_base = 6.5,
    blacks = "iop/agx/black relative exposure", blacks_base = -10,
    auto = "iop/agx/exposure range/auto tune levels" },
  { name = "filmic", module = "filmicrgb",
    contrast = "iop/filmicrgb/contrast", contrast_base = 1.0,
    whites = "iop/filmicrgb/white relative exposure", whites_base = 4.0,
    blacks = "iop/filmicrgb/black relative exposure", blacks_base = -8.0,
    auto = "iop/filmicrgb/auto tune levels" },
}
-- also tone curves over the whole image: switched off when a tone mapper is picked
local OTHER_TONE_MODULES = { "sigmoid", "basecurve" }

local BASIC = {
  -- darktable's monochrome module; it runs after HSL, so the HSL luminance
  -- sliders act as Lightroom's B&W mix
  { label = "black & white", kind = "toggle", module = "monochrome" },
  { label = "temp (K)", paths = { "iop/temperature/temperature" }, kind = "native",
    soft = { 2000, 12000 }, hard = { 1901, 25000 }, digits = 0, step = 50 },
  { label = "tint", paths = { "iop/temperature/tint" }, kind = "log2", base = 1.0, k = -1 / 150,
    soft = { -150, 150 } },
  -- 0 = darktable's starting exposure (+0.7 EV for raws), like Lightroom's 0
  { label = "exposure", paths = { "iop/exposure/exposure" }, kind = "linear",
    base = "capture", fallback = 0.7, k = 1, soft = { -5, 5 }, hard = { -18, 18 },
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
  { label = "rotate", paths = { "iop/ashift/rotation" }, kind = "linear",
    base = 0, k = -1, soft = { -10, 10 }, hard = { -45, 45 }, digits = 1, step = 0.1,
    module = "ashift" },  -- k = -1: darktable shows rotation with factor -1
  { label = "vertical", paths = { "iop/ashift/lens shift (vertical)" }, kind = "linear",
    base = 0, k = 1 / 100, module = "ashift" },
  { label = "horizontal", paths = { "iop/ashift/lens shift (horizontal)" }, kind = "linear",
    base = 0, k = 1 / 100, module = "ashift" },
}

-- effects: post-crop vignette (vignetting) and grain
local GRAIN_SCALE_FACTOR = 213.2   -- src/iop/grain.c: coarseness is stored as ISO / 213.2
local EFFECTS = {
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
local DEG20 = 20 * math.pi / 180
local CALIB = {}
for _, col in ipairs({ "red", "green", "blue" }) do
  CALIB[#CALIB + 1] = { label = col .. " hue", paths = { "iop/primaries/" .. col .. " hue" },
    kind = "linear", base = 0, k = DEG20 / 100, module = "primaries" }
  CALIB[#CALIB + 1] = { label = col .. " saturation", paths = { "iop/primaries/" .. col .. " purity" },
    kind = "linear", base = 1, k = 0.5 / 100, module = "primaries" }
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
local tm_shown = 1           -- entry the switch shows; #TONE_MAPPERS + 1 = "pick one"
local tm_warn_pending = false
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
  for path, fixed in pairs(c.also or {}) do
    local cur = read_value(path)
    if not is_nan(cur) and math.abs(cur - fixed) > 1e-6 then
      dt.gui.action(path, "value", "set", fixed)
    end
  end
end

local function set_module(module, on)
  if module_on(module) ~= on then
    dt.gui.action("iop/" .. module, "enable", on and "on" or "off", 1)
  end
end

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
-- controls
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

local function make_slider(c)
  local soft = c.soft or LR
  local hard = c.hard or soft
  c.widget = dt.new_widget("slider"){
    label = cap(c.label),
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

-- module switch: a check button has a click callback, so no polling needed.
-- Setting .value from sync also "clicks" it; set_module then finds nothing to do.
local function make_toggle(c)
  c.widget = dt.new_widget("check_button"){
    label = cap(c.label),
    value = false,
    clicked_callback = function(self)
      if in_darkroom() then set_module(c.module, self.value) end
    end,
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
    if c.widget.value ~= on[c.module] then c.widget.value = on[c.module] end
    return
  end
  -- a panel change the poller hasn't pushed yet (slider being dragged): leave it
  if not c.stale and math.abs(c.widget.value - c.last) > 1e-4 then return end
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

-- which tone mappers are on; points the panel at the active one and shows it
-- in the switch ("pick one" when none or several are on). on = module cache.
local function sync_tone_mapper(on)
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
  if #active >= 1 and active[1] ~= tm_index then
    -- several on: drive the first (AgX), so sliders keep working
    local keep = false
    for _, i in ipairs(active) do if i == tm_index then keep = true end end
    if not keep then point_tone_mapper(active[1]) end
  end
  local show = ok and active[1] or (#TONE_MAPPERS + 1)
  if tm_switch and tm_shown ~= show then
    tm_shown = show                -- set first: the callback compares against it
    tm_switch.selected = show
  end
  if tm_warn_pending then
    tm_warn_pending = false
    if not ok then
      local names = {}
      for _, i in ipairs(active) do names[#names + 1] = TONE_MAPPERS[i].module end
      for _, m in ipairs(others) do names[#names + 1] = m end
      dt.print("lightroom basic+: " .. (#names == 0 and "no tone mapper is on" or
        (table.concat(names, " + ") .. (#names == 1 and " is on" or #names == 2 and " are both on (tone-mapped twice)"
          or (" are all on (tone-mapped " .. #names .. " times)")))) ..
        ". pick one in basic > tone mapper")
    end
  end
end

local function sync_open()
  if not in_darkroom() then return end
  syncing = true
  sync_gen = sync_gen + 1
  local on = {}
  sync_tone_mapper(on)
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
        if c.stale or c.kind == "toggle" then goto next_control end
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

local function auto()
  if not in_darkroom() then return end
  local tm = TONE_MAPPERS[tm_index]
  dt.print("lightroom basic+: auto tune levels (" .. tm.name .. " whites / blacks)...")
  dt.gui.action(tm.auto, "", "on", 1)
  dt.control.sleep(2500)    -- give the pipeline time to deliver the picker data
  dt.gui.action(tm.auto, "", "off", 1)
  forget_captured()
  request_sync()
end

local FIXED_TABLES = { BASIC, TONE, GRADE_FIXED, DETAIL, LENS, EFFECTS, CALIB }

-- reset = Lightroom's neutral, not darktable's module default (vignette -50 %,
-- grain 25 %, dehaze 0.2 and sharpen 0.5 are darktable defaults with a visible effect)
local function reset_panel()
  if not in_darkroom() then return end
  local on, n = {}, 0
  local function is_on(module)
    if not module then return true end
    if on[module] == nil then on[module] = module_on(module) end
    return on[module]
  end
  for _, tbl in ipairs(FIXED_TABLES) do
    for _, c in ipairs(tbl) do
      if c.kind ~= "toggle" and not c.no_reset and is_on(c.module) then
        if c.kind == "native" then
          for _, path in ipairs(c.paths) do
            if not at_default(path) then dt.gui.action(path, "value", "reset", 1); n = n + 1 end
          end
        else
          local neutral = c.off_value or 0
          local v = read_value(c.paths[1])
          if not is_nan(v) and math.abs(to_lr(c, v) - neutral) > tol_of(c) then push(c, neutral); n = n + 1 end
        end
      end
    end
  end
  -- HSL and colour grading: darktable's defaults are neutral, reset every page / wheel
  local shared = {}
  for _, pg in ipairs(HSL_PAGES) do
    for _, col in ipairs(HSL_COLOURS) do shared[#shared + 1] = { "iop/colorequal/" .. pg.page .. "/" .. col[2], "colorequal" } end
  end
  for _, r in ipairs(GRADE_RANGES) do
    for _, w in ipairs({ "hue", "chroma", "luminance" }) do shared[#shared + 1] = { CB .. r.sect .. "/" .. w, "colorbalancergb" } end
  end
  for _, item in ipairs(shared) do
    if is_on(item[2]) and not at_default(item[1]) then
      dt.gui.action(item[1], "value", "reset", 1); n = n + 1
    end
  end
  dt.print("lightroom basic+: reset " .. n .. " control(s); ctrl+z undoes it")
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
  clicked_callback = function(self)
    dt.preferences.write(MODULE, "solo_off", "bool", not self.value)
  end,
}

local function apply_fold(s)
  s.header.label = (s.open and "▾  " or "▸  ") .. cap(s.title)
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
      if o.open then
        rows = rows + rows_of(o)
        if o ~= keep and (oldest == nil or o.opened_at < oldest.opened_at) then oldest = o end
      end
    end
    if rows <= cap or oldest == nil then return folded end
    oldest.open = false
    apply_fold(oldest)
    folded[#folded + 1] = oldest.title
  end
end

local function set_open(s, open)
  if open and solo.value then
    for _, o in ipairs(sections) do
      if o ~= s and o.open then o.open = false; apply_fold(o) end
    end
  end
  s.open = open
  if open then
    open_counter = open_counter + 1
    s.opened_at = open_counter
    local folded = enforce_cap(s)
    if #folded > 0 then
      dt.print("lightroom basic+: folded " .. table.concat(folded, ", ") ..
               " so the module list stays on screen (limit: preferences > lua options)")
    end
  end
  apply_fold(s)
  save_open()
  if open then request_sync() end
end

local function add_section(name, title, controls, extra_top)
  local s = { name = name, title = title, controls = controls, open = false,
              extra_top = extra_top, opened_at = 0 }
  local body = dt.new_widget("box"){ orientation = "vertical" }
  if extra_top then body[#body + 1] = extra_top end
  for _, c in ipairs(controls) do
    body[#body + 1] = (c.kind == "toggle") and make_toggle(c) or make_slider(c)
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
    clicked_callback = function() set_open(s, not s.open) end,
  }
  sections[#sections + 1] = s
  return s
end

local tm_entries = {}
for _, tm in ipairs(TONE_MAPPERS) do tm_entries[#tm_entries + 1] = cap(tm.name) end
tm_entries[#tm_entries + 1] = "⚠ pick one (none or two on)"
tm_switch = dt.new_widget("combobox"){
  label = cap("tone mapper"),
  tooltip = "darktable's counterpart to Lightroom's profile: the module that fits the\n" ..
            "scene into the screen's range. exactly one should be on; picking one\n" ..
            "switches the others (and sigmoid / base curve) off. contrast, whites,\n" ..
            "blacks and auto follow it. ctrl+z undoes a switch.",
  selected = 1,
  changed_callback = function(self)
    local i = self.selected
    if i == tm_shown then return end           -- our own update from sync
    if i > #TONE_MAPPERS then                  -- "pick one" isn't a choice
      dt.control.dispatch(function() tm_shown = -1; request_sync() end)
      return
    end
    tm_shown = i
    dt.control.dispatch(pick_tone_mapper, i)
  end,
  table.unpack(tm_entries),
}

local hsl_combo = dt.new_widget("combobox"){
  label = cap("adjust"),
  tooltip = "which HSL page the 8 colour sliders change",
  selected = 1,
  changed_callback = function(self)
    hsl_page = self.selected
    point_hsl()
    mark_stale(hsl_controls)
    request_sync()
  end,
  cap("hue"), cap("saturation"), cap("luminance"),
}

local grade_combo = dt.new_widget("combobox"){
  label = cap("range"),
  tooltip = "which colour wheel the hue / saturation / luminance sliders change",
  selected = 1,
  changed_callback = function(self)
    grade_range = self.selected
    point_grade()
    mark_stale(grade_controls)
    request_sync()
  end,
  cap("shadows"), cap("midtones"), cap("highlights"), cap("global"),
}

-- the grading section shows range + 3 shared sliders + blending / balance
local grade_all = {}
for _, c in ipairs(grade_controls) do grade_all[#grade_all + 1] = c end
for _, c in ipairs(GRADE_FIXED) do grade_all[#grade_all + 1] = c end

add_section("basic", "basic", BASIC, tm_switch)
add_section("tone", "tone curve", TONE)
add_section("hsl", "hsl / color", hsl_controls, hsl_combo)
add_section("grade", "color grading", grade_all, grade_combo)
add_section("detail", "detail", DETAIL)
add_section("lens", "lens corrections", LENS)
add_section("effects", "effects", EFFECTS)
add_section("calib", "calibration", CALIB)

local function restore_open()
  local saved = dt.preferences.read(MODULE, "open_sections", "string")
  if saved == nil or saved == "" then saved = "basic" end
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
      if s.open then
        if rows > 0 and rows + rows_of(s) > cap then s.open = false else rows = rows + rows_of(s) end
      end
    end
  end
end
restore_open()

local buttons = dt.new_widget("box"){
  orientation = "horizontal",
  dt.new_widget("button"){
    label = cap("auto"),
    tooltip = "auto tune levels of the active tone mapper (AgX or filmic):\nsets whites and blacks from the image",
    clicked_callback = function() auto() end,
  },
  dt.new_widget("button"){
    label = cap("reset panel"),
    tooltip = "set every slider in this panel to Lightroom's neutral value\n(module switches and crop are left alone). ctrl+z undoes it",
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
  tm_warn_pending = true
  forget_captured()
  for _, sec in ipairs(sections) do mark_stale(sec.controls) end
  request_sync()
end

local function on_history_changed(event, image)
  request_sync()
end

local function toggle_bw()
  if not in_darkroom() then return end
  set_module("monochrome", not module_on("monochrome"))
  request_sync()
end

-- Shortcut actions, bound in config/shortcuts-lightroom.txt:
--   lua/lightroom basic+ auto              Ctrl+U, Lightroom's Auto Tone
--   lua/lightroom basic+ black and white   V
-- Registered a few seconds after start: darktable adds actions from the Lua
-- thread without a lock, which can crash it while the GUI is still loading.
local shortcuts_on = false
local function register_shortcuts()
  dt.control.sleep(5000)
  if shortcuts_on or not running then return end
  shortcuts_on = true
  dt.register_event(MODULE .. "_auto", "shortcut",
    function() if in_darkroom() then dt.control.dispatch(auto) end end, AUTO_SHORTCUT)
  dt.register_event(MODULE .. "_bw", "shortcut", function() toggle_bw() end, "lightroom basic+ black and white")
end

local function start()
  running = true
  dt.register_event(MODULE, "darkroom-image-loaded", on_image_loaded)
  dt.register_event(MODULE, "darkroom-image-history-changed", on_history_changed)
  -- "history-changed" only fires when leaving an image; the preview pipe finishes
  -- after every edit (darktable sliders, ctrl+z, styles), so follow that too
  dt.register_event(MODULE, "pixelpipe-processing-complete", on_history_changed)
  dt.control.dispatch(register_shortcuts)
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
  dt.destroy_event(MODULE, "pixelpipe-processing-complete")
  if shortcuts_on then
    dt.destroy_event(MODULE .. "_auto", "shortcut")
    dt.destroy_event(MODULE .. "_bw", "shortcut")
    shortcuts_on = false
  end
end

local function restart()
  if not running then start() end
  -- "visible" is remembered for the view that is open now. Only darkroom: turned
  -- on in lighttable, the panel would show there (left, all sliders at 0)
  if in_darkroom() then dt.gui.libs[MODULE].visible = true end
end

-- used by tests/probe.lua; harmless otherwise
script_data.panel = { sections = sections, set_open = set_open, auto = auto, reset = reset_panel,
                      tm_switch = tm_switch, toggle_bw = toggle_bw }

script_data.destroy = destroy
script_data.destroy_method = "hide"
script_data.restart = restart
script_data.show = restart

return script_data
