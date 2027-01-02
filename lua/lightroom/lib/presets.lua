--[[
  The Presets, Versions and Favorites pages of basic_plus.lua.
  Not a plugin: darktable's script manager leaves files in lib/ alone.
]]

local dt = require "darktable"
local preset_file = require "lightroom/lib/preset_file"

local MODULE = "lightroom_basic_plus"
local DEFAULT_FAVS = "exposure,contrast,highlights,shadows,temp (K),vibrance,sharpening"

dt.preferences.register(MODULE, "import_style", "string",
  "lightroom basic+: preset for new photos",
  "style applied automatically when a photo is imported", "")

dt.preferences.register(MODULE, "favorites", "string",
  "lightroom basic+: favorite sliders",
  "comma-separated slider labels shown on the Favorites page", DEFAULT_FAVS)

local M = {}

local function trim(s)
  return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

-- darktable comes with hundreds of styles for cameras, and going through them takes 0.3 s.
-- So the list is read when the page opens, and not for each new photo
local known
local function read_styles()
  known = {}
  for _, s in ipairs(dt.styles) do
    local name = s.name
    if not name:match("^_l10n_darktable|") and not name:match("^__lr_") then known[name] = s end
  end
end

local function find_style(name)
  if not name or name == "" then return nil end
  if not known or not known[name] then read_styles() end
  return known[name]
end

