--[[
  The Info and Keywords pages of basic_plus.lua, for the photo that is open in Edit.

  What you type in Info is saved a second after the last key, and before another photo is shown.
  Keywords are darktable's tags. Albums, the pick flag and Deleted are tags too, but aren't
  keywords, so they aren't listed.

  Not a plugin: darktable's script manager leaves files in a folder named lib alone.
]]

local dt = require "darktable"
local turns = require "lightroom/lib/turns"
local photos = require "lightroom/lib/photos"

local SAVE_MS = 1000
local NOT_KEYWORDS = { "darktable|", "Collections|", "Deleted|", "Flags|" }

local function is_keyword(name)
  for _, start in ipairs(NOT_KEYWORDS) do if name:sub(1, #start) == start then return false end end
  return true
end

return function(panel)         -- what it needs from basic_plus.lua
  local button = panel.button
  local photo                  -- what both pages show
  local open                   -- "info", "keywords" or nil

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  -- Info
  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  local FIELDS = {             -- key: darktable's name for it. value: what the photo has
    { key = "title", label = "Title" },
    { key = "description", label = "Caption" },
    { key = "rights", label = "Copyright" },
  }

  local function save()
    if not photo then return end
    for _, f in ipairs(FIELDS) do
      local text = f.entry.text
      if text ~= f.value then
        f.value = text
        photo[f.key] = text
      end
    end
  end

  local typed = 0
  local function save_later()
    typed = typed + 1
    local mine = typed
    turns.nap(SAVE_MS)
    if typed == mine then save() end
  end

  for _, f in ipairs(FIELDS) do
    f.value = ""
    f.entry = dt.new_widget("entry"){ text = "", placeholder = f.label, tooltip = f.label .. " of this photo", editable = true,
      changed_callback = turns.callback(save_later), activate_callback = turns.callback(save) }
  end
  local details = dt.new_widget("label"){ label = "", halign = "start", selectable = true }

  local function exposure(p)
    local parts = {}
    local t = p.exif_exposure
    if t > 0 then parts[#parts + 1] = t < 0.3 and string.format("1/%.0f s", 1 / t) or string.format("%.1f s", t) end
    if p.exif_aperture > 0 then parts[#parts + 1] = string.format("f/%.1f", p.exif_aperture) end
    if p.exif_iso > 0 then parts[#parts + 1] = string.format("ISO %.0f", p.exif_iso) end
    if p.exif_focal_length > 0 then parts[#parts + 1] = string.format("%.0f mm", p.exif_focal_length) end
    return table.concat(parts, "   ")
  end

  local function describe(p)
    local lines = {}
    local function add(text) if text:find("%S") then lines[#lines + 1] = text end end
    add(p.filename)
    add((p.exif_datetime_taken:gsub("^(%d+):(%d+):(%d+)", "%1-%2-%3")))
    add(p.width .. " × " .. p.height)
    add(exposure(p))
    add(p.exif_maker .. " " .. p.exif_model)
    add(p.exif_lens)
    add(p.path)
    return table.concat(lines, "\n")
  end

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  -- Keywords
  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  local rows, row_box = {}, dt.new_widget("box"){ orientation = "vertical" }
  local new_keywords
  local none = dt.new_widget("label"){ label = "No keywords yet", halign = "start" }

  local function list()
    local names = {}
    for _, t in ipairs(photo and dt.tags.get_tags(photo) or {}) do
      if is_keyword(t.name) then names[#names + 1] = t.name end
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    return names
  end

  local listing, again = false, false
  local function refresh_keywords()
    again = true
    if listing then return end                 -- one at a time, or a row is added twice
    listing = true
    while again do
      again = false
      local names = list()
      for i, name in ipairs(names) do
        local row = rows[i]
        if not row then
          row = {}
          row.widget = dt.new_widget("button"){ label = "", tooltip = "take this keyword off",
            clicked_callback = turns.callback(function()
              local tag = photo and row.keyword and dt.tags.find(row.keyword)
              if tag then dt.tags.detach(tag, photo) end
              refresh_keywords()
            end) }
          row.widget.name = "lr_row"
          rows[i] = row
          row_box[#row_box + 1] = row.widget
        end
        if row.keyword ~= name then
          row.keyword = name
          row.widget.label = "×   " .. name:gsub("|", " › ")
          row.widget.halign = "start"          -- darktable forgets it with every new text
        end
        row.widget.visible = true
      end
      for i = #names + 1, #rows do
        rows[i].keyword = nil
        rows[i].widget.visible = false
      end
      none.visible = #names == 0
    end
    listing = false
  end

  local function add_keywords()
    if not photo then return end
    local added = 0
    for name in new_keywords.text:gmatch("[^,]+") do
      name = name:gsub("[%%%*]", ""):gsub("^%s+", ""):gsub("%s+$", "")
      if name ~= "" then
        dt.tags.attach(dt.tags.create(name), photo)
        added = added + 1
      end
    end
    if added == 0 then return end
    new_keywords.text = ""
    refresh_keywords()
  end

  new_keywords = dt.new_widget("entry"){ text = "", placeholder = "new keywords", editable = true,
    tooltip = "Enter adds them. A comma separates several", activate_callback = turns.callback(add_keywords) }

  local function suggest()                     -- the keywords there are, while you type
    local names = {}
    for _, t in ipairs(dt.tags) do if is_keyword(t.name) then names[#names + 1] = t.name end end
    new_keywords.completion = names
  end

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  local function load()
    save()
    photo = nil                                -- nothing is saved while the fields change
    local now = photos.open()
    if not now then return end
    for _, f in ipairs(FIELDS) do
      f.value = now[f.key]
      f.entry.text = f.value
    end
    details.label = describe(now)
    photo = now
    refresh_keywords()
  end

  return {
    info_page = dt.new_widget("box"){ orientation = "vertical",
      dt.new_widget("section_label"){ label = "Info" },
      FIELDS[1].entry, FIELDS[2].entry, FIELDS[3].entry,
      details },
    keywords_page = dt.new_widget("box"){ orientation = "vertical",
      dt.new_widget("section_label"){ label = "Keywords" },
      new_keywords, none, row_box,
      button("All keywords…", "darktable's panel with every keyword in the library", panel.all_keywords) },
    show = function(name)                      -- the page that is open now, of all pages in Edit
      if name ~= "info" and name ~= "keywords" then name = nil end
      if name == open then return end
      open = name
      if not open then save() return end
      load()
      if open == "keywords" then suggest() end
    end,
    photo_changed = function() if open then load() end end,
    -- for the tests
    fields = FIELDS, details = details, new_keywords = new_keywords, add = add_keywords, list = list, rows = rows,
  }
end
