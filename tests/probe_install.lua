-- What somebody has after install.cmd, run by tests/run-install-test.sh: once after
-- installing, and once more with the settings that darktable itself wrote when it closed
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local check, shot, wait = T.check, T.shot, T.wait

local function start()
  local missing = {}
  for _, name in ipairs({ "basic_plus", "collections", "deleted", "layout" }) do
    if not pcall(function() return dt.gui.libs["lightroom_" .. name].visible end) then missing[#missing + 1] = name end
  end
  check("start " .. T.start .. ": all plugins run", #missing == 0, table.concat(missing, " ")) shot("library-" .. T.start)
  dt.gui.selection({ dt.collection[1] }) wait(500)
  T.tap("d", "key", "0x44", 1) wait(1200) check("the key D: one large photo", T.ask("views/lighttable/preview") == 1)
  T.tap("d2", "key", "0x44", 1) wait(1200) check("D again: the grid", T.ask("views/lighttable/preview") == 0)
  T.tap("e", "key", "0x45", 1) wait(3000) check("the key E: Edit", dt.gui.current_view().id == "darkroom") shot("edit-" .. T.start)
  if T.start == 1 then T.library() return "AGAIN" end
end

T.run({ [""] = start })
