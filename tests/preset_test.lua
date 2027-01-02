-- Checks lua/lightroom/lib/preset_file.lua without darktable, run by tests/run.sh lua
local here = debug.getinfo(1, "S").source:match("^@(.*[\\/])")
local make = dofile(here .. "lightroom/lib/preset_file.lua").make
local failed = 0
local function check(name, ok, seen)
  if not ok then failed = failed + 1 end
  print((ok and "PASS" or "FAIL") .. "\t" .. name .. (ok and "" or "\t" .. tostring(seen)))
end
local function step(number, operation, params, copy, place, by_hand)
  return ("<plugin><num>%d</num><module>1</module><operation>%s</operation><op_params>%s</op_params><enabled>1</enabled>"
    .. "<blendop_params>b</blendop_params><blendop_version>14</blendop_version><multi_priority>%d</multi_priority>"
    .. "<multi_name>%s</multi_name><multi_name_hand_edited>%d</multi_name_hand_edited></plugin>"):format(
    number, operation, params, place or 0, copy or "", by_hand and 1 or 0)
end
local function file(...) return "<darktable_style><info><name>x</name><iop_list>rawprepare,0</iop_list></info><style>" .. table.concat({ ... }) .. "</style></darktable_style>" end
local function steps(text)
  local t = {}
  for one in (text or ""):gmatch("<plugin>.-</plugin>") do
    t[#t + 1] = one:match("<operation>(.-)<") .. "=" .. one:match("<op_params>(.-)<") .. "@" .. one:match("<multi_priority>(.-)<")
  end
  return table.concat(t, " ")
end

local text = make(file(
  step(0, "rawprepare", "r"), step(1, "temperature", "t"), step(2, "agx", "auto", "_builtin_scene-referred default"),
  step(3, "exposure", "auto", "_builtin_scene-referred default"), step(7, "exposure", "1.5", "", 2), step(5, "exposure", "1.0", "", 1),
  step(6, "crop", "c"), step(8, "colorbalancergb", "mask", "1", 1), step(4, "colorbalancergb", "vibrance", "(null)"),
  step(9, "colorbalancergb", "named", "my copy", 2, true), step(10, "ashift", "a"), step(11, "retouch", "h"),
  step(12, "sharpen", "s", "sharpen | medium")), "Sun & <sea>", "", false)
check("a preset has the last step of each module, once", steps(text) == "colorbalancergb=vibrance@0 exposure=1.5@0 sharpen=s@0", steps(text))
check("any name works", text:find("<name>Sun &amp; &lt;sea&gt;</name>", 1, true), text)
check("darktable's order of modules stays out", not text:find("iop_list", 1, true), text)
text = make(file(step(1, "temperature", "t"), step(2, "crop", "c")), "a", "d", true)
check("white balance is in it if asked for", steps(text) == "temperature=t@0", steps(text))
text = make(file(step(1, "temperature", "t"), step(2, "crop", "c"), step(3, "exposure", "e", "_builtin_x")), "a", "d", false)
check("nothing edited, no preset", text == nil, text)
if failed > 0 then error(failed .. " failed", 0) end
