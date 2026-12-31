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
      local want = state ~= "hidden" or (showing and id ~= "lightroom_basic_plus")
      if not lib then bad[#bad + 1] = id .. " missing" elseif lib.visible ~= want then bad[#bad + 1] = id end
    end
  end
  check(view .. (showing and " shows all panels" or " matches layout.conf"), #bad == 0, table.concat(bad, " "))
end

dt.control.dispatch(function()
  local ok, err = pcall(function()
    dt.control.sleep(6000)
    local layout, bp = require "lightroom/layout", require "lightroom/basic_plus"
    local P = bp.panel
    local PART = dt.preferences.read("probe", "part", "string")
    if PART == "panels" then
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
    if PART == "mask" then
    local M, E = P.mask, "iop/exposure/exposure"
    local function ev(i) return dt.gui.action(E, i, "value", "set", "") end
    local T, S, C = nil, {}, {}
    for _, x in ipairs(P.tools) do if x.name == "masking" then T = x end end
    for _, s in ipairs(P.sections) do S[s.name] = s for _, c in ipairs(s.controls) do C[s.name .. "." .. c.label] = c end end
    local function armed(n) return dt.gui.action("iop/blend/shapes/add " .. n, 0, "", "", "") == 1 end
    local base = ev(1)
    check_panels("darkroom", false)
    P.press_tool(T) dt.control.sleep(800)
    check("opening Masking adds nothing", not M.exists and not M.ev.widget.sensitive and not M.ready())
    shot("mask-start")
    M.add("ellipse", "on") dt.control.sleep(900)
    check("Radial starts a mask", M.exists and M.ready() and armed("ellipse"), tostring(M.exists) .. " " .. tostring(dt.gui.action("iop/blend/shapes/add ellipse", 0, "", "", "")))
    check("a new mask changes nothing", near(ev(1), base) and near(ev(-1), 0), ev(1) .. " / " .. ev(-1))
    check("darktable's modules stay folded", dt.gui.action("iop/exposure", -1, "show", "", "") == 0)
    check_panels("darkroom", false)
    shot("mask-armed")
    tap("a", 1150, 700) dt.control.sleep(1200)
    check("a click places the shape", dt.gui.action("iop/blend/tools/edit on canvas", 0, "", "", "") == 1 and not armed("ellipse"))
    M.ev.widget.value = 2 dt.control.sleep(1800)
    check("the slider moves the mask only", near(ev(-1), 2) and near(ev(1), base), ev(1) .. " / " .. ev(-1))
    shot("mask-ev")
    M.press("iop/blend/masks/invert output of selected group", "activate") dt.control.sleep(1800) shot("mask-invert")
    M.press("iop/blend/masks/invert output of selected group", "activate") dt.control.sleep(600)
    M.press("iop/blend/tools/display mask", "toggle") dt.control.sleep(1500) shot("mask-show")
    M.press("iop/blend/tools/display mask", "toggle") dt.control.sleep(500)
    P.press_tool(T) dt.control.sleep(700)
    P.set_open(S.light, true) dt.control.sleep(1200)
    C["light.exposure"].widget.value = 0.5 dt.control.sleep(1200)
    check("Light > Exposure moves the photo, not the mask", not near(ev(1), base) and near(ev(-1), 2), ev(1) .. " / " .. ev(-1))
    local now = ev(1)
    P.press_tool(T) dt.control.sleep(1000)
    check("Masking finds the mask again", M.exists and M.ready() and near(M.ev.widget.value, 2), M.ev.widget.value)
    M.delete() dt.control.sleep(800)
    check("Delete mask removes it, not the photo's exposure", not M.exists and not M.ready() and near(ev(1), now), ev(1))
    M.ev.widget.value = 1 dt.control.sleep(800)
    check("without a mask the slider does nothing", near(ev(1), now), ev(1))
    elseif PART == "brush" or PART == "linear" then
    local M, E, T = P.mask, "iop/exposure/exposure"
    local function ev(i) return dt.gui.action(E, i, "value", "set", "") end
    local function armed(n) return dt.gui.action("iop/blend/shapes/add " .. n, 0, "", "", "") == 1 end
    for _, x in ipairs(P.tools) do if x.name == "masking" then T = x end end
    local base = ev(1)
    if PART == "brush" then
    dt.gui.current_view(dt.gui.views.lighttable) dt.control.sleep(2000)
    dt.gui.views.darkroom.display_image(dt.database[1])
    dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(3500)
    P.press_tool(T) dt.control.sleep(600)
    M.add("brush", "ctrl-on") dt.control.sleep(800)
    check("Brush starts, on the second visit to Edit too", armed("brush"))
    tap("b1", 700, 400, 1000, 420) dt.control.sleep(600)
    check("Brush keeps painting after a stroke", armed("brush"))
    tap("b2", 700, 480, 1000, 500) dt.control.sleep(600)
    M.add("brush", "ctrl-on") dt.control.sleep(600)
    check("pressing Brush again stops it", not armed("brush"))
    M.ev.widget.value = -2 dt.control.sleep(1500)
    M.press("iop/blend/tools/display mask", "toggle") dt.control.sleep(1200) shot("mask-brush")
    else
    P.press_tool(T) dt.control.sleep(600)
    M.add("ellipse", "on") dt.control.sleep(800)
    tap("e", 800, 500) dt.control.sleep(600)
    M.ev.widget.value = -2 dt.control.sleep(1000)
    M.add("gradient", "on") dt.control.sleep(600)
    local lin = armed("gradient")
    tap("g", 1150, 1000) dt.control.sleep(1200)
    check("Linear adds to the same mask", lin and not armed("gradient") and near(ev(-1), -2) and near(ev(1), base), ev(1) .. " / " .. ev(-1))
    shot("mask-linear")
    M.press("iop/blend/masks/invert output of selected group", "activate") dt.control.sleep(1200) shot("mask-inverted")
    log("info", "before undo: mask", ev(-1))
    tap("undo", 99999, 14)          -- 14 x undo with the keyboard
    dt.control.sleep(800)
    check("undo works with the mask open", not near(ev(-1), -2), ev(1) .. " / " .. ev(-1)) shot("mask-undone")
    M.ev.widget.value = 1 dt.control.sleep(1000)
    check("after undoing everything the slider can't touch the photo", near(ev(1), base), ev(1) .. " / copy: " .. tostring(M.ready()))
    end
    elseif PART ~= "tools" then
    check_panels("darkroom", false) shot("edit")
    layout.toggle() check_panels("darkroom", true) layout.toggle() check_panels("darkroom", false)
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
    local function open_n() local n = 0 for _, s in ipairs(P.sections) do if s.open then n = n + 1 end end return n end
    local before = open_n()
    for _, x in ipairs({ "crop", "remove", "geometry" }) do
      P.press_tool(T[x]) dt.control.sleep(900)
      check(x .. " opens, sections fold", shown(T[x].module) == 1 and open_n() == 0, shown(T[x].module) .. " " .. open_n())
      if x == "crop" then shot("crop") end
    end
    P.press_tool(T.geometry) dt.control.sleep(600)
    check("sections come back", open_n() == before, open_n() .. " of " .. before)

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
