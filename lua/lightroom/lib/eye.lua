--[[
  eye: shows the photo without one section's edits, and brings them back.

  A darktable module that only one section uses is switched off and on. Others, such as Exposure and
  the white balance, have to stay on: their values are noted, set to neutral, and put back.

  What was noted is kept in darktable's settings, for each photo, until the section is on again. So
  a section can also be switched on again after another photo or a restart.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"
local icon = require "lightroom/lib/icon"

local MODULE = "lightroom_basic_plus"
local PLACES = 200                             -- sections that can be off, over all photos
local LONGEST = 1000                           -- darktable cuts a longer line of its settings
local STAYS = {}                               -- a photo can't be without these
for name in ("exposure temperature agx filmicrgb sigmoid basecurve"):gmatch("%a+") do STAYS[name] = true end

local function near(a, b) return math.abs(a - b) <= math.max(1e-4, 1e-3 * math.abs(b)) end

-- panel = what it needs from basic_plus.lua
return function(panel)
  local E = {}
  local act, read_value, module_on, set_module, cap = panel.act, panel.read_value, panel.module_on, panel.set_module, panel.cap
  local notes                                  -- { id, section, modules, values, place, off }
  local busy = false

  local function place(i) return "section_off_" .. i end

  local function keep(note)
    local parts = { note.id, note.section }
    for _, m in ipairs(note.modules) do parts[#parts + 1] = m end
    for _, v in ipairs(note.values) do parts[#parts + 1] = string.format("%s=%.9g=%.9g", v.path, v.before, v.after) end
    local text, used = table.concat(parts, "~"), {}
    for _, n in ipairs(notes) do if n.place then used[n.place] = true end end
    local i = note.place or 1
    while not note.place and used[i] do i = i + 1 end
    if i > PLACES or #text > LONGEST then return false end
    dt.preferences.write(MODULE, place(i), "string", text)
    note.place = i
    return true
  end

  local function let_go(note)
    if note.place then dt.preferences.write(MODULE, place(note.place), "string", "") end
    note.place, note.off = nil, false
  end

  local function read_notes()
    if notes then return end
    notes = {}
    for i = 1, PLACES do
      local text = dt.preferences.read(MODULE, place(i), "string") or ""
      local id, section, rest = text:match("^(%d+)~(%a+)(.*)$")
      if id then
        local note = { id = tonumber(id), section = section, modules = {}, values = {}, place = i, off = true }
        for part in rest:gmatch("[^~]+") do
          local path, before, after = part:match("^(.-)=(.-)=(.*)$")
          if path then note.values[#note.values + 1] = { path = path, before = tonumber(before), after = tonumber(after) }
          else note.modules[#note.modules + 1] = part end
        end
        notes[#notes + 1] = note
      end
    end
  end

  local function find(s, photo)
    read_notes()
    for i, n in ipairs(notes) do if n.id == photo.id and n.section == s.name then return n, i end end
  end

  local function each(s, f)                    -- its sliders and switches, with the sections inside
    for _, c in ipairs(s.controls) do f(c) end
    for _, sub in ipairs(s.subs) do each(sub, f) end
  end
  local function module_of(path) return path:match("^iop/([^/]+)") end

  -- module > the section that has it for itself, or false
  local owners
  local function owner(module)
    if not owners then
      owners = {}
      local function uses(m, s) if owners[m] == nil then owners[m] = s elseif owners[m] ~= s then owners[m] = false end end
      for _, s in ipairs(panel.sections()) do
        if not s.parent then
          each(s, function(c)
            if c.module then uses(c.module, s) end
            for _, path in ipairs(c.paths or {}) do uses(module_of(path), s) end
          end)
          for _, one in ipairs({ s, table.unpack(s.subs) }) do for _, m in ipairs(one.modules or {}) do uses(m, s) end end
        end
      end
      for m in pairs(STAYS) do owners[m] = false end
    end
    return owners[module]
  end

  local function alone(f, ...)                 -- our own changes aren't the user's
    busy = true
    local ok, problem = pcall(f, ...)
    busy = false
    if not ok then error(problem, 0) end
  end

  local function switch_off(s, photo)
    local note, seen, others = { id = photo.id, section = s.name, modules = {}, values = {}, off = true }, {}, {}
    local function whole(m)
      if not seen[m] and module_on(m) then note.modules[#note.modules + 1] = m end
      seen[m] = true
    end
    each(s, function(c)
      local m = c.module or c.paths and module_of(c.paths[1])
      if m and owner(m) == s then whole(m)
      elseif c.paths and module_on(m) then
        others[#others + 1] = c
        for _, path in ipairs(c.paths) do note.values[#note.values + 1] = { path = path, before = read_value(path) } end
      end
    end)
    for m, who in pairs(owners) do if who == s then whole(m) end end       -- the curve you draw yourself has no slider
    alone(function()
      for _, m in ipairs(note.modules) do set_module(m, false) end
      panel.reset_controls(others)
    end)
    for i = #note.values, 1, -1 do
      local v = note.values[i]
      v.after = read_value(v.path)
      if v.before ~= v.before or v.after ~= v.after or near(v.before, v.after) then table.remove(note.values, i) end
    end
    if #note.modules + #note.values == 0 then dt.print(cap(s.title) .. " has no edits") return end
    local _, old = find(s, photo)
    if old then table.remove(notes, old) end
    notes[#notes + 1] = note
    if not keep(note) then dt.print("too many photos have a section switched off: this one is only remembered until you close darktable") end
  end

  -- what you changed meanwhile stays
  local function switch_on(note)
    alone(function()
      local untouched = {}
      for i, v in ipairs(note.values) do untouched[i] = near(read_value(v.path), v.after) and module_on(module_of(v.path)) end
      for _, m in ipairs(note.modules) do set_module(m, true) end
      for _ = 1, 2 do                          -- twice: Temp and Tint move each other a little
        for i, v in ipairs(note.values) do
          if untouched[i] and not near(read_value(v.path), v.before) then act(v.path, "value", "set", v.before) end
        end
      end
    end)
    let_go(note)
  end

  function E.press(s)
    if not panel.in_darkroom() then return end
    local photo = photos.open()
    if not photo then return end
    local note = find(s, photo)
    if note and note.off then switch_on(note) else switch_off(s, photo) end
    E.show()
    panel.changed()
  end

  -- a slider of this section is about to change: the others come back first, like in Lightroom
  function E.touched(c)
    if busy or not notes or #notes == 0 then return end
    local m = c.module or c.paths and module_of(c.paths[1])
    local s, photo = c.section or m and owner(m), photos.open()
    if not s or not photo then return end
    while s.parent do s = s.parent end
    local note, i = find(s, photo)
    if not note then return end
    if note.off then switch_on(note) end
    table.remove(notes, i)
  end

  -- before Auto and the resets: all of them, or the one section
  function E.back(only)
    local photo = photos.open()
    if not photo then return end
    for _, s in ipairs(panel.sections()) do
      if not s.parent and (not only or s == only) then
        local note, i = find(s, photo)
        if note then
          if note.off then switch_on(note) end
          table.remove(notes, i)
        end
      end
    end
    E.show()
  end

  -- after undo and redo the note follows the photo
  local function follow(note)
    local all_before, all_after = true, true
    for _, m in ipairs(note.modules) do
      if module_on(m) then all_after = false else all_before = false end
    end
    for _, v in ipairs(note.values) do
      local now = read_value(v.path)
      all_before, all_after = all_before and near(now, v.before), all_after and near(now, v.after)
    end
    if note.off and all_before then let_go(note)
    elseif not note.off and all_after then note.off = true keep(note) end
  end

  function E.show()                            -- the icons, for the open photo
    local photo = photos.open()
    if not photo then return end
    for _, s in ipairs(panel.sections()) do
      if s.eye then
        local note = find(s, photo)
        if note and not busy then follow(note) end
        local off = note ~= nil and note.off
        if s.eye_off ~= off then
          s.eye_off = off
          s.eye:show(off and "eye_off" or "eye")
          s.eye.widget.tooltip = off and "show the edits of " .. cap(s.title) .. " again" or "hide the edits of " .. cap(s.title)
        end
      end
    end
  end

  function E.opened()                          -- another photo: say what is missing in it
    local photo, names = photos.open(), {}
    for _, s in ipairs(photo and panel.sections() or {}) do
      local note = find(s, photo)
      if note and note.off then names[#names + 1] = cap(s.title) end
    end
    if #names > 0 then dt.print("switched off for this photo: " .. table.concat(names, ", ") .. ". The eye brings it back") end
  end

  function E.icon(s)
    s.eye = icon("eye", "Eye", "hide the edits of " .. cap(s.title), turns.callback(E.press, s))
    return s.eye.widget
  end

  return E
end
