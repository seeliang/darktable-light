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
local function check(name, got, want)
  log(got == want and "PASS" or "FAIL", name, got == want and "" or tostring(got) .. " instead of " .. tostring(want))
end
dt.control.dispatch(function()
  local ok, err = pcall(function()
    dt.control.sleep(4000)
    log("BEGAN")
    local lib = dt.gui.libs["lightroom_basic_plus"]
    dt.gui.current_view(dt.gui.views.lighttable) dt.control.sleep(2000)
    check("not in the Library", lib.visible, false)
    sd.restart() dt.control.sleep(500)
    check("not after a restart of the plugin", lib.visible, false)
    dt.gui.selection({ dt.database[1] })
    dt.gui.views.darkroom.display_image(dt.database[1])
    dt.gui.current_view(dt.gui.views.darkroom) dt.control.sleep(5000)
    check("in Edit", dt.gui.current_view().id .. " " .. tostring(lib.visible), "darkroom true")
    sd.restart() dt.control.sleep(500)
    check("also after a restart", lib.visible, true)
    -- black & white: the switch, then the shortcut action
    local bw
    for _, c in ipairs(sd.panel.top_controls) do if c.module == "monochrome" then bw = c.widget end end
    local function both(want, name)
      check(name, tostring(dt.gui.action("iop/monochrome", "enable", "", "") == 1) .. " " .. tostring(bw.value), want .. " " .. want)
    end
    both("false", "black & white is off")
    bw.value = true dt.control.sleep(1500)
    both("true", "the switch turns it on")
    -- what the V key runs. The key press itself needs a person: Lua can't trigger
    -- Lua shortcuts, and posted key messages don't reach darktable's window
    sd.panel.toggle_bw() dt.control.sleep(2500)
    both("false", "the key V turns it off")
    sd.panel.toggle_bw() dt.control.sleep(2500)
    both("true", "and on")
  end)
  if not ok then log("ERROR", err) end
  log("DONE")
end)
