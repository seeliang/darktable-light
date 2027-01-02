-- The pages of the icon strip for steps 2 and 3 of docs/lightroom-roadmap.md, run by tests/run.sh
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local photos = require "lightroom/lib/photos"
local check, shot, wait, act, ask = T.check, T.shot, T.wait, T.act, T.ask
local function near(a, b, tolerance) return a == a and b == b and math.abs(a - b) < (tolerance or 1e-3) end
local function get(path) return dt.gui.action("iop/" .. path, 1, "value", "set", "") end
local function exposure(v) return dt.gui.action("iop/exposure/exposure", 1, "value", "set", v or "") end
local function lit(i) return i.name:match("_on$") ~= nil end
local function on(module) return dt.gui.action("iop/" .. module, 1, "enable", "", "") == 1 end

local P, S                     -- the Edit panel and its icons
local function open(photo)
  P = package.loaded["lightroom/basic_plus"].panel
  S = P.strip
  local p = T.edit(photo) wait(1200)
  return p
end
local function page(name)
  if not lit(S[name]) then P.press_tool(name) end
  wait(900)
end

local parts = {}

-- Glow, Defringe and the Amount of a mask
function parts.extras()
  open("lake-1")
  local function section(name)
    for _, s in ipairs(P.sections) do
      if s.name == name then
        if not s.open then P.set_open(s, true) end
        wait(900)
        local c = {}
        for _, one in ipairs(s.controls) do c[one.label] = one end
        return c
      end
    end
  end
  local c = section("light")
  c.exposure.widget.value = 0.5 wait(1200) open("lake-2") check("the next photo starts at 0", near(c.exposure.widget.value, 0), c.exposure.widget.value)
  open("lake-1") check("Exposure of a JPG is the same when it's opened again", near(c.exposure.widget.value, 0.5, 0.01) and near(exposure(), 0.5, 0.01), c.exposure.widget.value .. " " .. exposure())
  c = section("effects")
  check("no glow at first", c.glow.widget.value == 0 and c["glow size"].widget.value == 20 and not on("bloom"))
  c["glow size"].widget.value = 60 wait(1200)
  check("its size alone changes nothing", near(get("bloom/strength"), 0) and near(get("bloom/size"), 60, 0.01) and c.glow.widget.value == 0, get("bloom/strength"))
  c.glow.widget.value = 50 wait(1500) shot("glow")
  check("Glow", near(get("bloom/strength"), 25, 0.01) and near(get("bloom/threshold"), 75, 0.01) and on("bloom"), get("bloom/strength"))
  T.undo() T.undo() wait(1500)
  check("undo takes it back", c.glow.widget.value == 0, c.glow.widget.value)
  c = section("optics")
  check("no Defringe at first", c.defringe.widget.value == 0 and not on("cacorrectrgb"))
  c.defringe.widget.value = 50 wait(1200)
  check("Defringe removes colored edges, and lights the switch above", near(get("cacorrectrgb/strength"), 1, 0.01) and on("cacorrectrgb") and c["remove chromatic aberration"].widget.value)
  P.reset() wait(900) check("Reset", near(get("cacorrectrgb/strength"), 0, 0.01) and c.defringe.widget.value == 0, c.defringe.widget.value)
  P.press_tool("masking") wait(900) P.new_mask(P.mask.draw, "ellipse") wait(900) T.tap("oval", 700, 400) wait(1500)
  local amount = P.mask.amount.widget
  check("a new mask has all of its changes", amount.sensitive and amount.value == 100, amount.value)
  P.mask.controls[1].widget.value = 2 wait(1200)
  amount.value = 40 wait(1200) shot("amount")
  check("Amount", near(P.mask.amount.get(), 40, 0.5), P.mask.amount.get())
  P.show_sliders() wait(600) P.press_tool("masking") wait(1200)
  check("and it's still there when Masking opens again", near(amount.value, 40, 0.5), amount.value)
end

