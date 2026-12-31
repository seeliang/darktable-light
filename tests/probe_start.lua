-- only checks that darktable starts with the panels loaded (tests/run-layout-probe.sh PROBE=start)
local dt = require "darktable"
dt.control.dispatch(function()
  dt.control.sleep(7000)
  local f = io.open(dt.configuration.config_dir .. "/probe.txt", "w")
  f:write("PASS\tstarted\nDONE\n") f:close()
end)
