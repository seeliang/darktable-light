-- Albums, panels, tools and masks (specs/001-lightroom-layout), run by tests/run.sh
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, shot, tap, setting = T.check, T.shot, T.tap, T.setting
local function wait(ms) T.wait(ms or 900) end
local function near(a, b) return a == a and b == b and math.abs(a - b) < 1e-3 end
local function plugin(name) return package.loaded["lightroom/" .. name] end

local P, M                     -- the Edit panel, and its masks
local C, MC, SC = {}, {}, {}   -- the sliders: "section.name"; of a mask; of a shape
local function open_edit()
  P = plugin("basic_plus").panel
  M = P.mask
  for _, s in ipairs(P.sections) do for _, c in ipairs(s.controls) do C[s.name .. "." .. c.label] = c end end
  for _, c in ipairs(M.controls) do MC[c.label] = c end
  for _, c in ipairs(M.shape_controls) do SC[c.label] = c end
  T.edit(dt.database[1].filename) wait(3000)
end

-- every panel as config/layout.conf says. "hidden" ones are in the window, folded; whether the
-- style file really makes them invisible is for the pictures to show
local function check_panels(view, showing)
  local bad = {}
  for line in io.lines(T.dir .. "/lua/lightroom/layout.conf") do
    local v, id, state = line:match("^(%w+)/([%w_]+)%s*=%s*(%w+)")
    if v == view then
      local lib
      for k, l in pairs(dt.gui.libs) do if k == id then lib = l end end
      local there = state ~= "off" or (showing and id == "navigation")
      if not lib then bad[#bad + 1] = id .. " missing"
      elseif lib.visible ~= there then bad[#bad + 1] = id .. (there and " isn't there" or " is there")
      elseif state == "hidden" and not showing and id ~= "modulegroups" and setting("plugins/" .. view .. "/" .. id .. "/expanded") then bad[#bad + 1] = id .. " isn't folded" end
    end
  end
  check(view .. (showing and ": all panels" or ": panels as in layout.conf"), #bad == 0, table.concat(bad, ", "))
end

local parts = {}

function parts.panels()
  local layout, albums = plugin("layout"), plugin("collections").test
  local function rule() return (dt.gui.libs.collect.filter()[1] or {}).data or "" end
  check("starting with albums doesn't open one", #dt.collection > 0 and not rule():find("^Collections|"), #dt.collection .. " photos, " .. rule())
  local name
  for _, r in ipairs(albums.rows()) do name = name or r.album end
  albums.open_album(name) wait(500)
  check("picking an album shows it", rule():find("^Collections|") and #dt.collection == 0, rule())
  albums.open("all") wait(500)
  check("All Photos shows all photos again", #dt.collection > 0, #dt.collection)
  check_panels("lighttable", false) shot("library")
  local t = os.time() layout.toggle() check("switch takes under 3 s", os.time() - t < 3) check_panels("lighttable", true)
  layout.toggle() check_panels("lighttable", false)
  open_edit()
  check_panels("darkroom", false) shot("edit")
  layout.toggle() check_panels("darkroom", true) layout.toggle() check_panels("darkroom", false)
  check("showing and hiding panels keeps the photos and the album", #dt.collection > 0 and albums.state() == "all", #dt.collection .. " " .. tostring((albums.state())))
  -- one click: darktable sends a burst of 3 (clear, open photo, clicked photo)
  local a, b = dt.gui.views.darkroom.display_image(), nil
  for _, i in ipairs(dt.database) do if i.id ~= a.id then b = i break end end
  dt.gui.selection({ a }) wait(600)
  dt.gui.selection({ a, b }) wait(1500)                        -- 2 events; a real ctrl+click sends 1
  check("ctrl+click keeps the photo open", dt.gui.views.darkroom.display_image().id == a.id)
  dt.gui.selection({}) dt.gui.selection({ a, b }) wait(3500)
  check("one click opens the photo", dt.gui.views.darkroom.display_image().id == b.id)
end

function parts.tools()
  open_edit()
  local S = {} for _, s in ipairs(P.sections) do S[s.name] = s end
  local names = {} for _, s in ipairs(P.sections) do if not s.parent then names[#names + 1] = s.name end end
  check("section order", table.concat(names, " ") == "light color effects detail optics geometry calibration", table.concat(names, " "))
  local MODULE = { crop = "crop", remove = "retouch", perspective = "ashift" }
  local function shown(tool) return dt.gui.action("iop/" .. MODULE[tool], 1, "show", "", "") end
  shot("tool-none")
  for tool in pairs(MODULE) do
    P.press_tool(tool) wait()
    local others = 0
    for other in pairs(MODULE) do if other ~= tool then others = others + shown(other) end end
    if tool == "remove" then
      check("remove opens its own page and focuses retouch", P.view() == 11 and shown("remove") == 0 and others == 0 and dt.gui.action("iop/retouch", 1, "focus", "", "") == 1, P.view())
    elseif tool == "crop" then
      check("crop opens its own page and focuses crop", P.view() == 5 and shown("crop") == 0 and others == 0 and dt.gui.action("iop/crop", 1, "focus", "", "") == 1, P.view())
    else
      check(tool .. " takes over the column", shown(tool) == 1 and others == 0 and P.view() == 3, shown(tool) .. " " .. others .. " " .. P.view())
    end
    shot("tool-" .. tool)
  end
  P.show_sliders() wait() P.press_tool("crop") wait(1500)
  check("crop stays open", P.view() == 5)
  P.crop.flip_h() wait(500)
  check("crop flip H enables flip", dt.gui.action("iop/flip", 1, "enable", "", "") == 1)
  P.crop.flip_h() wait(400)
  dt.gui.action("iop/crop", 1, "focus", "off", 1) wait(1500)   -- what Enter does
  check("applying the crop closes the tool", P.view() == 2, P.view())
  P.press_tool("perspective") wait()
  M.done() wait()
  check("Done brings the sliders back", P.view() == 2 and shown("perspective") == 0, P.view())
  shot("tool-done")

  -- Geometry: Upright, Aspect, Constrain crop
  P.set_open(S.geometry, true) wait(600)
  P.upright("full") wait(800)
  local rot_full = dt.gui.action("iop/ashift/rotation", 1, "value", "set", "")
  local v_full = dt.gui.action("iop/ashift/lens shift (vertical)", 1, "value", "set", "")
  check("Upright Full adjusts perspective", not near(rot_full, 0) or not near(v_full, 0), string.format("rot=%.3f v=%.3f", rot_full, v_full))
  P.upright("level") wait(800)
  check("Upright Level resets lens shift", near(dt.gui.action("iop/ashift/lens shift (vertical)", 1, "value", "set", ""), 0))
  P.guided() wait(400)
  local lines_on = dt.gui.action("iop/ashift/structure/lines", 1, "", "", "") == 1
  P.guided() wait(300)
  check("Guided toggles structure lines", lines_on and dt.gui.action("iop/ashift/structure/lines", 1, "", "", "") == 0)
  C["geometry.aspect"].widget.value = 30 wait(1200)
  check("Aspect adjusts ashift aspect", dt.gui.action("iop/ashift/aspect adjust", 1, "value", "set", "") > 1.05)
  C["geometry.constrain crop"].widget.value = true wait(600)
  check("Constrain crop turns on automatic cropping", dt.gui.action("iop/ashift/automatic cropping", 1, "selection", "", "") ~= -1)
  dt.gui.action("iop/ashift", 1, "reset", "", 1) wait(400)

  -- Calibration: Red Hue
  P.set_open(S.calibration, true) wait(600)
  C["calibration.red hue"].widget.value = 50 wait(1200)
  check("Calibration Red Hue moves primaries", dt.gui.action("iop/primaries/red hue", 1, "value", "set", "") > 0.1)
  P.reset() wait(1200)

  local V = "iop/colorbalancergb/global vibrance"
  dt.gui.action("iop/colorbalancergb", 1, "instance", "new", 1) wait(1200)
  P.set_open(S.color, true) wait(1200)
  P.wb_combo.selected = 2 wait(800)                             -- Daylight
  local t_day = dt.gui.action("iop/temperature/temperature", 1, "value", "set", "")
  check("WB Daylight sets ~5500 K", math.abs(t_day - 5500) < 50, t_day)
  local wrong = {}
  for i = 2, 7 do
    P.wb_combo.selected = i local name = P.wb_combo.value wait(1200)
    if P.wb_combo.value ~= name then wrong[#wrong + 1] = name .. " became " .. P.wb_combo.value end
  end
  check("each white balance keeps its name", #wrong == 0, table.concat(wrong, ", "))
  P.toggle_wb_picker() wait(400)
  local wb_pick_on = dt.gui.action("iop/temperature/settings/from image area", 1, "", "", "") == 1
  P.toggle_wb_picker() wait(400)
  check("WB eyedropper toggles", wb_pick_on and dt.gui.action("iop/temperature/settings/from image area", 1, "", "", "") == 0)
  P.wb_combo.selected = 1 wait(600)                             -- As Shot
  local copy = dt.gui.action(V, -1, "value", "set", "")
  C["color.vibrance"].widget.value = 40 wait(1500)
  check("Vibrance moves the photo, not a copy", not near(dt.gui.action(V, 1, "value", "set", ""), copy) and near(dt.gui.action(V, -1, "value", "set", ""), copy))
  P.set_open(S.mixer, true) wait(800) shot("color")
  check("nested section opens with its parent", S.color.open and S.mixer.open)
end

-- - - - masks
local CB = "iop/colorbalancergb/"
local function get(n, i) return dt.gui.action(CB .. n, i, "value", "set", "") end
local function state(i) local t = {} for _, n in ipairs({ "power/luminance", "contrast", "gain/luminance", "lift/luminance", "global saturation", "global vibrance", "power/chroma", "hue shift" }) do t[#t + 1] = string.format("%.4f", get(n, i)) end return table.concat(t, " ") end
local ZERO = "0.0000 0.0000 0.0000 0.0000 0.0000 0.0000 0.0000 0.0000"
local function armed(n) return T.ask("iop/blend/shapes/add " .. n) == 1 end
local function ctl(n) return dt.gui.action("iop/blend/controls/" .. n, 0, "value", "set", "") end
local function start(shape) if M.adding ~= "new" then M.choose("new") end M.draw(shape) wait() end
local OVERLAY, PICKER = "iop/blend/tools/display mask", "iop/blend/pickers/set range"
local function overlay_shot(name) T.act(OVERLAY, "", "on") wait(3000) shot(name) T.act(OVERLAY, "", "off") wait() end
local photo                                                    -- the photo's own values

local function open_masking()
  open_edit()
  photo = state(1)
  P.press_tool("masking") wait()
  check("opening Masking adds nothing and offers the shapes", #M.list == 0 and M.adding == "new")
end

function parts.mask()
  open_masking()
  check_panels("darkroom", false) shot("mask-start")
  start("ellipse")
  check("Radial makes a mask", #M.list == 1 and armed("ellipse"), #M.list)
  check("sliders wait for a shape", not M.placed and not MC.exposure.widget.sensitive)
  MC.exposure.widget.value = 2 wait()
  check("moving a waiting slider changes nothing", state(2) == ZERO, state(2))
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
  check("Show overlay", T.ask(OVERLAY) == 1) shot("mask-overlay")
  M.overlay.value = false wait()
  P.press_tool("masking") wait()
  P.set_open(P.sections[1], true) wait(1200)
  C["light.exposure"].widget.value = 0.5 wait(1200)
  check("Light > Exposure leaves the masks alone", state(2) == one)
  check_panels("darkroom", false) shot("mask-closed")
  P.press_tool("masking") wait(1200)
  check("Masking finds both masks again", #M.list == 2 and M.placed, #M.list)
  M.select(1) M.delete() wait()
  check("Delete removes only that mask", #M.list == 1 and state(1) == photo and near(get("global saturation", 2), 0) and state(2) ~= ZERO, state(2))
  M.delete() wait()
  check("deleting the last one keeps the photo's values", #M.list == 0 and state(1) == photo and M.adding == "new")
  -- the panel's refresh can come at any moment. Here it comes in the middle of counting the masks,
  -- each time a new one is being made and the panel looks whether a copy is a mask (math.abs)
  start("ellipse") tap("b", 1150, 700) wait(1200)
  local abs, me, times = math.abs, coroutine.running(), 0
  math.abs = function(x)
    if coroutine.running() == me then
      local done = false
      dt.control.dispatch(function() M.sync() done = true end)
      while not done do wait(5) end
      times = times + 1
    end
    return abs(x)
  end
  M.choose("new") M.draw("gradient") math.abs = abs wait()
  check("a refresh in the middle doesn't disturb a new mask", #M.list == 2 and M.sel == 2 and not M.placed and armed("gradient") and times > 0,
        string.format("%d masks, mask %d, %d times", #M.list, M.sel, times))
  tap("h", 1150, 1000) wait(1200) check("and it gets its shape", #M.list == 2 and M.sel == 2 and M.placed)
end

local function color_mask()
  open_masking()
  M.range("color") wait(1500)
  check("Color range makes a mask", #M.list == 1 and M.placed and M.ranged)
  check("the eyedropper stays on", T.ask(PICKER) == 1, T.ask(PICKER)) shot("range-picker")
  tap("r1", 1550, 300, 1750, 480) wait(2500) shot("range-picked")
  M.pick() wait() check("pressing it again stops it", T.ask(PICKER) == 0, T.ask(PICKER))
  overlay_shot("range-overlay")
  MC.exposure.widget.value = -2 wait(3000) shot("range-dark")
  check("sliders reach the mask", not near(get("power/luminance", M.list[1]), 0) and state(1) == photo)
end

function parts.color()
  color_mask()
  MC.exposure.widget.value = 0 MC.temp.widget.value = 100 wait(2500) shot("range-warm")
  MC.temp.widget.value = -100 wait(2500) shot("range-cool")
  MC.temp.widget.value = 0 MC.tint.widget.value = 100 wait(2500) shot("range-magenta")
  MC.tint.widget.value = 0 MC.hue.widget.value = 90 wait(2500) shot("range-hue") MC.hue.widget.value = 0 wait()
  for _, t in ipairs({ { 1, 0 }, { 7, -3 }, { -40, 25 }, { 100, 100 }, { -100, 60 } }) do
    MC.temp.widget.value = t[1] MC.tint.widget.value = t[2] wait(1200)
    M.select(1) wait()
    local a, b = MC.temp.widget.value, MC.tint.widget.value
    check("Temp " .. t[1] .. " Tint " .. t[2] .. " come back the same", math.abs(a - t[1]) < 0.01 and math.abs(b - t[2]) < 0.01, a .. " " .. b)
  end
  MC.temp.widget.value = -40 wait()
  for v = 1, 25 do MC.tint.widget.value = v wait(120) end wait()
  check("dragging Tint leaves Temp alone", near(MC.temp.widget.value, -40) and near(MC.tint.widget.value, 25), MC.temp.widget.value)
  MC.hue.widget.value = 45 wait() check("Hue reaches the mask", near(get("hue shift", M.list[1]), 45)) MC.hue.widget.value = 0
  MC.temp.widget.value = 0 MC.tint.widget.value = 0 wait()
  check("Temp and Tint at 0 change nothing", near(get("power/chroma", M.list[1]), 0) and state(1) == photo, get("power/chroma", M.list[1]))
end

function parts.range()
  color_mask()
  local function setting_of(n) return dt.gui.action("iop/blend/" .. n .. " radius", 0, "value", "set", "") end
  check("Feather is on and smooths the range", near(SC.feather.widget.value, 50) and near(setting_of("blurring"), 5), SC.feather.widget.value)
  SC.feather.widget.value = 80 wait(1500)
  check("the Feather slider works", near(setting_of("feathering"), 80))
  M.invert() wait(2500) shot("range-inverted") M.invert() wait()
  P.press_tool("masking") wait() P.press_tool("masking") wait(1500)
  check("the range is there on the next visit", #M.list == 1 and M.ranged and M.placed and near(SC.feather.widget.value, 80), SC.feather.widget.value)
  M.choose("new") M.range("luminance") wait(1500)
  check("Luminance range makes a second mask", #M.list == 2 and M.ranged, #M.list)
  check("it is smoothed and the eyedropper is on", near(SC.feather.widget.value, 50) and T.ask(PICKER) == 1, SC.feather.widget.value .. " " .. T.ask(PICKER))
  tap("r2", 1250, 900, 1300, 940) wait(2500) M.pick() wait()
  overlay_shot("range-lum")
  M.choose("add") M.draw("ellipse") wait() tap("r3", 900, 900) wait(1500)
  check("a shape can join a range", #M.list == 2 and M.placed)
end

function parts.brush()
  open_masking()
  start("brush")
  check("Brush starts", armed("brush"))
  tap("b1", 700, 400, 1000, 420) wait(600)
  check("Brush keeps painting after a stroke", armed("brush"))
  tap("b2", 700, 480, 1000, 500) wait(1000)
  check("sliders work while the brush is on", M.placed and MC.exposure.widget.sensitive)
  MC.exposure.widget.value = -2 wait(1500)
  check("and don't stop it", armed("brush") and state(2) ~= ZERO, state(2))
  shot("mask-brush")
  T.library() T.edit(dt.database[1].filename) wait(2000)
  if not M.on then P.press_tool("masking") end wait(1500)
  check("the mask is there on the next visit", #M.list == 1 and M.placed and math.abs(MC.exposure.widget.value + 2) < 0.02, #M.list .. " " .. MC.exposure.widget.value)
  shot("mask-reopened")
end

function parts.linear()
  open_masking()
  start("ellipse") tap("e", 800, 500) wait(1200)
  MC.exposure.widget.value = -2 wait(1200)
  M.choose("add") M.draw("gradient") wait()
  local lin, before = armed("gradient"), state(2)
  tap("g", 1150, 1000) wait(1200)
  check("Add puts a second shape in the same mask", lin and #M.list == 1 and state(2) == before, #M.list)
  shot("mask-linear") M.invert() wait(1200) shot("mask-inverted")
  tap("undo", "key", "0x7B", 14) wait(1500)                    -- 14 x F12: undo
  check("undo takes the mask off the list", #M.list == 0 or state(2) == ZERO or not M.placed, #M.list)
  shot("mask-undone")
  MC.exposure.widget.value = 1 SC.size.widget.value = 80 wait(1200)
  check("after undoing everything the sliders can't touch the photo", state(1) == photo, state(1))
end

function parts.switch()
  local room = dt.gui.views.darkroom
  T.edit(dt.database[1].filename)
  local n, moved = 0, 0
  for i = 1, 15 do
    local a, b = room.display_image(), nil
    for _, img in ipairs(dt.database) do if img.id ~= a.id then b = img break end end
    n = n + 1
    dt.gui.selection({}) dt.gui.selection({ a, b }) wait(1300)
    if room.display_image().id == b.id then moved = moved + 1 end
  end
  for i = 1, 5 do
    local a, b, c = room.display_image(), nil, nil
    for _, img in ipairs(dt.database) do
      if img.id ~= a.id and not b then b = img
      elseif img.id ~= a.id and img.id ~= b.id then c = img break end
    end
    n = n + 1
    dt.gui.selection({}) dt.gui.selection({ a, b }) wait(200 + i * 70)
    dt.gui.selection({}) dt.gui.selection({ room.display_image(), c }) wait(1300)
    if room.display_image().id == c.id then moved = moved + 1 end
  end
  check("one-click photo switching", moved > 0, n .. " switches, " .. moved .. " arrived")
end

T.run(parts)
