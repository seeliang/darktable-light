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
                       "colorbalancergb", "toneequal", "colorequal" }) do
    log("enabled", m, dt.gui.action("iop/" .. m, "enable", "", ""))
  end

  push_test("basic", "exposure (EV)", 1.25, "iop/exposure/exposure")
  push_test("basic", "contrast", 50, "iop/agx/curve/contrast")
  push_test("basic", "whites", 40, "iop/agx/white relative exposure")
  push_test("basic", "dehaze", 30, "iop/hazeremoval/strength")
  push_test("basic", "vibrance", 40, "iop/colorbalancergb/global vibrance")
  push_test("tone", "shadows", 50, "iop/toneequal/simple/-5 EV")
  push_test("hsl", "blue", 40, "iop/colorequal/hue/blue")
  push_test("grade", "saturation", 30, "iop/colorbalancergb/lift/chroma")

  for _, m in ipairs({ "hazeremoval", "colorbalancergb", "toneequal", "colorequal" }) do
    log("enabled-after", m, dt.gui.action("iop/" .. m, "enable", "", ""))
  end

  -- leave basic open for the screenshot
  local basic = sd.panel.sections[1]
  sd.panel.set_open(basic, true)
  dt.control.sleep(1500)
  log("DONE")
  out:close()
end

dt.control.dispatch(probe)