-- the curve's graph, and the mouse wheel on the photo
function parts.onphoto()
  local function shown(module) return dt.gui.action("iop/" .. module, 1, "show", "", "") == 1 end
  local function list(prefix, names) local t = {} for i, n in ipairs(names) do t[i] = string.format("%.3f", get(prefix .. n)) end return table.concat(t, " ") end
  local function tones() return list("toneequal/simple/", { "-6 EV", "-5 EV", "-4 EV", "-3 EV", "-2 EV", "-1 EV", "+0 EV" }) end
  local function colors() return list("colorequal/saturation/", { "red", "orange", "yellow", "green", "cyan", "blue", "lavender", "magenta" }) end
  open("lake-1")
  P.press_tool("curve") wait(1500)
  check("Graph opens darktable's curve below its page", shown("tonecurve") and P.view() == 3 and lit(S.edit), P.view()) shot("curve")
  P.press_tool("tones") wait(3000)
  check("only one of them is open", shown("toneequal") and not shown("tonecurve"))
  local before = tones() T.tap("lighter", "wheel", 1000, 330, 4) wait(1500) shot("tones")
  check("the wheel makes the tone under the mouse lighter", tones() ~= before, before .. " > " .. tones())
  P.show_sliders() wait(1200)
  check("Done closes it, and the change stays", not shown("toneequal") and tones() ~= before and P.view() == 2)
  P.press_tool("colors") wait(1500) P.show_sliders() wait(800)
  check("the color tool is off again if nothing was changed", not on("colorequal"))
  P.press_tool("colors") wait(3000)
  dt.gui.action("iop/colorequal/page", 1, "saturation", "activate", 1) wait(800)
  before = colors() T.tap("color", "wheel", 1000, 330, 4) wait(1500) shot("colors")
  check("and the color under the mouse", colors() ~= before, before .. " > " .. colors())
  P.show_sliders() wait(1000)
  P.mask.point_color() wait(1500)
  check("Point Color starts a mask with a color range", P.view() == 1 and #P.mask.list == 1 and lit(S.masking)) shot("point-color")
  P.show_sliders()
end

-- Heal and Clone
function parts.remove()
  open("house-1")
  local R = P.remove
  P.press_tool("remove") wait(1500)
  check("Remove opens its own page with the brush ready", P.view() == 11 and lit(S.remove) and R.shape() == "brush", P.view()) shot("remove")
  P.show_sliders() wait(800) check("only looking doesn't touch the photo", not on("retouch") and not T.photo("house-1").is_altered)
  exposure(0.5) wait(1500) P.press_tool("remove") wait(1500) R.choose("clone") wait(600) R.choose("heal") wait(600)
  require("lightroom/lib/window").open("grid") wait(1500) T.edit("house-2") T.edit("house-1") wait(1000)
  check("nor does leaving Edit, and what was changed before stays", not on("retouch") and near(exposure(), 0.5, 0.01), exposure())
  P.press_tool("remove") wait(1500) exposure(1) wait(1200) P.show_sliders() wait(1500)
  check("a change made meanwhile stays too", not on("retouch") and near(exposure(), 1, 0.01), exposure())
  P.press_tool("remove") wait(1500)
  R.draw("circle") wait(500) for _ = 1, 3 do R.size("increase brush size") end wait(300)
  T.tap("one", 700, 320) wait(2000) T.tap("two", 900, 330) wait(2000) shot("circles")
  check("one spot after the other", on("retouch") and R.shape() == "circle")
  R.choose("clone") wait(500) check("Clone keeps the circle", R.shape() == "circle")
  T.tap("three", 760, 560) wait(2000)
  R.spots() wait(1000) check("Edit spots shows them", R.shape() == nil) shot("spots")
  T.tap("pick", "rest", 760, 560) T.tap("beside", "rest", 1000, 700) T.tap("again", "rest", 760, 560) wait(1000)
  local v = R.opacity() check("the opacity of a spot", v == v and R.slider.widget.sensitive, v)
  R.slider.widget.value = 40 wait(1500) check("can be changed", math.abs(R.opacity() - 0.4) < 0.01, R.opacity()) shot("opacity")
  P.press_tool("remove") wait(1500) check("closed: no outlines, and the spots stay", P.view() == 2 and on("retouch") and R.shape() == nil) shot("removed")
  P.press_tool("remove") wait(1500) R.reset() wait(1500) check("Reset deletes them, and the brush is ready again", R.shape() == "brush") shot("reset")
  P.press_tool("crop") wait(1500) check("another tool takes over", P.view() == 5 and R.shape() == nil) shot("crop")
  P.show_sliders()
end

-- Favorites and Presets
function parts.pages()
  open("lake-1")
  page("favorites") shot("favorites")
  check("Favorites opens its page", P.view() == 8 and lit(S.favorites))
  local fav, shown = {}, {}
  for _, c in ipairs(P.p3.fav_controls) do fav[c.label] = c if c.line.visible then shown[#shown + 1] = c.label end end
  check("with seven sliders at first", #shown == 7, table.concat(shown, ", "))
  local before = exposure()
  fav.exposure.widget.value = 1 wait(1500)
  check("a slider there changes the photo", near(exposure(), before + 1, 0.02), before .. " " .. exposure())
  exposure(before + 2) wait(2000)
  check("and follows darktable", near(fav.exposure.widget.value, 2, 0.02), fav.exposure.widget.value)
  P.p3.toggle_fav("clarity") wait(300)
  local saved = dt.preferences.read("lightroom_basic_plus", "favorites", "string")
  check("another slider can be added", fav.clarity.line.visible and saved:find("clarity", 1, true), saved)
  P.p3.toggle_fav("clarity") wait(300)
  check("and removed", not fav.clarity.line.visible)
  open("lake-2") page("favorites")
  check("the next photo shows its own values", near(fav.exposure.widget.value, 0, 0.02) and near(exposure(), before), fav.exposure.widget.value)

  open("lake-1")
  page("crop")
  P.crop.straighten.widget.value = 2 wait(1500)
  check("Straighten on the Crop page turns the photo", near(get("ashift/rotation"), -2, 0.01), get("ashift/rotation"))
  T.undo() wait(1500)
  check("and follows darktable", near(P.crop.straighten.widget.value, 0, 0.01), P.crop.straighten.widget.value)

  exposure(1.5) wait(1000)
  page("presets")
  check("Presets opens its page", P.view() == 6 and lit(S.presets))
  P.p3.preset_name.text = "Test Preset"
  P.p3.create_preset() wait(500) shot("presets")
  check("a preset from this photo is in the list, without darktable's own ones", P.p3.preset_combo.value == "Test Preset" and #P.p3.preset_combo == 1, P.p3.preset_combo.value)
  open("lake-2") page("presets")
  P.p3.apply_preset() wait(1200)
  check("it works on another photo", near(exposure(), 1.5), exposure())
  P.p3.delete_preset() wait(500)
  check("and can be deleted", P.p3.preset_combo.value ~= "Test Preset", P.p3.preset_combo.value)
end

-- Versions. This darktable writes sidecar files, as it does by default
function parts.versions()
  local first = open("lake-1")
  local V = P.p3
  local function count() return #V.list_versions(photos.open()) end
  local function on_disk(photo) local f = io.open(photo.sidecar) if f then f:close() end return f ~= nil end
  exposure(1.5) wait(1200)
  page("versions")
  check("Versions opens its page", P.view() == 7 and lit(S.versions))
  V.create_version("Warm") wait(2500)
  local warm = photos.open()
  check("a new version has its name, and starts from the current edit", warm.id ~= first.id and warm.version_name == "Warm" and near(exposure(), 1.5), warm.version_name .. " " .. exposure())
  check("the page stays open", P.view() == 7)
  exposure(0.5) wait(1200)
  V.switch_version(1) wait(2500)
  check("the first version keeps its own edit", photos.open().id == first.id and near(exposure(), 1.5), exposure())
  V.switch_version(2) wait(2500)
  check("and so does the new one", photos.open().id == warm.id and near(exposure(), 0.5), exposure())
  V.ver_name.text = "Cold" V.rename_version() wait(400)
  check("Rename", warm.version_name == "Cold", warm.version_name) shot("versions")
  V.create_version() wait(2500)
  exposure(1) wait(1200)
  V.switch_version(2) wait(2500) V.switch_version(3) wait(2500)
  local third = photos.open()
  check("a version without a name", count() == 3 and third.version_name == "" and on_disk(third), count())
  V.delete_version() wait(1500)
  check("Delete goes back to the one before", photos.open().id == warm.id and near(exposure(), 0.5) and count() == 2, count())
  check("and takes the edits of the deleted one from the disk", not on_disk(third) and on_disk(warm) and on_disk(first))
  V.switch_version(1) wait(2500)
  V.delete_version() wait(1500)
  check("the first version stays", photos.open().id == first.id and count() == 2 and near(exposure(), 1.5), count())
  open("lake-2") check("the next photo has one version", count() == 1 and P.view() == 7, count())
end

-- Upright, Guided and Constrain crop, on a house that leans
function parts.geometry()
  local turns = require "lightroom/lib/turns"
  local function values()
    local t = {}
    for i, n in ipairs({ "rotation", "lens shift (vertical)", "lens shift (horizontal)" }) do t[i] = get("ashift/" .. n) end
    return t, string.format("%.2f %.3f %.3f", table.unpack(t))
  end
  local function cropping() return dt.gui.action("iop/ashift/automatic cropping", 1, "selection", "", "") ~= -1 end
  open("house-1")
  local G, constrain
  for _, s in ipairs(P.sections) do if s.name == "geometry" then G = s end end
  for _, c in ipairs(G.controls) do if c.label == "constrain crop" then constrain = c end end
  P.set_open(G, true) wait(900)
  P.upright("full")
  local v, text = values() check("Upright Full straightens the house", math.abs(v[1]) > 1 and math.abs(v[2]) > 0.1, text)
  wait(1500) shot("upright-full")
  P.upright("level")
  v, text = values() check("Level after it only turns the photo", math.abs(v[1]) > 1 and v[2] == 0 and v[3] == 0, text)
  wait(1500)
  P.upright("vertical")
  v, text = values() check("and Vertical after that", math.abs(v[2]) > 0.1 and v[3] == 0, text)
  wait(1500)

  constrain.widget.value = true wait(1200)
  check("Constrain crop", cropping())
  local b = open("house-2") wait(1500)
  check("doesn't carry over to the next photo", not on("ashift") and not b.is_altered and not constrain.widget.value, tostring(b.is_altered))
  open("house-1") wait(600)
  check("and is still on in the first", cropping() and constrain.widget.value)
  constrain.widget.value = false wait(1200)
  check("until you switch it off", not cropping())

  dt.gui.action("iop/ashift", 1, "reset", "", 1) wait(2000)
  P.guided() wait(1500)
  T.tap("line1", 545, 253, 436, 680) wait(600)
  T.tap("line2", 1171, 297, 1220, 734) wait(600) shot("guided")
  P.guided()
  v, text = values() check("Guided straightens along the two lines you drew", math.abs(v[2]) > 0.05, text)
  wait(1500) shot("guided-done")

  open("house-3")
  dt.control.dispatch(function() turns.job(P.upright, "full") end)
  wait(150) photos.show(b) wait(6000)
  check("Upright doesn't touch the photo you go to meanwhile", photos.open().id == b.id and not on("ashift") and not b.is_altered, tostring(b.is_altered))
  P.top_controls[1].widget.value = true wait(1500)
  check("Black & white", on("monochrome"))
  local c = open("lake-3") wait(1500)
  check("doesn't carry over either", not on("monochrome") and not c.is_altered and not P.top_controls[1].widget.value)
end

-- The shapes on the Crop page. The test photos are 2400 x 1600
function parts.crop()
  local function box()
    local t = {}
    for i, n in ipairs({ "left", "top", "right", "bottom" }) do t[i] = get("crop/" .. n) end
    return t, string.format("%.3f %.3f %.3f %.3f", table.unpack(t))
  end
  local function shape(w, h) local b = box() return (b[3] - b[1]) * (w or 2400) / ((b[4] - b[2]) * (h or 1600)) end
  local function largest(name, want, w, h)     -- the shape, in the middle, and as large as it can be
    local s, b, text = shape(w, h), box()
    local middle = math.abs(b[1] + b[3] - 1) < 3e-3 and math.abs(b[2] + b[4] - 1) < 3e-3
    check(name, near(s, want, 0.01) and middle and math.max(b[3] - b[1], b[4] - b[2]) > 0.997, string.format("%.3f  %s", s, text))
  end
  local function drag(name, dx, dy)            -- the bottom right corner of the frame
    local b = box()
    local x, y = math.floor(347 + 931 * b[3]) - 9, math.floor(104 + 620 * b[4]) - 9
    T.tap(name, x, y, x + dx, y + dy) wait(1500)
  end

  local a = open("lake-1") page("crop")
  check("a photo that isn't cropped", P.view() == 5 and P.crop.aspect.value == "As Shot" and not a.is_altered, P.crop.aspect.value)
  P.crop.pick("1:1") wait(1500) largest("1:1", 1)
  P.crop.pick("16:9") wait(1500) largest("16:9 after it", 16 / 9) shot("crop-169")
  P.crop.flip() wait(1200) largest("Flip", 9 / 16) shot("crop-flip")
  P.crop.flip() wait(1200) largest("and back", 16 / 9)
  P.crop.pick("1:1") wait(1500) drag("corner", -110, -90) shot("crop-drag")
  local b, text = box()
  check("dragging a corner keeps the shape", near(shape(), 1, 0.01) and b[4] - b[2] < 0.95, string.format("%.3f  %s", shape(), text))
  P.crop.pick("Free") wait(1200) drag("free", 0, -120)
  check("and with Free it changes", shape() > 1.1, string.format("%.3f", shape()))
  P.crop.pick("2:3 (4×6)") wait(1500)
  P.show_sliders() wait(2000) shot("cropped")
  page("crop") wait(600)
  check("the page knows the shape of a cropped photo", P.crop.aspect.value == "2:3 (4×6)", P.crop.aspect.value)
  P.crop.pick("4:5 (8×10)") wait(2500) largest("another shape for it", 5 / 4)
  P.show_sliders() wait(1500)

  a = open("lake-2") page("crop")
  check("the next photo isn't cropped", P.crop.aspect.value == "As Shot" and not a.is_altered, P.crop.aspect.value)
  P.crop.pick("4:5 (8×10)") wait(1500) largest("the same shape for it", 5 / 4)
  P.crop.reset() wait(1200)
  b, text = box()
  check("Reset", b[1] + b[2] < 1e-3 and b[3] + b[4] > 1.999 and P.crop.aspect.value == "As Shot", text .. " " .. P.crop.aspect.value)
  P.crop.rotate_cw() wait(2000)
  P.crop.pick("4:5 (8×10)") wait(1500) largest("upright photo, upright shape", 4 / 5, 1600, 2400) shot("crop-upright")
  P.crop.flip() wait(1200) largest("Flip there", 5 / 4, 1600, 2400)
end

-- Buttons that open a window of darktable's, next to a slider that keeps moving. This test
-- stands still while that window is open, so the key that closes it is ordered beforehand
function parts.dialogs()
  local turns, B = require "lightroom/lib/turns", package.loaded["lightroom/bar"].bar
  local busy = true
  open("lake-1")
  turns.dispatch(function()
    while busy do dt.gui.action("iop/exposure/exposure", 1, "value", "set", math.random(-20, 20) / 10) turns.nap(60) end
  end)
  local function press(name, waits, f, ...)
    local order = io.open(dt.configuration.config_dir .. "/tap_" .. name, "w")
    order:write("keys 0x87:4000,0x1B:400,0x1B:400") order:close()        -- F24 does nothing
    local started, back = os.time()
    local args = { ... }
    turns.dispatch(function() f(table.unpack(args)) back = os.time() - started end)
    if waits then
      for _ = 1, 40 do wait(500) if back then break end end
      check(name .. " opens a window, and darktable goes on after it", back and back >= 2, back)
      wait(1500)
    else                                       -- a button: its window opens a moment later
      wait(1200) shot(name) wait(6000)
      check(name .. " doesn't hold anything up", back and back < 2, back)
    end
  end
  press("copy1", true, B.copy_parts) press("copy2", true, B.copy_parts)
  press("preferences", false, dt.gui.action, "global/preferences", 0, "", "activate", 1)
  busy = false wait(500)
  T.library() dt.gui.selection({ T.photo("lake-1") }) wait(600)
  press("copy3", false, B.copy_parts)
end

-- a copy with the edits, in another program. The program here puts a picture of a house over it
function parts.editor()
  local B, dir = package.loaded["lightroom/bar"].bar, dt.configuration.config_dir
  local function exists(path) local f = io.open(path, "rb") if f then f:close() end return f ~= nil end
  local house = dt.new_format("tiff") house.max_width, house.max_height = 600, 600
  house:write_image(T.photo("house-1"), dir .. "/house.tif", false)
  dt.preferences.write("lightroom_bar", "editor", "file", "")
  B.editor.open() wait(500) check("nothing happens without a photo", #dt.database == 7, #dt.database)
  dt.preferences.write("lightroom_bar", "editor", "file", dir:gsub("/", "\\") .. "\\Stand-in.exe")
  check("the chosen program", B.editor.program() == "Stand-in", (B.editor.program()))
  local photo = open("Söhne")
  exposure(1.5) wait(1000)
  P.p3.preset_name.text = "Import" P.press_tool("presets") wait(500) P.p3.create_preset() wait(500)
  dt.preferences.write("lightroom_basic_plus", "import_style", "string", P.p3.preset_combo.value)
  P.show_sliders() wait(500)
  local copy, file = B.editor.open()
  check("the copy is beside the original, with its name", copy and copy.filename == photo.filename:gsub("%.jpg$", "") .. "-Edit.tif", copy and copy.filename)
  check("in a stack with it", copy and copy.group_leader.id == photo.group_leader.id)
  wait(2000) check("its edits are in the picture: no preset on top", copy and not copy.is_altered)
  local f = io.open(dir .. "/opened.txt") local name = f and f:read("a") if f then f:close() end
  check("the program got the copy", name == copy.filename, name)
  T.library() dt.gui.selection({}) wait(1500) shot("before")
  wait(6000) dt.gui.selection({ copy }) wait(1500) shot("after")
  dt.gui.selection({ photo }) wait(300)
  local second, file2 = B.editor.open()
  check("a second copy gets another name", second and file2:find("%-Edit%-2%.tif$") ~= nil, file2)
  dt.gui.selection({ T.photo("lake-2") }) wait(300)
  local third, file3 = B.editor.open()
  check("with an English name the copy can be read", third and exists(file3), file3)
  third.rating = 4 third.green = true third.title = "Mine" dt.tags.attach(dt.tags.create("Collections|Trip"), third)
  local function size(path) local f = io.open(path, "rb") local n = f and f:seek("end") if f then f:close() end return n end
  local first_size = size(file3)
  dt.gui.selection({ T.photo("house-3"), third }) wait(11000) shot("by-itself")
  check("the program saved over it", size(file3) == size(dir .. "/house.tif") and first_size ~= size(file3), string.format("%s > %s, house %s", first_size, size(file3), size(dir .. "/house.tif")))
  local new = T.photo("lake-2-Edit")
  check("so darktable reads it again", new and new.id ~= third.id and #dt.database == 10, #dt.database)
  check("with its stars, label and title", new.rating == 4 and new.green and new.title == "Mine" and not new.red, new.rating)
  check("in the same album and stack", #dt.tags.find("Collections|Trip") == 1 and new.group_leader.id == T.photo("lake-2").group_leader.id)
  local chosen = {} for _, p in ipairs(dt.gui.selection()) do chosen[p.id] = true end
  check("and still selected", chosen[new.id] and chosen[T.photo("house-3").id])
  T.edit("lake-2-Edit") wait(1500) shot("in-edit")
  house:write_image(T.photo("house-3"), file3, true) wait(7000)
  check("open in Edit, it waits", T.photo("lake-2-Edit").id == new.id)
  T.library() wait(7000) check("until Edit is closed", T.photo("lake-2-Edit").id ~= new.id) shot("second-save")
  dt.gui.selection({ photo }) wait(300) B.hdr() wait(1000)
  check("HDR merge asks for several photos", #dt.database == 10, #dt.database)
end

-- the arrow that shows up under the mouse: on a slider's name, and at the end of a section's
function parts.reset()
  open("lake-1")
  local c, by_name = {}, {}
  for _, s in ipairs(P.sections) do by_name[s.name] = s for _, one in ipairs(s.controls) do c[s.name .. " " .. one.label] = one end end
  local function value(name) return c[name].widget.value end
  local function set(name, v) c[name].widget.value = v wait(700) end
  for _, name in ipairs({ "light", "color" }) do if not by_name[name].open then P.set_open(by_name[name], true) end end
  wait(900) check("Curve is folded", not by_name.curve.open)
  set("light exposure", 1.2) set("light contrast", 30) set("color tint", 40) set("color vibrance", 30) shot("edited")
  local function hover(name, x, y) T.tap(name, "hover", x, y) wait(500) shot(name) T.tap(name .. "-back", "back") wait(300) end
  hover("on-name", 1341, 312) T.tap("name", "on", 1341, 312) wait(1200)
  check("a click on a slider's name sets it back", near(value("light exposure"), 0) and near(exposure(), 0, 0.01), exposure())
  check("and only that one", near(value("light contrast"), 30, 0.1) and near(value("color tint"), 40, 0.1), value("light contrast"))
  T.tap("drag", "pull", 1480, 325, 80) wait(1200) check("the slider itself still works", value("light exposure") > 0.3, value("light exposure"))
  hover("on-heading", 1500, 283) check("the section stays open", by_name.light.open)
  hover("on-icon", 1634, 283) T.tap("icon", "on", 1634, 283) wait(1500) shot("light-reset")
  check("the arrow beside Light sets all of it back", near(value("light exposure"), 0) and near(value("light contrast"), 0) and near(get("colorbalancergb/contrast"), 0), value("light contrast"))
  check("and doesn't fold it, or touch Color", by_name.light.open and near(value("color tint"), 40, 0.1) and near(value("color vibrance"), 30, 0.1), value("color tint"))
  local steps = 0
  repeat T.undo() wait(900) steps = steps + 1 until near(value("light contrast"), 30, 0.1) or steps == 6
  check("undo brings it back", near(value("light contrast"), 30, 0.1), steps .. " steps") check("in one step", steps == 1, steps)

  local colors, start, other = { ["colorequal/saturation/red"] = 40, ["colorequal/hue/blue"] = 20, ["colorbalancergb/lift/chroma"] = 0.1 }, {}, 0
  act("iop/colorequal", "enable", "on") wait(600)
  for path, v in pairs(colors) do start[path] = get(path) dt.gui.action("iop/" .. path, 1, "value", "set", v) end
  wait(1500) for path in pairs(colors) do if not near(get(path), start[path]) then other = other + 1 end end
  check("colors of the mixer and grading are changed", other == 3, other)
  P.resets.section(by_name.color) wait(1500) shot("color-reset")
  for path in pairs(colors) do check("Color takes the mixer and grading along: " .. path, near(get(path), start[path], 0.01), start[path] .. " > " .. get(path)) end
  check("its own sliders too", near(value("color vibrance"), 0) and near(value("color tint"), 0, 0.6), value("color tint"))
  check("the white balance is As Shot again", P.wb_combo.value == "As Shot", P.wb_combo.value)
  check("and leaves Light alone", near(value("light contrast"), 30, 0.1), value("light contrast"))

  act("iop/ashift/rotation", "value", "set", 3) wait(900)
  P.resets.section(by_name.geometry) wait(1200) check("Geometry", near(get("ashift/rotation"), 0) and not on("ashift"), get("ashift/rotation"))
  act("iop/tonecurve", "enable", "on", 1) wait(900) P.resets.section(by_name.light) wait(1200) check("a curve drawn in the graph goes with Light", not on("tonecurve"))

  page("crop") P.crop.straighten.widget.value = 4 wait(1200) local turned = get("ashift/rotation")
  P.resets.slider(P.crop.straighten) wait(1200) check("Straighten has it too", not near(turned, 0) and near(get("ashift/rotation"), 0, 0.01), turned) shot("crop")
  P.show_sliders() wait(600) page("masking") P.new_mask(P.mask.draw, "ellipse") wait(900) T.tap("oval", 700, 400) wait(1500)
  P.mask.controls[1].widget.value = 2 P.mask.amount.widget.value = 50 wait(1200) shot("mask")
  P.resets.slider(P.mask.controls[1]) P.resets.slider(P.mask.amount) wait(1200)
  check("and a mask's sliders", near(P.mask.controls[1].widget.value, 0) and near(P.mask.amount.widget.value, 100), P.mask.amount.widget.value)
end

-- the eye beside the arrow: the photo without one section's edits
local eye_later
function parts.eye()
  if T.start == 2 then return eye_later() end
  local photo = open("lake-1")
  local c, by_name = {}, {}
  for _, s in ipairs(P.sections) do by_name[s.name] = s for _, one in ipairs(s.controls) do c[s.name .. " " .. one.label] = one end end
  local function value(name) return c[name].widget.value end
  local function set(name, v) c[name].widget.value = v wait(700) end
  local function crossed(name) return by_name[name].eye.name == "lr_eye_off" end
  local function press(name) P.eye.press(by_name[name]) wait(1300) end
  for _, name in ipairs({ "light", "color" }) do if not by_name[name].open then P.set_open(by_name[name], true) end end
  wait(900) press("light") check("no edits, nothing to hide", not crossed("light"))
  set("light exposure", 1.5) set("light highlights", -40) dt.gui.action("iop/contrastntexture/medium details", 1, "value", "set", 0.1) set("color tint", 40) set("color vibrance", 30)
  local function raw(path) return get(path) end
  local graph = { "exposure/exposure", "contrastntexture/highlights", "contrastntexture/medium details", "temperature/temperature", "temperature/tint", "colorbalancergb/global vibrance" }
  local function all() local t = {} for i, path in ipairs(graph) do t[i] = raw(path) end return t end
  act("iop/tonecurve", "enable", "on") dt.gui.action("iop/colorequal/hue/blue", 1, "value", "set", 20) wait(1200)
  local before = all() shot("edited")
  T.tap("hover", "hover", 1500, 283) wait(500) shot("on-heading") T.tap("hover-back", "back") wait(300)
  T.tap("light", "on", 1607, 283) wait(1500) shot("light-off")
  check("the eye hides Light", crossed("light") and near(raw("exposure/exposure"), 0, 0.01) and near(raw("contrastntexture/highlights"), 0) and not on("tonecurve"), raw("exposure/exposure"))
  check("and nothing else", near(raw("contrastntexture/medium details"), before[3]) and near(raw("temperature/tint"), before[5]) and on("colorbalancergb"))
  press("color") shot("both-off")
  check("Color too, with the mixer", crossed("color") and near(value("color tint"), 0, 0.6) and not on("colorbalancergb") and not on("colorequal"), value("color tint"))
  open("lake-2") check("the next photo isn't touched", not crossed("light") and not crossed("color"))
  open("lake-1") wait(900) check("back again: still off", crossed("light") and crossed("color"))
  press("light") press("color") shot("both-on")
  local after, same = all(), true
  for i, v in ipairs(before) do local ok = near(v, after[i], 1e-3 * math.max(1, math.abs(v))) same = same and ok if not ok then T.log("different", graph[i], v, after[i]) end end
  check("every value is back", same and on("tonecurve") and on("colorequal") and not crossed("light") and not crossed("color"))
  check("the sliders show them", near(value("light exposure"), 1.5, 0.01) and near(value("light highlights"), -40, 0.6) and near(value("color vibrance"), 30, 0.6), value("light highlights"))

  press("light") T.undo() wait(1500)
  check("undo: on again", near(raw("exposure/exposure"), before[1], 0.01) and not crossed("light"), raw("exposure/exposure"))
  T.undo(true) wait(1500) check("redo: off again", near(raw("exposure/exposure"), 0, 0.01) and crossed("light"), raw("exposure/exposure"))
  set("light shadows", 25) wait(900)
  check("moving one of its sliders brings the section back", not crossed("light") and near(raw("exposure/exposure"), before[1], 0.01) and near(raw("contrastntexture/shadows"), 0.25, 0.01), raw("exposure/exposure"))
  press("light") P.resets.section(by_name.light) wait(1500)
  check("reset while it's off: no edits, and nothing comes back", not crossed("light") and near(raw("exposure/exposure"), 0, 0.01) and near(raw("contrastntexture/shadows"), 0), raw("contrastntexture/shadows"))
  press("light") check("nothing to hide then", not crossed("light") and near(raw("exposure/exposure"), 0, 0.01))
  press("effects") check("Effects", crossed("effects") and near(raw("contrastntexture/medium details"), 0))
  T.library() wait(900)
  return "AGAIN"
end

-- after a restart: what was off can come back
function eye_later()
  open("lake-1") wait(900)
  local effects
  for _, s in ipairs(P.sections) do if s.name == "effects" then effects = s end end
  check("after a restart the eye is still crossed", effects.eye.name == "lr_eye_off" and near(get("contrastntexture/medium details"), 0), effects.eye.name) shot("restarted")
  P.eye.press(effects) wait(1500)
  check("and brings the edits back", effects.eye.name == "lr_eye" and near(get("contrastntexture/medium details"), 0.1, 0.01), get("contrastntexture/medium details"))
end

-- Paste: each photo keeps its own crop
function parts.paste()
  local B = package.loaded["lightroom/bar"].bar
  local function left(v) return dt.gui.action("iop/crop/left", 1, "value", "set", v or "") end
  local function turned(v) return dt.gui.action("iop/ashift/rotation", 1, "value", "set", v or "") end
  local function state() return string.format("exposure %.2f, crop %s %.2f, turned %s %.1f", exposure(), on("crop"), left(), on("ashift"), turned()) end
  local function pasted() B.paste() wait(1500) end
  local from = open("lake-1") exposure(1.5) left(0.3) turned(4) wait(1800) shot("source")
  check("the first photo is cropped and straightened", near(left(), 0.3, 0.01) and near(turned(), 4, 0.01) and on("crop") and on("ashift"), state())
  local own = open("lake-3") left(0.1) exposure(-1) wait(1800)
  local plain, other = T.photo("lake-2"), T.photo("house-1")
  open("house-2") left(0.2) wait(1500)
  T.library()
  dt.gui.selection({ from }) wait(500) B.copy() wait(500)
  dt.gui.selection({ plain, own, from }) wait(500) shot("before") pasted() shot("pasted")
  check("the selection stays", #dt.gui.selection() == 3, #dt.gui.selection())
  open("lake-2") check("a photo without a crop gets the edits and no crop", near(exposure(), 1.5) and not on("crop") and not on("ashift"), state()) shot("no-crop")
  open("lake-3") check("a cropped one keeps its own", near(exposure(), 1.5) and on("crop") and near(left(), 0.1, 0.01) and not on("ashift"), state()) shot("own-crop")
  open("lake-1") check("the first one is as it was", near(exposure(), 1.5) and near(left(), 0.3, 0.01) and near(turned(), 4, 0.01), state())

  open("house-2") pasted() check("the same in Edit", near(exposure(), 1.5) and on("crop") and near(left(), 0.2, 0.01) and not on("ashift"), state()) shot("in-edit")
  local steps = 0
  repeat T.undo() wait(900) steps = steps + 1 until near(exposure(), 0) or steps == 8
  check("undo", near(exposure(), 0) and near(left(), 0.2, 0.01) and not on("ashift"), steps .. " steps: " .. state())

  -- three photos without a crop: one step for all of them
  T.library() dt.gui.selection({ from }) wait(500) B.copy() wait(500)
  local three = { T.photo("house-1"), T.photo("house-3"), from }
  local function framed(p)
    local last, value = -1, "0"
    for step in (require("lightroom/lib/style_file").read(p) or ""):gmatch("<plugin>.-</plugin>") do
      local n = tonumber(step:match("<num>(%d+)")) or 0
      if step:find("<operation>crop</operation>", 1, true) and n > last then last, value = n, step:match("<enabled>(%d)") end
    end
    return value == "1"
  end
  dt.gui.selection(three) wait(500) pasted() wait(1500)
  check("several at once", three[1].is_altered and three[2].is_altered and not framed(three[1]) and not framed(three[2]) and framed(from))
  check("the same photos are selected", #dt.gui.selection() == 3, #dt.gui.selection()) shot("several")
  local back = 0
  repeat T.undo() wait(900) back = back + 1 until not (three[1].is_altered or three[2].is_altered) or back == 6
  check("undo in the Library", back == 2 and framed(from), back .. " steps")

  T.library() dt.gui.selection({ other }) wait(500) B.copied(nil) B.paste() wait(4000)
  open("house-1") check("chosen with Copy..., the crop is pasted", near(exposure(), 1.5) and near(left(), 0.3, 0.01) and near(turned(), 4, 0.01), state())
  T.library() dt.gui.selection({ T.photo("lake-2"), T.photo("house-3") }) wait(500)
  local first = dt.gui.action_images[1]
  B.copy() wait(500) check("copied from one of two, both stay selected", #dt.gui.selection() == 2, first.filename)
  local styles = 0 for _, s in ipairs(dt.styles) do if s.name:find("lightroom") then styles = styles + 1 end end
  check("no style is left over", styles == 0, styles)
end

-- Info and Keywords
function parts.info()
  local a, b = T.photo("lake-1"), T.photo("lake-2")
  b.title = "Second"
  open("lake-1") page("info") shot("info")
  local I = P.info
  local title, caption, rights = I.fields[1], I.fields[2], I.fields[3]
  check("Info opens its page", P.view() == 9 and lit(S.info) and I.details.label:find("lake-1.jpg", 1, true), I.details.label)
  title.entry.text = "First" wait(1700)
  check("a title is saved while you look at it", a.title == "First", a.title)
  caption.entry.text = "Sun over the lake" rights.entry.text = "me"      -- and straight to the next photo
  T.edit("lake-2") wait(1500)
  check("what was just typed goes to the photo it was typed for", a.description == "Sun over the lake" and a.rights == "me" and b.description == "" and b.rights == "", a.description .. " | " .. b.description)
  check("the next photo shows its own", lit(S.info) and title.entry.text == "Second" and caption.entry.text == "" and I.details.label:find("lake-2.jpg", 1, true), title.entry.text)
  title.entry.text = "" wait(1700) check("an emptied title is gone", b.title == "", b.title)
  T.edit("lake-1") wait(1500) check("back again", title.entry.text == "First" and caption.entry.text == "Sun over the lake" and a.title == "First", title.entry.text)
  title.entry.text = "Third" P.show_sliders() wait(300) check("closing the page saves too", a.title == "Third" and P.view() == 2, a.title)

  local function keywords() return table.concat(I.list(), ", ") end
  local function shown() local t = {} for _, r in ipairs(I.rows) do if r.keyword then t[#t + 1] = r.keyword end end return table.concat(t, ", ") end
  dt.tags.attach(dt.tags.create("Collections|Trip"), a) dt.tags.attach(dt.tags.create("Flags|Picked"), a)
  page("keywords") check("Keywords opens its page, without albums and flags", P.view() == 10 and lit(S.keywords) and keywords() == "", keywords())
  I.new_keywords.text = "sea, sky ,, places|lake*" I.add() wait(500) shot("keywords")
  check("several keywords at once", keywords() == "places|lake, sea, sky" and shown() == keywords() and I.new_keywords.text == "", keywords())
  T.edit("lake-2") wait(1500) check("the next photo has none", shown() == "", shown())
  I.new_keywords.text = "sky" I.add() wait(400) check("the same keyword for another photo", shown() == "sky" and #dt.tags.find("sky") == 2, shown())
  T.edit("lake-1") wait(1500) check("the first one has its own", shown() == "places|lake, sea, sky", shown())
  local x, y = dt.preferences.read("probe", "row_x", "string"), dt.preferences.read("probe", "row_y", "string")
  if x ~= "" then T.tap("row", "on", tonumber(x), tonumber(y)) wait(900) check("a click takes one off", shown() == "places|lake, sky", shown()) end
  P.show_sliders()
end

-- What is in a preset, and what it does to other photos
function parts.presets()
  local function style(name) for _, s in ipairs(dt.styles) do if s.name == name then return s end end end
  local function copies(path)                -- how many copies of a module: a new value shows in one of them only
    local n, first = 1, dt.gui.action(path, 1, "value", "set", "")
    for i = 2, 4 do local v = dt.gui.action(path, i, "value", "set", "") if not near(v, first) then n = n + 1 end end
    return n
  end
  local function contrast(v) return dt.gui.action("iop/colorbalancergb/contrast", 1, "value", "set", v or "") end
  local a = open("lake-1")
  exposure(0.5) wait(700) contrast(0.3) wait(700) exposure(1) wait(700)
  get("crop/left") dt.gui.action("iop/crop/left", 1, "value", "set", 0.2) wait(700)
  dt.gui.action("iop/colorbalancergb", 1, "instance", "duplicate", 1) wait(1500)
  exposure(1.5) wait(1200)
  page("presets")
  P.p3.preset_name.text = "Sun & sea" P.p3.create_preset() wait(800) shot("presets")
  local s, names = style("Sun & sea"), {}
  for i = 1, s and #s or 0 do names[#names + 1] = s[i].name end
  table.sort(names)
  check("a preset has each module once, without crop and copies", #names == 2 and names[1]:find("^colorbalancergb") and names[2]:find("^exposure"), table.concat(names, ", "))
  check("it is in the list", P.p3.preset_combo.value == "Sun & sea" and #P.p3.preset_combo == 1, P.p3.preset_combo.value)
  check("the photo it comes from stays as it is", near(exposure(), 1.5) and near(get("crop/left"), 0.2), exposure())

  local b = open("lake-2") page("presets")
  P.p3.apply_preset() wait(1800)
  check("another photo gets the edits", near(exposure(), 1.5) and near(contrast(), 0.3), exposure() .. " " .. contrast())
  check("once", copies("iop/exposure/exposure") == 1 and copies("iop/colorbalancergb/contrast") == 1)
  check("and no crop", near(get("crop/left"), 0), get("crop/left"))

  -- new photos: a plain one, and one that comes with edits
  P.p3.import_combo.selected = 2 wait(600)
  check("a preset for new photos", dt.preferences.read("lightroom_basic_plus", "import_style", "string") == "Sun & sea")
  open("lake-3") exposure(-1) wait(1500) T.library() wait(1500)
  local from = T.photo("lake-3")
  local function copy(x, y)
    local f = io.open(x, "rb") local data = f and f:read("a") if f then f:close() end
    if data then f = io.open(y, "wb") f:write(data) f:close() end
    return data ~= nil
  end
  local file = from.path .. "/" .. from.filename
  local new = from.path .. "/../new"
  dt.control.execute('mkdir "' .. (new:gsub("/", "\\")) .. '"')
  copy(file, new .. "/plain.png") copy(file, new .. "/edited.png")
  check("(the photo has a file with its edits)", copy(from.sidecar, new .. "/edited.png.xmp"), from.sidecar)
  dt.database.import(new) wait(6000)
  local plain, edited = T.photo("plain.png"), T.photo("edited.png")
  check("both are in the library", plain and edited)
  open("edited.png")
  check("a new photo with edits keeps them", near(exposure(), -1), exposure())
  open("plain.png")
  check("a new one without edits gets the preset", near(exposure(), 1.5) and near(contrast(), 0.3), exposure() .. " " .. contrast())
  page("presets") P.p3.preset_combo.selected = 1 P.p3.delete_preset() wait(600)
  check("deleted, it isn't used for new photos either", dt.preferences.read("lightroom_basic_plus", "import_style", "string") == "" and P.p3.import_combo.value == "(none)")
  open("house-1") page("presets")
  P.p3.preset_name.text = "Nothing" P.p3.create_preset() wait(600)
  check("no edits, no preset", style("Nothing") == nil)
end

T.run(parts)
