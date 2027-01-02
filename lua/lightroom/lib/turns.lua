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
    view(new)         the open view; with new, opens that one
    closing()         for other questions that need an open view: call it right before them

  When darktable closes, nobody answers a plugin's calls properly any more. A call then can
  crash it, because there is no open view, or keep it from leaving the open view, which ends
  in a crash too. Either way the settings of this session are lost (R22 there). So darktable
  waits a moment, in the event at the end of this file, until the jobs have finished or reached
  their next nap. After that no job gets a turn, and one that isn't done ends at its next step.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local photos = require "lightroom/lib/photos"

local STEP_MS = 5
local PATIENCE_MS = 5000       -- then a command gives up rather than freeze darktable
local SNAPSHOT_MS = 300        -- contrib/auto_snapshot is busy for a moment after a photo opens
local STARTED_MS = 1000       -- without loading a plugin: the start is over
local SETTLE_MS = 5000         -- after the start
local LOOK_MS = 20             -- while darktable closes ...
local STUCK_MS = 500           -- ... a job that hasn't made a step for so long won't
local CLOSE_MS = 5000          -- ... and no job gets more than this
local CLOSING = "darktable is closing"

local M = {}
local inside, count = {}, 0    -- threads that have a turn
local last_ticket, serving = 0, 1
local owner                    -- the thread that runs alone
local loaded, holding = nil, 0 -- the photo Edit has finished loading; snapshots under way
local starting = true          -- the script manager is still loading plugins, outside our turns
local slow = 0                 -- jobs that are outside
local closed                   -- darktable closes: false while the jobs may finish, then true

local function leave(me)
  if inside[me] then
    inside[me] = nil
    count = count - 1
  end
end

-- ends the job it's called in. If the job catches that, its next call ends it again
local function stop()
  local me = coroutine.running()
  leave(me)
  if owner == me then owner = nil end
  debug.sethook(stop, "c")
  error(CLOSING, 0)
end

local function enter(me)
  while serving <= last_ticket and not dt.control.ending do dt.control.sleep(STEP_MS) end
  if dt.control.ending then stop() end
  inside[me] = true
  count = count + 1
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
  if dt.control.ending then stop() end
  leave(me)
  slow = slow + 1
  local result = table.pack(pcall(f, ...))
  slow = slow - 1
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
  while serving ~= ticket do
    if dt.control.ending then stop() end
    dt.control.sleep(STEP_MS)
  end
  owner = me
  local waited, free = 0, false
  while true do
    if dt.control.ending then stop() end
    free = count == 0 and settled()
    if free or waited >= PATIENCE_MS then break end
    dt.control.sleep(STEP_MS)
    waited = waited + STEP_MS
  end
  local result = free and table.pack(pcall(f, ...)) or { true, n = 1 }
  owner = nil
  serving = ticket + 1
  if not free then dt.print("darktable is busy, please try again") end
  if mine then enter(me) end
  return finish(table.unpack(result, 1, result.n))
end

-- (the event at the end doesn't come if darktable closes before its plugins have started)
function M.closing()
  if closed or closed == nil and dt.control.ending then stop() end
end

function M.view(new)
  if new then photos.leaving() end
  M.closing()
  if new then return dt.gui.current_view(new) end
  return dt.gui.current_view()
end

function M.dispatch(f, ...)
  dt.control.dispatch(function(...)
    local ok, message = pcall(M.job, f, ...)
    if not ok and message ~= CLOSING then error(message, 0) end       -- no call before this
  end, ...)
end

-- with first, f gets that and not the widget
function M.callback(f, first)
  return function(...) if first ~= nil then M.dispatch(f, first) else M.dispatch(f, ...) end end
end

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
  local view = not loaded and M.view()
  local photo = view and view.id == "darkroom" and photos.chosen()[1]
  if photo then loaded = photo.id end
end)

-- darktable is closing, and waits until this function returns
dt.register_event("lightroom_turns", "exit", function()
  local steps = 0
  local function watch(hook)                         -- runs hook at each step of the busy jobs
    for job in pairs(inside) do debug.sethook(job, hook, "c") end
    if owner then debug.sethook(owner, hook, "c") end
  end
  local function wait(stuck)
    local seen, still, waited = steps, 0, 0
    while (count > 0 or owner or slow > 0 or holding > 0) and still < stuck and waited < CLOSE_MS do
      dt.control.sleep(LOOK_MS)
      waited = waited + LOOK_MS
      still = (slow > 0 or holding > 0 or steps > seen) and 0 or still + LOOK_MS
      seen = steps
    end
  end
  closed = false
  watch(function() steps = steps + 1 end)
  wait(STUCK_MS)
  closed = true
  watch(stop)
  wait(5 * LOOK_MS)
end)

return M
