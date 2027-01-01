-- What somebody has after install.cmd, run by tests/run-install-test.sh: once after
-- installing, and once more with the settings that darktable itself wrote when it closed
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, shot, wait = T.check, T.shot, T.wait
local function lightroom() return not dt.gui.panel_visible("DT_UI_PANEL_TOP") and dt.gui.panel_visible("DT_UI_PANEL_CENTER_BOTTOM") end

local function start()
  local missing = {}
  for _, name in ipairs({ "bar", "basic_plus", "collections", "deleted", "guard", "layout" }) do
    local p = package.loaded["lightroom/" .. name]
    if type(p) ~= "table" or not p.alive then missing[#missing + 1] = name end
  end
  check("start " .. T.start .. ": all plugins run", #missing == 0, table.concat(missing, " "))
  check("Lightroom's window in the Library", lightroom()) shot("library-" .. T.start)
  local theme = T.setting("ui_last/theme", "string")
  check("Lightroom's dark colors", theme == "darktable-elegant-darker", theme)
  dt.gui.selection({ dt.collection[1] }) wait(500)
  T.tap("d", "key", "0x44", 1) wait(1200) check("the key D: Detail", T.ask("views/lighttable/preview") == 1)
  T.tap("g", "key", "0x47", 1) wait(1200) check("the key G: grid", T.ask("views/lighttable/preview") == 0)
  T.tap("e", "key", "0x45", 1) wait(3000) check("the key E: Edit", dt.gui.current_view().id == "darkroom")
  check("Lightroom's window in Edit", lightroom()) shot("edit-" .. T.start)
  if T.start == 1 then T.library() return "AGAIN" end
end

T.run({ [""] = start })
