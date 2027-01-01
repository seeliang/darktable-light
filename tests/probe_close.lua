-- darktable is closed with the X of its window, at different moments and in different places.
-- Each time it has to end by itself (bench.sh looks at its exit code), and to keep the settings and
-- the last edit. A plugin that talks to the window at that moment can prevent all of that:
-- lua/lightroom/lib/turns.lua, at its end
local dt = require "darktable"
local T = require "lightroom/lib/probe_tools"
local wait, check = T.wait, T.check

local function library(ms) return "the Library, " .. ms / 1000 .. " s after the start", function() wait(ms) end end
local function plugin(name) return package.loaded["lightroom/" .. name] end
local function open_edit(name) dt.gui.selection({ T.photo(name) }) dt.gui.current_view(dt.gui.views.darkroom) end
local function exposure(v) return dt.gui.action("iop/exposure/exposure", 1, "value", "set", v) end

-- while a mask waits for its shape, the Edit panel looks for it again and again
local function new_mask(photo)
  return "Edit, with a new mask on " .. photo, function()
    wait(1000) open_edit(photo) wait(3500)
    local panel = plugin("basic_plus").panel
    exposure(1)
    for _, t in ipairs(panel.tools) do if t.name == "masking" then panel.press_tool(t) end end
    wait(700) panel.mask.draw("ellipse") wait(700)
  end, photo
end

-- the worst case: jobs that hardly ever leave the window alone
local function busy(photo)
  return "Edit, while three jobs keep asking the window about " .. photo, function()
    wait(1000) open_edit(photo) wait(3500)
    local turns = plugin("lib/turns")
    for _ = 1, 3 do turns.dispatch(function() while true do exposure("") turns.nap(1) end end) end
    exposure(1) wait(300)
  end, photo
end

-- where, what to do before, the photo that got an edit
local CLOSINGS = {
  { library(0) }, { library(500) }, { library(1500) }, { library(2500) }, { library(3500) }, { library(5200) },
  -- darktable's own way: from one large photo the first click on the X goes back to the grid
  { "Detail", function() wait(2000) T.act("views/lighttable/preview", "", "on") wait(1500) return "CLOSE 2" end },
  { "Edit, while the photo loads", function() wait(1500) open_edit("lake-1") wait(700) end },
  { "Edit", function() wait(1000) open_edit("lake-1") wait(4000) end },
  { new_mask("lake-1") }, { busy("lake-3") }, { busy("house-2") }, { busy("house-3") },
  { "Edit, right after a slider moved", function() wait(1000) open_edit("lake-2") wait(3500) exposure(1) wait(100) end, "lake-2" },
  { "Edit, while Auto measures the photo", function()
    wait(1000) open_edit("house-1") wait(3500) plugin("lib/turns").dispatch(plugin("basic_plus").panel.auto) wait(600)
  end, "house-1" },
  { "all darktable panels", function() wait(2000) plugin("layout").toggle() wait(1000) end },
  { "a press on the stars", function()
    wait(2000) dt.gui.selection({ T.photo("house-1") }) wait(300) plugin("lib/turns").alone(T.act, "views/thumbtable/rating", "three")
  end },
}

local function closing()
  local before = CLOSINGS[T.start - 1]
  if before then
    local kept = dt.preferences.read("probe", "closed", "integer")
    check("closed in " .. before[1] .. ": its settings are kept", kept == T.start - 1, kept)
    -- the library is new at each start, but darktable has written the edits beside the photo
    if before[3] then check("... and the edit of " .. before[3], T.photo(before[3]).is_altered) end
  end
  local now = CLOSINGS[T.start]
  if not now then return end
  if now[3] and T.photo(now[3]).is_altered then check("no edit of " .. now[3] .. " yet", false) end
  dt.preferences.write("probe", "closed", "integer", T.start)
  return now[2]() or "CLOSE"
end

dt.preferences.register("probe", "closed", "integer", "probe closed", "", 0, 0, 99)
T.run({ close = closing }, 0)
