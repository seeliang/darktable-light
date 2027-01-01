-- Checks lua/lightroom/lib/turns.lua without darktable (tests/run-lua-test.sh): here every job is a
-- coroutine, sleeping yields, and time is only a number.
local now, tasks, events, printed = 0, {}, {}, {}
local view, shown = "lighttable", 1
local dt = { control = { ending = false }, gui = {}, print = function(t) printed[#printed + 1] = t end }
function dt.control.sleep(ms) coroutine.yield(ms) end
function dt.control.dispatch(f, ...) local a = table.pack(...) tasks[#tasks + 1] = { at = now, co = coroutine.create(function() f(table.unpack(a, 1, a.n)) end) } end
function dt.gui.current_view() return { id = view } end
function dt.register_event(_, name, f) events[name] = f end
package.loaded.darktable = dt
package.loaded["lightroom/lib/photos"] = { chosen = function() return { { id = shown } } end }
local errors = {}
local function run(until_ms)
  while now <= until_ms do
    local next_at
    for _, t in ipairs(tasks) do if coroutine.status(t.co) ~= "dead" and (not next_at or t.at < next_at) then next_at = t.at end end
    if not next_at or next_at > until_ms then now = until_ms return end
    now = math.max(now, next_at)
    for i = 1, #tasks do local t = tasks[i]
      if coroutine.status(t.co) ~= "dead" and t.at <= now then
        local ok, ms = coroutine.resume(t.co)
        if not ok then errors[#errors + 1] = ms end
        t.at = now + math.max(1, type(ms) == "number" and ms or 0)
      end
    end
  end
end
local TURNS = debug.getinfo(1, "S").source:match("^@(.*[\\/])") .. "lightroom/lib/turns.lua"
local T = dofile(TURNS) run(5100) view, shown = "lighttable", 1
local failed = 0
local function check(n, ok, i)
  if not ok then failed = failed + 1 end
  print((ok and "PASS\t" or "FAIL\t") .. n .. (i and ("\t" .. tostring(i)) or ""))
end

-- a job that "calls the window" in steps, and commands that must never overlap it
local busy, overlap, order, polls = 0, 0, {}, 0
local function call(ms) busy = busy + 1 coroutine.yield(ms) busy = busy - 1 end   -- a call to the window takes ms
local stop = false
T.dispatch(function() while not stop do for _ = 1, 3 do call(4) polls = polls + 1 end T.nap(20) end end)
local alone_running = false
for i = 1, 40 do
  dt.control.dispatch(function()
    dt.control.sleep(i)                       -- forty presses, 1 ms apart
    T.alone(function()
      if busy > 0 or alone_running then overlap = overlap + 1 end
      alone_running = true coroutine.yield(30) if busy > 0 then overlap = overlap + 1 end alone_running = false
      order[#order + 1] = i
    end)
  end)
end
run(now + 6000)
local sorted = true for i = 1, #order do if order[i] ~= i then sorted = false end end
check("every press counts, in order, never next to a job", #order == 40 and sorted and overlap == 0, #order .. " overlap " .. overlap)
local p = polls run(now + 1000) check("the job goes on afterwards", polls > p, polls - p)

-- called from inside a job, and jobs inside a command
local seen = {}
T.dispatch(function() seen[#seen + 1] = "in" T.alone(function() seen[#seen + 1] = "alone" T.job(function() seen[#seen + 1] = "nested" T.nap(5) end) end) seen[#seen + 1] = "back" end)
run(now + 1000) check("a command from inside a job, with a job inside it", table.concat(seen, " ") == "in alone nested back", table.concat(seen, " "))

-- errors don't block anybody
T.dispatch(function() error("one") end) dt.control.dispatch(function() T.alone(function() error("two") end) end)
run(now + 500) local done = false dt.control.dispatch(function() done = T.alone(function() return "x" end) end) run(now + 500)
check("errors are reported and block nobody", done == "x" and #errors == 2, #errors .. " " .. tostring(errors[1]) .. " " .. tostring(errors[2]))

-- a job that never ends: the command gives up, and says so
local never = true
T.dispatch(function() while never do dt.control.sleep(10) end end)
local ran = false dt.control.dispatch(function() T.alone(function() ran = true end) end)
run(now + 6500) check("gives up after 5 seconds with a message", not ran and #printed == 1, printed[1])
never = false run(now + 500) dt.control.dispatch(function() T.alone(function() ran = true end) end) run(now + 500) check("works again afterwards", ran)

-- outside: a slow export doesn't keep a command waiting
local t0, t1 = now, nil
T.dispatch(function() T.outside(function() dt.control.sleep(2000) end) end)
dt.control.dispatch(function() dt.control.sleep(50) T.alone(function() t1 = now end) end) run(t0 + 3000)
check("a command doesn't wait for an export", t1 and t1 - t0 < 200, t1 and t1 - t0)

-- Edit: waits for the photo and the snapshot
view, shown = "darkroom", 7
local at dt.control.dispatch(function() T.alone(function() at = now end) end)
t0 = now run(t0 + 1000) check("waits while the photo is loading", at == nil)
events["darkroom-image-loaded"]("darkroom-image-loaded", true, { id = 7 }) local t2 = now run(now + 1000)
check("and 0.3 s more", at and at - t2 >= 300 and at - t2 < 360, at and at - t2)
at = nil t2 = now dt.control.dispatch(function() T.alone(function() at = now end) end) run(now + 500) check("no wait once it's loaded", at and at - t2 < 30, at and at - t2)
events["view-changed"]("view-changed", nil, { id = "lighttable" }) at = nil dt.control.dispatch(function() T.alone(function() at = now end) end) run(now + 400)
check("the next visit to Edit waits again", at == nil)

-- started in Edit: the event came before the plugin
tasks, events, now, view, shown = {}, {}, 0, "darkroom", 9
script_manager_running_script = nil T = dofile(TURNS) at = nil dt.control.dispatch(function() dt.control.sleep(5200) T.alone(function() at = now end) end) run(6000)
check("darktable started in Edit", at and at < 5300, at)
-- an event handler never waits: here a command is waiting for the photo, and the handlers come in the wrong order
events["view-changed"]("view-changed", nil, { id = "lighttable" }) shown = 10 at = nil
dt.control.dispatch(function() T.alone(function() at = now end) end) run(now + 100)
local ran2 = nil T.callback(function() ran2 = now end)() t2 = now
events["darkroom-image-loaded"]("darkroom-image-loaded", true, { id = 10 }) run(now + 2000)
check("a handler in the wrong order blocks nobody", at and at - t2 < 400 and ran2 and ran2 >= at, tostring(at and at - t2) .. " " .. tostring(ran2 and ran2 - t2))
-- a job that waited for the window while darktable began to close: asking for the view would crash darktable
local asked, after, quiet = false, false, #errors
T.dispatch(function() call(100) asked = true T.view() after = true end) run(now + 50)
dt.control.ending, dt.gui.current_view = true, function() error("crash") end run(now + 500)
check("a job ends by itself while darktable closes", asked and not after and #errors == quiet, errors[quiet + 1])
dt.control.ending, dt.gui.current_view = false, function() return { id = view } end
-- while the script manager loads plugins, a command waits
tasks, events, now, view, shown = {}, {}, 0, "lighttable", 1
script_manager_running_script = "bar"
T = dofile(TURNS) at = nil dt.control.dispatch(function() T.alone(function() at = now end) end) run(700)
script_manager_running_script = "layout" run(1500) script_manager_running_script = "script_manager" run(4000)
check("a press during the start waits until all plugins are loaded", at and at >= 2400 and at < 2800, at)

-- Darktable closes 50 ms after these jobs began. Returns how long it waits for them
local function close(...)
  tasks, events, now, view, shown = {}, {}, 0, "lighttable", 1
  script_manager_running_script, dt.control.ending = nil, false
  T = dofile(TURNS) run(6000)
  for _, f in ipairs({ ... }) do T.dispatch(f) end
  run(now + 50)
  dt.control.ending = true
  local t0, t1 = now, nil
  dt.control.dispatch(function() events.exit() t1 = now end)
  run(now + 10000)
  for _, job in ipairs(tasks) do if coroutine.status(job.co) ~= "dead" then return "a job goes on" end end
  return t1 and t1 - t0 or "darktable waits forever"
end
local function between(w, low, high) return type(w) == "number" and w >= low and w <= high end
local n, more, w = 0, false, nil
quiet = #errors
w = close(function() for _ = 1, 10 do call(20) n = n + 1 end end)
check("closing: a job that gets on may finish", n == 10 and between(w, 100, 300), tostring(w) .. " " .. n)
n = 0 w = close(function() while true do call(5) n = n + 1 T.nap(100) end end)
check("closing: one that looks again and again stops", n == 1 and between(w, 0, 60), tostring(w) .. " " .. n)
w = close(function() call(3000) call(1) more = true end)
check("closing: one that's stuck holds up nobody, and makes no other call", not more and between(w, 500, 800), w)
w = close(function() pcall(function() call(3000) call(1) end) n = -1 call(1) more = true end)
check("closing: also not if it catches its error", n == -1 and not more, w)
n = 0 w = close(function() while true do call(10) n = n + 1 end end, function() T.alone(function() more = true end) end)
check("closing: one without an end is stopped after 5 seconds, and nothing new starts", n > 400 and not more and between(w, 5000, 5400), tostring(w) .. " " .. n)
n = 0 w = close(function() T.outside(function() dt.control.sleep(1500) n = 1 end) more = true end)
check("closing: waits for an export, and the job ends there", n == 1 and not more and between(w, 1400, 1600), w)
w = close(function() events["darkroom-image-loaded"]("darkroom-image-loaded", true, { id = 7 }) end)
check("closing: waits for a snapshot", between(w, 200, 320), w)
dt.control.dispatch(function() T.dispatch(function() more = true end) end) run(now + 500)
check("closing: a job that comes later doesn't start, and there are no error messages", not more and #errors == quiet, errors[quiet + 1])
if failed > 0 then error(failed .. " check(s) failed", 0) end
