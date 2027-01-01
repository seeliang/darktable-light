--[[
  turns: the jobs of the lightroom plugins talk to darktable in turns.

  darktable runs every call from a plugin in its window thread, holding the one lock all
  plugins share. Some commands (stars, color labels) let the window handle other events
  before they return. If one of those events is a call from another job, it wants the lock
  its own thread already holds, and darktable waits for itself forever
  (specs/002-lightroom-window/research.md, R4). So:

    job(f, ...)       every job and callback that talks to the window runs in here
    nap(ms)           sleep inside a job; the others can go on
    outside(f, ...)   something slow that doesn't touch the window, such as an export
    alone(f, ...)     waits until no job is busy, keeps new ones waiting, then runs f:
                      for the commands named above. they run in the order they were asked for
    dispatch(f, ...)  starts a job
    callback(f)       for buttons, lists and events: starts f as a job. An event handler must
                      not wait for its turn itself, or the next handler comes too late

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local photos = require "lightroom/lib/photos"

local STEP_MS = 5
local PATIENCE_MS = 5000       -- then a command gives up rather than freeze darktable
local SNAPSHOT_MS = 300        -- contrib/auto_snapshot is busy for a moment after a photo opens
local STARTED_MS = 1000       -- without loading a plugin: the start is over
local SETTLE_MS = 5000         -- after the start

local M = {}
local inside, count = {}, 0    -- threads that have a turn
local last_ticket, serving = 0, 1
local owner                    -- the thread that runs alone
local loaded, holding = nil, 0 -- the photo Edit has finished loading; snapshots under way
local starting = true          -- the script manager is still loading plugins, outside our turns

local function enter(me)
  while serving <= last_ticket and not dt.control.ending do dt.control.sleep(STEP_MS) end
  inside[me] = true
  count = count + 1
end

local function leave(me)
  if inside[me] then
    inside[me] = nil
    count = count - 1
  end
end

local function finish(ok, ...)
  if not ok then error((...), 0) end
  return ...
end

function M.job(f, ...)
  local me = coroutine.running()
  if inside[me] or owner == me then return f(...) end
  enter(me)
  local result = table.pack(pcall(f, ...))
  leave(me)
  return finish(table.unpack(result, 1, result.n))
end

function M.nap(ms)
  local me = coroutine.running()
  local mine = inside[me]
  leave(me)
  dt.control.sleep(ms)
  if mine then enter(me) end
end

function M.outside(f, ...)
  local me = coroutine.running()
  local mine = inside[me]
  leave(me)
  local result = table.pack(pcall(f, ...))
  if mine then enter(me) end
  return finish(table.unpack(result, 1, result.n))
end

local function loading_plugins()
  local name = script_manager_running_script          -- a global of darktable's script manager
  return name ~= nil and name ~= "script_manager"
end

-- in Edit: darktable has loaded the photo it was asked for, and the snapshot is taken
local function settled()
  if starting or holding > 0 or loading_plugins() then return false end
  local view = dt.gui.current_view()
  if not view or view.id ~= "darkroom" then return true end
  local photo = photos.chosen()[1]
  return photo == nil or photo.id == loaded
end

function M.alone(f, ...)
  local me = coroutine.running()
  if owner == me then return f(...) end
  local mine = inside[me]
  leave(me)
  last_ticket = last_ticket + 1
  local ticket = last_ticket
  while serving ~= ticket and not dt.control.ending do dt.control.sleep(STEP_MS) end
  owner = me
  local waited, free = 0, false
  while not dt.control.ending do
    free = count == 0 and settled()
    if free or waited >= PATIENCE_MS then break end
    dt.control.sleep(STEP_MS)
    waited = waited + STEP_MS
  end
  local result = free and table.pack(pcall(f, ...)) or { true, n = 1 }
  owner = nil
  serving = ticket + 1
  if not free and not dt.control.ending then dt.print("darktable is busy, please try again") end
  if mine then enter(me) end
  return finish(table.unpack(result, 1, result.n))
end

function M.dispatch(f, ...) dt.control.dispatch(M.job, f, ...) end

function M.callback(f) return function(...) M.dispatch(f, ...) end end

dt.register_event("lightroom_turns", "darkroom-image-loaded", function(_, _, photo)
  loaded = photo and photo.id
  holding = holding + 1
  dt.control.dispatch(function() dt.control.sleep(SNAPSHOT_MS) holding = holding - 1 end)
end)
dt.register_event("lightroom_turns", "view-changed", function(_, _, new)
  if not new or new.id ~= "darkroom" then loaded = nil end
end)
dt.control.dispatch(function()
  local quiet = 0
  while quiet < STARTED_MS and not dt.control.ending do
    dt.control.sleep(100)
    quiet = loading_plugins() and 0 or quiet + 100
  end
  starting = false
end)
-- darktable can start in Edit, with a photo that was loaded before this file
M.dispatch(function()
  M.nap(SETTLE_MS)
  local view = not loaded and not dt.control.ending and dt.gui.current_view()
  local photo = view and view.id == "darkroom" and photos.chosen()[1]
  if photo then loaded = photo.id end
end)

return M
