-- basic+ must show in darkroom only, also after a script manager restart.
--   PROBE=basic_plus PROBE_FILE=probe_basic_plus_view.lua \
--   PROBE_RC='plugins/lighttable/lightroom_basic_plus_visible=FALSE' tests/run-panel-probe.sh <folder> <raw>
local dt = require "darktable"
local sd = require "lightroom/basic_plus"
local out = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
local function log(...)
  local s = {}
  for _, v in ipairs({ ... }) do s[#s + 1] = tostring(v) end
  out:write(table.concat(s, "\t"), "\n") out:flush()
end
dt.control.dispatch(function()
  local ok, err = pcall(function()
    dt.control.sleep(4000)
    local lib = dt.gui.libs["lightroom_basic_plus"]
    dt.gui.current_view(dt.gui.views.lighttable) dt.control.sleep(2000)
    log("lighttable", lib.visible, "expect false")
    sd.restart() dt.control.sleep(500)
    log("lighttable after restart", lib.visible, "expect false")
    dt.gui.selection({ dt.database[1] })
    dt.gui.views.darkroom.display_image(dt.database[1])
    dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(5000)
    log(dt.gui.current_view().id, lib.visible, "expect true", tostring(lib.container))
    sd.restart() dt.control.sleep(500)
    log("darkroom after restart", lib.visible, "expect true")
    -- black & white: the switch, then the shortcut action
    local bw
    for _, c in ipairs(sd.panel.sections[1].controls) do if c.module == "monochrome" then bw = c.widget end end
    local function on() return dt.gui.action("iop/monochrome", "enable", "", "") == 1 end
    log("b&w start", on(), bw.value, "expect false false")
    bw.value = true dt.control.sleep(1500)
    log("b&w switch", on(), bw.value, "expect true true")
    -- what the V key runs. The key press itself needs a person: Lua can't trigger
    -- Lua shortcuts, and posted key messages don't reach darktable's window
    sd.panel.toggle_bw() dt.control.sleep(2500)
    log("b&w off", on(), bw.value, "expect false false")
    sd.panel.toggle_bw() dt.control.sleep(2500)
    log("b&w on", on(), bw.value, "expect true true")
  end)
  if not ok then log("ERROR", err) end
  log("DONE")
end)