local function user_styles(filter)
  local list, f = {}, (filter or ""):lower()
  for name in pairs(known) do
    if f == "" or name:lower():find(f, 1, true) then list[#list + 1] = name end
  end
  table.sort(list, function(a, b) return a:lower() < b:lower() end)
  return list
end

-- a white balance is made of numbers for one kind of photo
local FOR_RAW, FOR_OTHERS = "with the white balance of a raw photo", "with the white balance of a photo that isn't raw"
local function fits(style, photo)
  local d = style.description
  return not (d == FOR_RAW and not photo.is_raw or d == FOR_OTHERS and photo.is_raw)
end

-- Lua and darktable both have to find the file. On Windows Lua can't open a folder with letters
-- such as é in its name, and a user's own folders can have them
local function folder()
  local dir = dt.configuration.tmp_dir
  if dt.configuration.running_os == "windows" and dir:find("[\128-\255]") then dir = os.getenv("ProgramData") or dir end
  return dir
end

-- a preset of this photo's edits, by way of a file (lib/preset_file.lua)
local function save_preset(photo, name, white_balance)
  local work = "lightroom_preset_" .. os.time()
  local style = dt.styles.create(photo, work, "")
  if not style then return false, "darktable couldn't read this photo's edits" end
  local dir = folder()
  local path, own = dir .. "/" .. work .. ".dtstyle", dt.configuration.config_dir .. "/styles"
  dt.styles.export(style, dir, true)
  dt.styles.delete(style)
  os.remove(own .. "/" .. work .. ".dtstyle")            -- darktable keeps a copy of each style here
  local f = io.open(path, "rb")
  local text = f and f:read("a")
  if f then f:close() end
  local preset = text and preset_file.make(text, name, white_balance and (photo.is_raw and FOR_RAW or FOR_OTHERS) or "", white_balance)
  f = preset and io.open(path, "wb")
  if f then
    f:write(preset) f:close()
    local old = find_style(name)
    if old then dt.styles.delete(old) end
    dt.styles.import(path)
  end
  os.remove(path)
  if not text or preset and not f then return false, "no access to " .. dir end
  if not preset then return false, "this photo has no edits for a preset" end
  read_styles()
  if not known[name] then return false, "darktable didn't take it" end
  dt.styles.export(known[name], own, true)
  return true
end

local function set_combo(combo, items, select_value)
  for i = #combo, #items + 1, -1 do combo[i] = nil end
  for i, v in ipairs(items) do combo[i] = v end
  local pick = 1
  if select_value then
    for i, v in ipairs(items) do if v == select_value then pick = i; break end end
  end
  combo.selected = pick
end

function M.init(ctx)
  local turns, photos = ctx.turns, ctx.photos
  local in_darkroom, request_sync = ctx.in_darkroom, ctx.request_sync
  local mask_button, cap = ctx.mask_button, ctx.cap

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  -- 1. Presets page + import preset
  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  local NONE_PRESET = "(no presets yet)"
  local NONE_IMPORT = "(none)"
  local preset_names, import_names, filling = {}, {}, 0

  local preset_filter = dt.new_widget("entry"){ text = "", placeholder = "filter presets", editable = true }
  local preset_combo = dt.new_widget("combobox"){ label = "Preset", selected = 1, NONE_PRESET }
  local preset_name = dt.new_widget("entry"){ text = "", placeholder = "new preset name", editable = true }
  local import_combo = dt.new_widget("combobox"){
    label = "New photos",
    tooltip = "preset applied automatically to newly imported photos",
    selected = 1,
    changed_callback = turns.callback(function(self)
      if filling > 0 then return end
      local picked = import_names[self.selected] or ""
      dt.preferences.write(MODULE, "import_style", "string", picked == NONE_IMPORT and "" or picked)
    end),
    NONE_IMPORT,
  }

  local function refresh_presets(select_name)
    filling = filling + 1
    read_styles()
    preset_names = user_styles(preset_filter.text)
    local shown = #preset_names > 0 and preset_names or { NONE_PRESET }
    set_combo(preset_combo, shown, select_name)
    local all = user_styles("")
    import_names = { NONE_IMPORT }
    for _, n in ipairs(all) do import_names[#import_names + 1] = n end
    local saved = dt.preferences.read(MODULE, "import_style", "string") or ""
    set_combo(import_combo, import_names, saved ~= "" and saved or NONE_IMPORT)
    filling = filling - 1
  end

  local function selected_preset()
    if #preset_names == 0 then return nil end
    return find_style(preset_names[preset_combo.selected])
  end

  local function apply_preset()
    if not in_darkroom() then return end
    local photo, st = photos.open(), selected_preset()
    if not photo or not st then dt.print("presets: pick a preset first") return end
    if not fits(st, photo) then dt.print("not applied: this preset comes " .. st.description) return end
    dt.styles.apply(st, photo)
    request_sync()
    dt.print("applied preset: " .. st.name)
  end

  local function create_preset()
    if not in_darkroom() then return end
    local photo, name = photos.open(), trim(preset_name.text)
    if not photo or name == "" then dt.print("presets: type a name first") return end
    local as_shot = dt.gui.action("iop/temperature/settings/as shot", 0, "", "", "") == 1
    local ok, why = save_preset(photo, name, not as_shot)
    if not ok then dt.print("no preset: " .. why) return end
    preset_name.text = ""
    refresh_presets(name)
    dt.print("saved preset: " .. name)
  end

  local function delete_preset()
    local st = selected_preset()
    if not st then return end
    local name = st.name
    dt.styles.delete(st)
    if (dt.preferences.read(MODULE, "import_style", "string") or "") == name then
      dt.preferences.write(MODULE, "import_style", "string", "")
    end
    refresh_presets()
    dt.print("deleted preset: " .. name)
  end

  local presets_page = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("section_label"){ label = "Presets" },
    dt.new_widget("box"){ orientation = "horizontal",
      preset_filter,
      mask_button("Filter", "filter presets by name", refresh_presets) },
    preset_combo,
    dt.new_widget("box"){ orientation = "horizontal",
      mask_button("Apply", "apply selected preset to this photo", apply_preset),
      mask_button("Delete", "delete selected preset", delete_preset) },
    dt.new_widget("box"){ orientation = "horizontal",
      preset_name,
      mask_button("Create", "save this photo's edits as a preset,\nwithout crop, geometry, healing and masks", create_preset) },
    dt.new_widget("section_label"){ label = "On import" },
    import_combo,
    mask_button("Done", "back to the sliders", ctx.show_sliders),
  }

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  -- 2. Versions page: a version is one of darktable's duplicates, with a name
  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  local versions_list = {}
  local ver_rows = {}
  local ver_box = dt.new_widget("box"){ orientation = "vertical" }
  local ver_name = dt.new_widget("entry"){ text = "", placeholder = "version name", editable = true }
  local refresh_versions

  -- darktable puts a duplicate in the group of its photo. Searching the whole library for it
  -- takes long: two questions to the database for each photo
  local function list_versions(photo)
    local t = {}
    if not photo then return t end
    local path, filename = photo.path, photo.filename
    for _, img in ipairs(photo:get_group_members()) do
      if img.filename == filename and img.path == path then t[#t + 1] = img end
    end
    table.sort(t, function(a, b) return a.duplicate_index < b.duplicate_index end)
    return t
  end

  local function label_of(i, photo)
    local name = trim(photo.version_name)
    return name ~= "" and name or "Version " .. i
  end

  local function switch_version(i)
    if versions_list[i] and in_darkroom() then photos.show(versions_list[i]) end
  end

  refresh_versions = function()
    local open = photos.open()
    versions_list = list_versions(open)
    for i = #ver_rows + 1, #versions_list do
      ver_rows[i] = mask_button("", "open this version", switch_version, i)
      ver_box[#ver_box + 1] = ver_rows[i]
    end
    for i, row in ipairs(ver_rows) do
      local v = versions_list[i]
      if v then
        row.label = (v.id == open.id and "▸  " or "     ") .. label_of(i, v)
        row.halign = "start"                         -- a changed label is a new one, centered again
      end
      row.visible = v ~= nil
    end
  end

  -- the version you see, kept under this name. You go on in the new one, as in Lightroom
  local function create_version(name)
    if not in_darkroom() then return end
    local photo = photos.open()                      -- this also saves its latest edits
    if not photo then return end
    local label = trim(name or ver_name.text)
    local new = photo:duplicate_with_history()
    if new.id == photo.id then dt.print("versions: darktable couldn't make one") return end
    new.version_name = label                         -- also if it's empty: a duplicate takes over the name
    ver_name.text = ""
    photos.show(new)
    dt.print("this is a new version now" .. (label ~= "" and ": " .. label or ""))
  end

  local function rename_version()
    local photo = photos.open()
    if not photo then return end
    local label = trim(ver_name.text)
    if label == "" then dt.print("versions: type a name first") return end
    photo.version_name = label
    ver_name.text = ""
    refresh_versions()
  end

  local function delete_version()
    local photo = photos.open()
    if not photo then return end
    if photo.duplicate_index == 0 then
      dt.print("versions: the first one stays, it is the photo itself. Open another one to delete it")
      return
    end
    local before
    for _, v in ipairs(list_versions(photo)) do if v.duplicate_index < photo.duplicate_index then before = v end end
    if not before then return end
    photos.show(before)
    for _ = 1, 100 do                                -- darktable works on the old one until the next is loaded
      turns.nap(100)
      local open = photos.open()
      if not open or open.id == before.id then break end
    end
    turns.nap(500)
    local open, file = photos.open(), photo.sidecar
    if open and open.id == photo.id then return end
    photo:delete()                                   -- from the library; darktable leaves its edits on the disk
    if file:match("_%d+%.[^%.]+%.xmp$") then os.remove(file) end
    refresh_versions()
  end

  local versions_page = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("section_label"){ label = "Versions" },
    ver_box,
    ver_name,
    dt.new_widget("box"){ orientation = "horizontal",
      mask_button("New version", "keep the photo as it is now, and go on in a new version  (Ctrl+Shift+S)", create_version),
      mask_button("Rename", "rename the current version", rename_version),
      mask_button("Delete", "delete the current version", delete_version) },
    mask_button("Done", "back to the sliders", ctx.show_sliders),
  }

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  -- 3. Favorites page
  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  local fav_controls, fav_by_label, fav_names, fav_set = {}, {}, {}, {}
  local fav_combo_labels = {}

  local function load_favs()
    fav_set = {}
    local saved = dt.preferences.read(MODULE, "favorites", "string")
    if not saved or saved == "" then saved = DEFAULT_FAVS end
    for item in saved:gmatch("[^,]+") do fav_set[trim(item)] = true end
  end

  local function save_favs()
    local out = {}
    for _, c in ipairs(fav_controls) do
      if fav_set[c.label] then out[#out + 1] = c.label end
    end
    dt.preferences.write(MODULE, "favorites", "string", table.concat(out, ","))
  end

  local function apply_fav_visibility()
    for _, c in ipairs(fav_controls) do
      c.line.visible = fav_set[c.label] == true
    end
  end

  local favorites_page = dt.new_widget("box"){ orientation = "vertical",
    dt.new_widget("section_label"){ label = "Favorites" },
  }
  for _, src in ipairs(ctx.all_controls) do
    if src.kind ~= "toggle" and not fav_by_label[src.label] then
      local copy = {}
      for k, v in pairs(src) do copy[k] = v end
      copy.widget = nil
      copy.line = ctx.make_slider(copy)
      fav_controls[#fav_controls + 1] = copy
      fav_by_label[copy.label] = copy
      fav_names[#fav_names + 1] = copy.label
      fav_combo_labels[#fav_combo_labels + 1] = cap(copy.label)
      favorites_page[#favorites_page + 1] = copy.line
    end
  end
  load_favs()
  apply_fav_visibility()

  local fav_combo = dt.new_widget("combobox"){
    label = "Slider",
    tooltip = "pick a slider to add or remove from Favorites",
    selected = 1,
    table.unpack(fav_combo_labels),
  }
  local function toggle_fav(label)
    local key = label or fav_names[fav_combo.selected]
    if not key or not fav_by_label[key] then return end
    fav_set[key] = not fav_set[key]
    apply_fav_visibility()
    save_favs()
    request_sync()
  end
  favorites_page[#favorites_page + 1] = dt.new_widget("box"){ orientation = "horizontal",
    fav_combo,
    mask_button("Add / Remove", "toggle this slider in Favorites", function() toggle_fav() end) }
  favorites_page[#favorites_page + 1] = mask_button("Done", "back to the sliders", ctx.show_sliders)

  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  -- 4. Import preset event
  -- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  local import_event_on = false
  local function on_import(_, image)
    local name = dt.preferences.read(MODULE, "import_style", "string") or ""
    if name == "" or not image or image.is_altered then return end        -- it came with edits of its own
    if image.filename:find("%-Edit%-?%d*%.tif$") then return end         -- a copy made by editor.lua has them in its pixels
    local st = find_style(name)
    if st and fits(st, image) then dt.styles.apply(st, image) end
  end

  local function start()
    if import_event_on then return end
    import_event_on = true
    dt.register_event("lightroom_import_preset", "post-import-image", turns.callback(on_import))
  end

  local function destroy()
    if not import_event_on then return end
    import_event_on = false
    dt.destroy_event("lightroom_import_preset", "post-import-image")
  end

  return {
    presets_page = presets_page,
    versions_page = versions_page,
    favorites_page = favorites_page,
    refresh_presets = refresh_presets,
    refresh_versions = refresh_versions,
    new_version = create_version,
    sync_favorites = function(on)
      for _, c in ipairs(fav_controls) do
        if fav_set[c.label] then ctx.sync_control(c, on) end
      end
    end,
    -- another photo: its values, and its own start value for Exposure
    forget_favorites = function()
      for _, c in ipairs(fav_controls) do c.captured, c.stale = nil, true end
    end,
    poll_favorites = function()
      for _, c in ipairs(fav_controls) do
        if fav_set[c.label] then ctx.poll_control(c) end
      end
    end,
    start = start,
    destroy = destroy,
    api = {
      refresh_presets = refresh_presets,
      refresh_versions = refresh_versions,
      preset_combo = preset_combo,
      preset_name = preset_name,
      preset_filter = preset_filter,
      import_combo = import_combo,
      create_preset = create_preset,
      apply_preset = apply_preset,
      delete_preset = delete_preset,
      ver_name = ver_name,
      create_version = create_version,
      switch_version = switch_version,
      rename_version = rename_version,
      delete_version = delete_version,
      list_versions = list_versions,
      fav_combo = fav_combo,
      toggle_fav = toggle_fav,
      fav_controls = fav_controls,
    },
  }
end

return M
