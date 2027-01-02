-- The pages of the icon strip for steps 2 and 3 of docs/lightroom-roadmap.md, run by tests/run.sh
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local photos = require "lightroom/lib/photos"
local check, shot, wait, act, ask = T.check, T.shot, T.wait, T.act, T.ask
local function near(a, b, tolerance) return a == a and b == b and math.abs(a - b) < (tolerance or 1e-3) end
local function get(path) return dt.gui.action("iop/" .. path, 1, "value", "set", "") end
local function exposure(v) return dt.gui.action("iop/exposure/exposure", 1, "value", "set", v or "") end
local function lit(i) return i.name:match("_on$") ~= nil end

local P, S                     -- the Edit panel and its icons
local function open(photo)
  P = package.loaded["lightroom/basic_plus"].panel
  S = P.strip
  local p = T.edit(photo) wait(1200)
  return p
end
local function page(name)
  P.press_tool(name) wait(900)
end

local parts = {}

-- Favorites and Presets
function parts.pages()
  open("lake-1")
  page("favorites") shot("favorites")
  check("Favorites opens its page", P.view() == 8 and lit(S.favorites))
  local fav, shown = {}, {}
  for _, c in ipairs(P.p3.fav_controls) do fav[c.label] = c if c.widget.visible then shown[#shown + 1] = c.label end end
  check("with seven sliders at first", #shown == 7, table.concat(shown, ", "))
  local before = exposure()
  fav.exposure.widget.value = 1 wait(1500)
  check("a slider there changes the photo", near(exposure(), before + 1, 0.02), before .. " " .. exposure())
  exposure(before + 2) wait(2000)
  check("and follows darktable", near(fav.exposure.widget.value, 2, 0.02), fav.exposure.widget.value)
  P.p3.toggle_fav("clarity") wait(300)
  local saved = dt.preferences.read("lightroom_basic_plus", "favorites", "string")
  check("another slider can be added", fav.clarity.widget.visible and saved:find("clarity", 1, true), saved)
  P.p3.toggle_fav("clarity") wait(300)
  check("and removed", not fav.clarity.widget.visible)
  open("lake-2") page("favorites")
  check("the next photo shows its own values", near(fav.exposure.widget.value, 0, 0.02) and near(exposure(), before), fav.exposure.widget.value)

  open("lake-1")
  page("crop")
  P.crop.straighten.widget.value = 2 wait(1500)
  check("Straighten on the Crop page turns the photo", near(get("ashift/rotation"), -2, 0.01), get("ashift/rotation"))
  act("views/darkroom/undo") wait(1500)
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

T.run(parts)
