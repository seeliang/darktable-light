-- Layout test, run by tests/run-layout-probe.sh in a throw-away darktable that was
-- set up by the real installer. Writes PASS / FAIL lines to <config>/probe.txt.
local dt = require "darktable"
dt.preferences.register("probe", "part", "string", "probe part", "", "panels")
local dir = dt.configuration.config_dir
local out = io.open(dir .. "/probe.txt", "w")
local function log(...)
  local s = {}
  for _, v in ipairs({ ... }) do s[#s + 1] = tostring(v) end
  out:write(table.concat(s, "\t"), "\n") out:flush()
end
local function check(name, ok, info) log(ok and "PASS" or "FAIL", name, info or "") end
local function shot(n)
  io.open(dir .. "/shot_" .. n, "w"):close()
  for _ = 1, 40 do dt.control.sleep(250) local f = io.open(dir .. "/done_" .. n) if f then f:close() return end end
end
local function tap(n, x, y, x2, y2)       -- a click sent to this window only; the mouse doesn't move
  local f = io.open(dir .. "/tap_" .. n .. ".tmp", "w") f:write(x, " ", y, " ", x2 or "", " ", y2 or "") f:close()
  os.rename(dir .. "/tap_" .. n .. ".tmp", dir .. "/tap_" .. n)
  for _ = 1, 40 do dt.control.sleep(250) local g = io.open(dir .. "/tapped_" .. n) if g then g:close() return end end
end
local function near(a, b) return a == a and b == b and math.abs(a - b) < 1e-3 end

local function check_panels(view, showing)
  local bad = {}
  for line in io.lines(dir .. "/lua/lightroom/layout.conf") do
    local v, id, state = line:match("^(%w+)/([%w_]+)%s*=%s*(%w+)")
    if v == view and id ~= "ext_editor" then
      local lib
      for k, l in pairs(dt.gui.libs) do if k == id then lib = l end end
      local want = state ~= "hidden" or (showing and id ~= "lightroom_basic_plus" and id ~= "ioporder")
      if not lib then bad[#bad + 1] = id .. " missing" elseif lib.visible ~= want then bad[#bad + 1] = id end
    end
  end
  check(view .. (showing and " shows all panels" or " matches layout.conf"), #bad == 0, table.concat(bad, " "))
end

dt.control.dispatch(function()
  local ok, err = pcall(function()
    dt.control.sleep(6000)
    log("BEGAN")
    local layout, bp = require "lightroom/layout", require "lightroom/basic_plus"
    local P = bp.panel
    local PART = dt.preferences.read("probe", "part", "string")
    local albums, albums_first = require("lightroom/collections").test, nil
    if PART == "panels" then
    local rules = dt.gui.libs.collect.filter()
    check("starting with an album doesn't switch to it", #dt.collection > 0 and not (rules[1] and rules[1].data:find("^Collections|")), #dt.collection .. " photos, " .. #rules .. " rules")
    albums_first = albums.combo.value
    albums.combo.selected = albums.combo.selected + 1 dt.control.sleep(1500)
    rules = dt.gui.libs.collect.filter()
    check("picking an album shows it", rules[1] and rules[1].data:find("^Collections|") and #dt.collection == 0, rules[1] and rules[1].data)
    albums.back() dt.control.sleep(1000)
    check("Back shows all photos again", #dt.collection > 0, #dt.collection)
    -- "visible" is true even when it isn't drawn: look at the screenshot too
    local lay = dt.gui.libs["lightroom_layout"]
    check("Library has the show-all button (see library.png)", lay.visible and lay.on_screen and lay.expanded)
    check_panels("lighttable", false) shot("library")
    local t = os.time() layout.toggle() check("switch takes under 3 s", os.time() - t < 3) check_panels("lighttable", true)
    layout.toggle() check_panels("lighttable", false)
    end

    dt.gui.selection({ dt.database[1] })
    dt.gui.views.darkroom.display_image(dt.database[1])
    dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(5500)
    if PART == "mask" or PART == "brush" or PART == "linear" or PART == "range" or PART == "color" then
    local M, T, C, SC, MC = P.mask, nil, {}, {}, {}
    local CB = "iop/colorbalancergb/"
    for _, x in ipairs(P.tools) do if x.name == "masking" then T = x end end
    for _, s in ipairs(P.sections) do for _, c in ipairs(s.controls) do C[s.name .. "." .. c.label] = c end end
    for _, c in ipairs(M.controls) do MC[c.label] = c end
    for _, c in ipairs(M.shape_controls) do SC[c.label] = c end
    local function get(n, i) return dt.gui.action(CB .. n, i, "value", "set", "") end
    local function state(i) local t = {} for _, n in ipairs({ "power/luminance", "contrast", "gain/luminance", "lift/luminance", "global saturation", "global vibrance", "power/chroma", "hue shift" }) do t[#t + 1] = string.format("%.4f", get(n, i)) end return table.concat(t, " ") end
    local ZERO = "0.0000 0.0000 0.0000 0.0000 0.0000 0.0000 0.0000 0.0000"
    local function armed(n) return dt.gui.action("iop/blend/shapes/add " .. n, 0, "", "", "") == 1 end
    local function ctl(n) return dt.gui.action("iop/blend/controls/" .. n, 0, "value", "set", "") end
    local function wait(ms) dt.control.sleep(ms or 900) end
    local function start(shape) if M.adding ~= "new" then M.choose("new") end M.draw(shape) wait() end
    local photo = state(1)
    P.press_tool(T) wait()
    check("opening Masking adds nothing and offers the shapes", #M.list == 0 and M.adding == "new")
    if PART == "mask" then
    check_panels("darkroom", false) shot("mask-start")
    start("ellipse")
    check("Radial makes a mask", #M.list == 1 and armed("ellipse"), #M.list)
    check("sliders wait for a shape", not M.placed and not MC.exposure.widget.sensitive)
    MC.exposure.widget.value = 2 wait()
    check("moving a waiting slider changes nothing", state(2) == ZERO, state(2))
    local small = SC.size.get()
    dt.gui.action("views/darkroom/increase brush size", 0, "", "", 1) wait(500)
    local larger = SC.size.get()
    SC.size.widget.value = larger + 3 wait()
    check("Size follows darktable's command, and a step of ours changes it", larger > small and SC.size.get() > larger, string.format("%.1f %.1f %.1f", small, larger, SC.size.get()))
    tap("a", 1150, 700) wait(1200)
    check("a click places the shape", M.placed and MC.exposure.widget.sensitive and not armed("ellipse"))
    check("darktable's modules stay folded", dt.gui.action("iop/colorbalancergb", -1, "show", "", "") == 0)
    SC.size.widget.value = 50 wait() SC.feather.widget.value = 30 wait()
    check("Size and Feather change the shape", near(ctl("size"), 0.25) and near(ctl("fade-out border"), 0.09), ctl("size") .. " " .. ctl("fade-out border"))
    for l, v in pairs({ exposure = 1.5, contrast = 40, highlights = -30, shadows = 25, saturation = 60, vibrance = -20 }) do MC[l].widget.value = v end
    wait(2000)
    local one = state(2)
    check("all six sliders reach the mask", one ~= ZERO and near(get("gain/luminance", 2), -0.15) and near(get("lift/luminance", 2), 0.125) and near(get("global saturation", 2), 0.3) and near(get("global vibrance", 2), -0.1), one)
    check("the photo's own values don't move", state(1) == photo, state(1))
    shot("mask-one")
    start("gradient") tap("g", 1150, 1000) wait(1200)
    check("a second mask starts at zero", #M.list == 2 and M.sel == 2 and M.placed and state(3) == ZERO and near(MC.exposure.widget.value, 0), state(3))
    MC.exposure.widget.value = -2 wait(1500)
    check("the second mask leaves the first alone", state(2) == one and state(3) ~= ZERO, state(2))
    shot("mask-two")
    M.select(1) wait(1200)
    check("selecting mask 1 shows its values", M.sel == 1 and math.abs(MC.exposure.widget.value - 1.5) < 0.02 and math.abs(MC.contrast.widget.value - 40) < 1, MC.exposure.widget.value .. " " .. MC.contrast.widget.value)
    M.overlay.value = true wait(1500)
    check("Show overlay", dt.gui.action("iop/blend/tools/display mask", 0, "", "", "") == 1) shot("mask-overlay")
    M.overlay.value = false wait()
    P.press_tool(T) wait()
    P.set_open(P.sections[1], true) wait(1200)
    C["light.exposure"].widget.value = 0.5 wait(1200)
    check("Light > Exposure leaves the masks alone", state(2) == one)
    check_panels("darkroom", false) shot("mask-closed")
    P.press_tool(T) wait(1200)
    check("Masking finds both masks again", #M.list == 2 and M.placed, #M.list)
    M.select(1) M.delete() wait()
    check("Delete removes only that mask", #M.list == 1 and state(1) == photo and near(get("global saturation", 2), 0) and state(2) ~= ZERO, state(2))
    M.delete() wait()
    check("deleting the last one keeps the photo's values", #M.list == 0 and state(1) == photo and M.adding == "new")
    elseif PART == "range" or PART == "color" then
    local PK = "iop/blend/pickers/set range"
    local function q(p) return dt.gui.action(p, 0, "", "", "") end
    M.range("color") wait(1500)
    check("Color range makes a mask", #M.list == 1 and M.placed and M.ranged)
    check("the eyedropper stays on", q(PK) == 1, q(PK)) shot("range-picker")
    tap("r1", 1650, 300, 1850, 480) wait(2500) shot("range-picked")
    M.pick() wait() check("pressing it again stops it", q(PK) == 0, q(PK))
    dt.gui.action("iop/blend/tools/display mask", 0, "", "on", 1) wait(3000) shot("range-overlay")
    dt.gui.action("iop/blend/tools/display mask", 0, "", "off", 1) wait()
    MC.exposure.widget.value = -2 wait(3000) shot("range-dark")
    check("sliders reach the mask", not near(get("power/luminance", M.list[1]), 0) and state(1) == photo)
    if PART == "color" then
    MC.exposure.widget.value = 0 MC.temp.widget.value = 100 wait(2500) shot("range-warm")
    MC.temp.widget.value = -100 wait(2500) shot("range-cool")
    MC.temp.widget.value = 0 MC.tint.widget.value = 100 wait(2500) shot("range-magenta")
    MC.tint.widget.value = 0 MC.hue.widget.value = 90 wait(2500) shot("range-hue") MC.hue.widget.value = 0 wait()
    for _, t in ipairs({ { 1, 0 }, { 7, -3 }, { -40, 25 }, { 100, 100 }, { -100, 60 } }) do
      MC.temp.widget.value = t[1] MC.tint.widget.value = t[2] wait(1200)
      P.mask.select(1) wait(900)
      local a, b = MC.temp.widget.value, MC.tint.widget.value
      check("Temp " .. t[1] .. " Tint " .. t[2] .. " come back the same", math.abs(a - t[1]) < 0.01 and math.abs(b - t[2]) < 0.01, a .. " " .. b)
    end
    MC.temp.widget.value = -40 wait()
    for v = 1, 25 do MC.tint.widget.value = v dt.control.sleep(120) end wait()
    check("dragging Tint leaves Temp alone", near(MC.temp.widget.value, -40) and near(MC.tint.widget.value, 25), MC.temp.widget.value)
    MC.hue.widget.value = 45 wait() check("Hue reaches the mask", near(get("hue shift", M.list[1]), 45)) MC.hue.widget.value = 0
    MC.temp.widget.value = 0 MC.tint.widget.value = 0 wait()
    check("Temp and Tint at 0 change nothing", near(get("power/chroma", M.list[1]), 0) and state(1) == photo, get("power/chroma", M.list[1]))
    else
    check("Feather is on and smooths the range", near(SC.feather.widget.value, 50) and near(dt.gui.action("iop/blend/blurring radius", 0, "value", "set", ""), 5), SC.feather.widget.value)
    SC.feather.widget.value = 80 wait(1500)
    check("the Feather slider works", near(dt.gui.action("iop/blend/feathering radius", 0, "value", "set", ""), 80))
    M.invert() wait(2500) shot("range-inverted") M.invert() wait()
    P.press_tool(T) wait() P.press_tool(T) wait(1500)
    check("the range is there on the next visit", #M.list == 1 and M.ranged and M.placed and near(SC.feather.widget.value, 80), SC.feather.widget.value)
    M.choose("new") M.range("luminance") wait(1500)
    check("Luminance range makes a second mask", #M.list == 2 and M.ranged, #M.list)
    check("it is smoothed and the eyedropper is on", near(SC.feather.widget.value, 50) and q(PK) == 1, SC.feather.widget.value .. " " .. q(PK))
    tap("r2", 1250, 900, 1300, 940) wait(2500) M.pick() wait()
    dt.gui.action("iop/blend/tools/display mask", 0, "", "on", 1) wait(3000) shot("range-lum")
    dt.gui.action("iop/blend/tools/display mask", 0, "", "off", 1) wait()
    M.choose("add") M.draw("ellipse") wait() tap("r3", 900, 900) wait(1500)
    check("a shape can join a range", #M.list == 2 and M.placed)
    end
    elseif PART == "brush" then
    start("brush")
    check("Brush starts", armed("brush"))
    tap("b1", 700, 400, 1000, 420) wait(600)
    check("Brush keeps painting after a stroke", armed("brush"))
    tap("b2", 700, 480, 1000, 500) wait(1000)
    check("sliders work while the brush is on", M.placed and MC.exposure.widget.sensitive)
    MC.exposure.widget.value = -2 wait(1500)
    check("and don't stop it", armed("brush") and state(2) ~= ZERO, state(2))
    shot("mask-brush")
    dt.gui.current_view(dt.gui.views.lighttable) wait(2000)
    dt.gui.views.darkroom.display_image(dt.database[1])
    dt.gui.current_view(dt.gui.views.darkroom) wait(4000)
    if not M.on then P.press_tool(T) end wait(1500)
    check("the mask is there on the next visit", #M.list == 1 and M.placed and math.abs(MC.exposure.widget.value + 2) < 0.02, #M.list .. " " .. MC.exposure.widget.value)
    shot("mask-reopened")
    else
    start("ellipse") tap("e", 800, 500) wait(1200)
    MC.exposure.widget.value = -2 wait(1200)
    M.choose("add") M.draw("gradient") wait()
    local lin, before = armed("gradient"), state(2)
    tap("g", 1150, 1000) wait(1200)
    check("Add puts a second shape in the same mask", lin and #M.list == 1 and state(2) == before, #M.list)
    shot("mask-linear") M.invert() wait(1200) shot("mask-inverted")
    tap("undo", "key", "0x7B", 14) wait(1500)       -- 14 x F12: undo
    check("undo takes the mask off the list", #M.list == 0 or state(2) == ZERO or not M.placed, #M.list)
    shot("mask-undone")
    MC.exposure.widget.value = 1 SC.size.widget.value = 80 wait(1200)
    check("after undoing everything the sliders can't touch the photo", state(1) == photo, state(1))
    end
    elseif PART ~= "tools" then
    check_panels("darkroom", false) shot("edit")
    layout.toggle() check_panels("darkroom", true) layout.toggle() check_panels("darkroom", false)
    check("showing and hiding panels keeps the photos and the album", #dt.collection > 0 and albums.combo.value ~= albums_first, #dt.collection .. " " .. albums.combo.value)
    -- one click: darktable sends a burst of 3 (clear, open photo, clicked photo)
    local a, b = dt.gui.views.darkroom.display_image(), nil
    for _, i in ipairs(dt.database) do if i.id ~= a.id then b = i break end end
    dt.gui.selection({ a }) dt.control.sleep(600)
    dt.gui.selection({ a, b }) dt.control.sleep(1500)   -- 2 events; a real ctrl+click sends 1
    check("ctrl+click keeps the photo open", dt.gui.views.darkroom.display_image().id == a.id)
    dt.gui.selection({}) dt.gui.selection({ a, b }) dt.control.sleep(3500)
    check("one click opens the photo", dt.gui.views.darkroom.display_image().id == b.id)
    else

    local S, C = {}, {}
    for _, s in ipairs(P.sections) do S[s.name] = s for _, c in ipairs(s.controls) do C[s.name .. "." .. c.label] = c end end
    local names = {} for _, s in ipairs(P.sections) do if not s.parent then names[#names + 1] = s.name end end
    check("section order", table.concat(names, " ") == "light color effects detail optics geometry", table.concat(names, " "))

    local T = {} for _, x in ipairs(P.tools) do T[x.name] = x end
    local function shown(m, i) return dt.gui.action("iop/" .. m, i or 1, "show", "", "") end
    shot("tool-none")
    for _, x in ipairs({ "crop", "remove", "geometry" }) do
      P.press_tool(T[x]) dt.control.sleep(900)
      local others = 0
      for _, y in ipairs({ "crop", "remove", "geometry" }) do if y ~= x then others = others + shown(T[y].module) end end
      check(x .. " takes over the column", shown(T[x].module) == 1 and others == 0 and P.view() == 3, shown(T[x].module) .. " " .. others .. " " .. P.view())
      shot("tool-" .. x)
    end
    P.press_tool(T.crop) dt.control.sleep(1500)
    check("crop stays open", P.view() == 3)
    dt.gui.action("iop/crop", 1, "focus", "off", 1) dt.control.sleep(1500)      -- what Enter does
    check("applying the crop closes the tool", P.view() == 2, P.view())
    P.press_tool(T.geometry) dt.control.sleep(900)
    P.mask.done() dt.control.sleep(900)
    check("Done brings the sliders back", P.view() == 2 and shown("ashift") == 0, P.view())
    shot("tool-done")

    local V = "iop/colorbalancergb/global vibrance"
    dt.gui.action("iop/colorbalancergb", 1, "instance", "new", 1) dt.control.sleep(1200)
    P.set_open(S.color, true) dt.control.sleep(1200)
    local v2 = dt.gui.action(V, -1, "value", "set", "")
    C["color.vibrance"].widget.value = 40 dt.control.sleep(1500)
    check("Vibrance moves the photo, not a copy", not near(dt.gui.action(V, 1, "value", "set", ""), v2) and near(dt.gui.action(V, -1, "value", "set", ""), v2))
    P.set_open(S.mixer, true) dt.control.sleep(800) shot("color")
    check("nested section opens with its parent", S.color.open and S.mixer.open)

    end
  end)
  if not ok then log("FAIL", "error", err) end
  log("DONE")
end)
