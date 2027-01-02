-- What the tests need inside darktable (tests/win/bench.sh copies it next to the plugins)
local dt = require "darktable"
local dir = dt.configuration.config_dir
local out = io.open(dir .. "/probe.txt", "w")
local M = { dir = dir, wait = dt.control.sleep }
local began = os.time()
function M.seconds() return os.time() - began end
M.start = tonumber(io.open(dir .. "/start.txt"):read("a"))     -- 1, or 2 after a restart

function M.log(...)
  local s = {}
  for _, v in ipairs({ ... }) do s[#s + 1] = tostring(v) end
  out:write(table.concat(s, "\t"), "\n") out:flush()
end
function M.check(name, ok, info) M.log(ok and "PASS" or "FAIL", name, info == nil and "" or info) end

local function ask(what, name, text)             -- bench.sh does it and answers with a file
  local done = { shot = "done_", tap = "tapped_" }
  local f = io.open(dir .. "/" .. what .. "_" .. name .. ".tmp", "w") f:write(text) f:close()
  os.rename(dir .. "/" .. what .. "_" .. name .. ".tmp", dir .. "/" .. what .. "_" .. name)
  for _ = 1, 40 do
    M.wait(250)
    local g = io.open(dir .. "/" .. done[what] .. name)
    if g then g:close() return end
  end
end
function M.shot(name) ask("shot", name, "") end
function M.tap(name, ...) ask("tap", name, table.concat({ ... }, " ")) end      -- x y, x y x2 y2, or key CODE N

function M.act(path, element, effect) return dt.gui.action(path, 0, element or "", effect or "", 1) end
function M.ask(path, element) return dt.gui.action(path, 0, element or "", "", "") end
-- undo lets the window handle other events before it's done, so nothing else may run (turns.lua)
function M.undo(redo)
  local view = dt.gui.current_view().id
  require("lightroom/lib/turns").alone(function() M.act("views/" .. view .. (redo and "/redo" or "/undo")) end)
end
function M.setting(key, type) return dt.preferences.read("darktable", key, type or "bool") end
function M.photo(name) for _, i in ipairs(dt.database) do if i.filename:find(name, 1, true) then return i end end end
function M.edit(name)                            -- opens a photo in Edit
  local p = M.photo(name)
  dt.gui.selection({ p })
  if dt.gui.current_view().id ~= "darkroom" then dt.gui.current_view(dt.gui.views.darkroom) M.wait(2500) end
  if dt.gui.views.darkroom.display_image() ~= p then dt.gui.views.darkroom.display_image(p) M.wait(2500) end
  return p
end
function M.library() dt.gui.current_view(dt.gui.views.lighttable) M.wait(1500) end

function M.run(parts, start_ms)                  -- the part named in PART, once the plugins have started
  for _, name in ipairs({ "part", "broken", "star_x", "star_y" }) do dt.preferences.register("probe", name, "string", "probe " .. name, "", "") end
  local part = dt.preferences.read("probe", "part", "string")
  dt.control.dispatch(function()
    M.wait(start_ms or 6500)
    local ok, err = xpcall(parts[part] or function() error("no such part: " .. part) end, debug.traceback)
    if not ok then M.log("FAIL", "error", err) end
    if ok and err and err:find("^CLOSE") then    -- the same, but bench.sh closes the window
      M.log(err)
    elseif ok and err == "AGAIN" then            -- the part wants to go on after a restart
      M.log("AGAIN")
      dt.gui.action("global/quit", 0, "", "", 1)
    else
      M.log("DONE")
    end
  end)
end

return M
