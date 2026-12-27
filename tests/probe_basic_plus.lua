--[[
  Probe for lua/lightroom/basic_plus.lua, run by tests/run-probe.sh inside a
  throw-away darktable instance (own config dir, in-memory library).

  Writes <configdir>/probe.txt:
    lib      the panel registered, where, expanded
    path     every darktable action path the panel uses: value + "differs from default"
    enabled  module on/off state
    push     panel slider moved -> darktable value afterwards
    DONE     last line; the window then stays open for a screenshot
]]

local dt = require "darktable"
local sd = require "lightroom/basic_plus"

local out = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
local function log(...)
  local t = {}
  for _, v in ipairs({ ... }) do t[#t + 1] = tostring(v) end
  out:write(table.concat(t, "\t"), "\n")
  out:flush()
end

local function read(p) return dt.gui.action(p, "value", "set", "") end

local function find(section_name, label)
  for _, s in ipairs(sd.panel.sections) do
    if s.name == section_name then
      for _, c in ipairs(s.controls) do
        if c.label == label then return c, s end
      end
    end
  end
end

local function push_test(section_name, label, lr, path)
  local c, s = find(section_name, label)
  if not c then log("push", section_name, label, "NOT FOUND") return end
  if not s.open then sd.panel.set_open(s, true) end
  dt.control.sleep(1200)                -- let the panel sync this section
  local before = read(path)
  c.widget.value = lr
  dt.control.sleep(1500)                -- poller pushes within ~150 ms
  log("push", section_name, label, "lr=" .. lr, path, "before=" .. tostring(before), "after=" .. tostring(read(path)))
end

local function probe()
  for _ = 1, 240 do
    local v = dt.gui.current_view()
    if v and v.id == "darkroom" then break end
    dt.control.sleep(500)
  end
  dt.control.sleep(8000)
  local lib = dt.gui.libs["lightroom_basic_plus"]
  if lib then lib.expanded = true end
  dt.control.sleep(1000)
  log("view", dt.gui.current_view().id)
  log("lib", lib ~= nil, lib and tostring(lib.container), lib and lib.position, lib and lib.visible, lib and lib.expanded)

  local paths = {
    "iop/temperature/temperature", "iop/temperature/tint", "iop/exposure/exposure",
    "iop/agx/curve/contrast", "iop/agx/white relative exposure", "iop/agx/black relative exposure",
    "iop/contrastntexture/highlights", "iop/contrastntexture/shadows",
    "iop/contrastntexture/fine details", "iop/contrastntexture/medium details",
    "iop/hazeremoval/strength", "iop/colorbalancergb/global vibrance", "iop/colorbalancergb/global saturation",
    "iop/toneequal/simple/+0 EV", "iop/toneequal/simple/-1 EV", "iop/toneequal/simple/-2 EV",
    "iop/toneequal/simple/-3 EV", "iop/toneequal/simple/-4 EV", "iop/toneequal/simple/-5 EV",
    "iop/toneequal/simple/-6 EV",
    "iop/colorbalancergb/lift/hue", "iop/colorbalancergb/lift/chroma", "iop/colorbalancergb/lift/luminance",
    "iop/colorbalancergb/power/hue", "iop/colorbalancergb/power/chroma", "iop/colorbalancergb/power/luminance",
    "iop/colorbalancergb/gain/hue", "iop/colorbalancergb/gain/chroma", "iop/colorbalancergb/gain/luminance",
    "iop/colorbalancergb/offset/hue", "iop/colorbalancergb/offset/chroma", "iop/colorbalancergb/offset/luminance",
    "iop/colorbalancergb/shadows fall-off", "iop/colorbalancergb/highlights fall-off",
    "iop/colorbalancergb/mask middle-gray fulcrum",
    "iop/sharpen/amount", "iop/sharpen/radius", "iop/sharpen/threshold", "iop/denoiseprofile/strength",
    "iop/ashift/rotation", "iop/ashift/lens shift (vertical)", "iop/ashift/lens shift (horizontal)",
    "iop/vignette/brightness", "iop/vignette/saturation", "iop/vignette/fall-off start",
    "iop/vignette/fall-off radius", "iop/vignette/shape", "iop/grain/strength", "iop/grain/coarseness",
    "iop/primaries/red hue", "iop/primaries/red purity", "iop/primaries/green hue",
    "iop/primaries/green purity", "iop/primaries/blue hue", "iop/primaries/blue purity",
    "iop/filmicrgb/contrast", "iop/filmicrgb/white relative exposure",
    "iop/filmicrgb/black relative exposure",
  }
  for _, page in ipairs({ "hue", "saturation", "brightness" }) do
    for _, col in ipairs({ "red", "orange", "yellow", "green", "cyan", "blue", "lavender", "magenta" }) do
      paths[#paths + 1] = "iop/colorequal/" .. page .. "/" .. col
    end
  end
  local bad = 0
  for _, p in ipairs(paths) do
    local v = read(p)
    if v ~= v then bad = bad + 1 end
    log("path", p, v, dt.gui.action(p, "value", "reset", ""))
  end
  log("paths", #paths, "invalid", bad)
  log("path", "iop/agx/exposure range/auto tune levels", dt.gui.action("iop/agx/exposure range/auto tune levels", "", "", ""))

  for _, m in ipairs({ "temperature", "exposure", "agx", "contrastntexture", "hazeremoval",
                       "colorbalancergb", "toneequal", "colorequal", "sharpen", "denoiseprofile",
                       "lens", "cacorrectrgb", "ashift", "vignette", "grain", "primaries" }) do
    log("enabled", m, dt.gui.action("iop/" .. m, "enable", "", ""))
  end

  push_test("basic", "exposure", 0.5, "iop/exposure/exposure")
  push_test("basic", "contrast", 50, "iop/agx/curve/contrast")
  push_test("basic", "whites", 40, "iop/agx/white relative exposure")
  push_test("basic", "dehaze", 30, "iop/hazeremoval/strength")
  push_test("basic", "vibrance", 40, "iop/colorbalancergb/global vibrance")
  push_test("tone", "shadows", 50, "iop/toneequal/simple/-5 EV")
  push_test("hsl", "blue", 40, "iop/colorequal/hue/blue")
  push_test("grade", "saturation", 30, "iop/colorbalancergb/lift/chroma")
  push_test("detail", "sharpening", 40, "iop/sharpen/amount")
  push_test("detail", "noise reduction", 25, "iop/denoiseprofile/strength")
  push_test("lens", "rotate", 2.5, "iop/ashift/rotation")
  push_test("lens", "vertical", 20, "iop/ashift/lens shift (vertical)")
  push_test("effects", "vignette amount", -30, "iop/vignette/brightness")
  log("also", "iop/vignette/saturation", read("iop/vignette/saturation"))
  push_test("effects", "grain amount", 20, "iop/grain/strength")
  push_test("calib", "red hue", 50, "iop/primaries/red hue")

  -- tone mapper switch: AgX -> filmic -> (both on) -> AgX
  local function tm_state(tag)
    log(tag, "switch", sd.panel.tm_switch.selected,
        "agx", dt.gui.action("iop/agx", "enable", "", ""),
        "filmicrgb", dt.gui.action("iop/filmicrgb", "enable", "", ""),
        "sigmoid", dt.gui.action("iop/sigmoid", "enable", "", ""),
        "contrast-path", find("basic", "contrast").paths[1])
  end
  local basic_sec = sd.panel.sections[1]
  if not basic_sec.open then sd.panel.set_open(basic_sec, true) end
  dt.control.sleep(1000)
  tm_state("tm-start")
  sd.panel.tm_switch.selected = 2; dt.control.sleep(2500)
  tm_state("tm-filmic")
  push_test("basic", "contrast", 50, "iop/filmicrgb/contrast")
  dt.gui.action("iop/agx", "enable", "on", 1); dt.control.sleep(4000)  -- outside the panel: needs the preview refresh
  tm_state("tm-both")
  sd.panel.tm_switch.selected = 1; dt.control.sleep(2500)
  tm_state("tm-agx")

  -- shortcut actions used by config/shortcuts-lightroom.txt (NaN = path not found)
  log("action", "lua/lightroom basic+ auto", dt.gui.action("lua/lightroom basic+ auto", "", "", 1))
  dt.control.sleep(3500)
  log("action", "iop/flip/rotate 90 degrees CCW", dt.gui.action("iop/flip/rotate 90 degrees CCW", "", "", 1))
  dt.control.sleep(1500)
  log("action", "iop/flip/rotate 90 degrees CW", dt.gui.action("iop/flip/rotate 90 degrees CW", "", "", 1))
  dt.control.sleep(1500)
  log("action", "flip enabled", dt.gui.action("iop/flip", "enable", "", ""))

  -- module switch: setting the check button clicks it -> callback switches the module
  local tg = find("lens", "enable profile corrections")
  log("toggle-before", "lens", dt.gui.action("iop/lens", "enable", "", ""), "button", tg.widget.value)
  tg.widget.value = not tg.widget.value
  dt.control.sleep(1500)
  log("toggle-after", "lens", dt.gui.action("iop/lens", "enable", "", ""), "button", tg.widget.value)

  -- reset to Lightroom neutral
  sd.panel.reset()
  dt.control.sleep(2000)
  for _, p in ipairs({ "iop/exposure/exposure", "iop/agx/curve/contrast", "iop/hazeremoval/strength",
                       "iop/vignette/brightness", "iop/sharpen/amount", "iop/primaries/red hue" }) do
    log("after-reset", p, read(p))
  end

  for _, m in ipairs({ "hazeremoval", "colorbalancergb", "toneequal", "colorequal", "sharpen",
                       "denoiseprofile", "ashift", "vignette", "grain", "primaries", "lens" }) do
    log("enabled-after", m, dt.gui.action("iop/" .. m, "enable", "", ""))
  end

  -- leave basic open for the screenshot; with "one section at a time" off
  -- (PROBE_RC) also tone curve: with the row cap's default (14) basic folds again
  local basic = sd.panel.sections[1]
  sd.panel.set_open(basic, true)
  if dt.preferences.read("lightroom_basic_plus", "solo_off", "bool") then
    sd.panel.set_open(sd.panel.sections[2], true)
  end
  dt.control.sleep(1500)
  local open = {}
  for _, s in ipairs(sd.panel.sections) do if s.open then open[#open + 1] = s.name end end
  -- after reset, exposure shows 0 at darktable's starting value (basic is open now)
  log("exposure-widget", find("basic", "exposure").widget.value, "dt", read("iop/exposure/exposure"))
  log("open-at-end", table.concat(open, ","), "max_rows", dt.preferences.read("lightroom_basic_plus", "max_rows", "integer"))
  log("DONE")
  out:close()
end

dt.control.dispatch(probe)
