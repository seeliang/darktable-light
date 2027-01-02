-- Mistakes that Lua doesn't report: a name used above its "local" is always nil, and with a second
-- "local" the code above and below it means two different things. Reads the compiled files, whose
-- paths are in the file NAMES_FILES, one per line.
local KNOWN = { script_manager_running_script = true }     -- darktable's script manager sets it
for name in pairs(_G) do KNOWN[name] = true end

local function names_of(path)
  local code, at, found = string.dump(assert(loadfile(path))), 1, {}
  local function take(format) local v v, at = string.unpack(format, code, at) return v end
  local function number()                       -- 7 bits per byte, the last one has the 8th bit
    local v = 0
    repeat local b = take("B") v = v << 7 | b & 0x7f until b >= 0x80
    return v
  end
  local function text()
    local n = number()
    if n == 0 then return nil end
    at = at + n - 1
    return code:sub(at - n + 1, at - 1)
  end
  local function part(main)
    text()
    local line = number()                       -- where this function starts
    number() take("c3")
    local ops, constants, up, lines, where = {}, {}, {}, {}, {}
    for i = 1, number() do ops[i] = take("<I4") end
    for i = 1, number() do
      local kind = take("B")
      if kind == 3 or kind == 19 then take("<i8") elseif kind == 4 or kind == 20 then constants[i - 1] = text() end
    end
    for _ = 1, number() do take("c3") end
    for _ = 1, number() do part(false) end
    for i = 1, number() do lines[i] = take("b") end
    for _ = 1, number() do local pc = number() where[pc + 1] = number() end
    local locals = {}
    for i = 1, number() do locals[i] = { text(), number(), number() } end
    for i = 1, number() do up[i - 1] = text() end
    local line_of = {}
    for i, step in ipairs(lines) do line = where[i] or line + step line_of[i] = line end
    for i, op in ipairs(ops) do
      local code_, a, b, c = op & 0x7f, op >> 7 & 0xff, op >> 16 & 0xff, op >> 24
      local name
      if code_ == 11 and up[b] == "_ENV" then name = constants[c]                       -- read
      elseif code_ == 15 and up[a] == "_ENV" then name = constants[b]                   -- written
      elseif code_ == 9 and up[b] == "_ENV" then                                        -- in a long file
        for j = i + 1, math.min(i + 3, #ops) do
          if ops[j] & 0x7f == 3 then name = constants[ops[j] >> 15] break end
        end
      end
      if name and not KNOWN[name] then found[#found + 1] = ("line %s: %s isn't declared there"):format(line_of[i] or "?", name) end
    end
    if main then
      for i, x in ipairs(locals) do
        for j = i + 1, #locals do
          local y = locals[j]
          if x[1] == y[1] and x[1]:match("^%a") and y[2] > x[2] and y[2] < x[3] then
            found[#found + 1] = ("line %s: %s is declared a second time"):format(line_of[y[2]] or "?", y[1])
          end
        end
      end
    end
  end
  take("c31") take("B")                         -- the head: signature, sizes of the numbers
  part(true)
  return found
end

local files, bad = 0, 0
for path in io.lines(os.getenv("NAMES_FILES")) do
  files = files + 1
  for _, problem in ipairs(names_of(path)) do
    bad = bad + 1
    print("FAIL", path:match("[^\\/]+$") .. " " .. problem)
  end
end
if bad == 0 then print("PASS", "every name is declared once, and above its use, in " .. files .. " files") end
os.exit(bad == 0 and 0 or 1)
