-- usage: lua5.1 dump_challenges.lua <challenges.lua> <en-us.lua> > src/challenges_gen.lua
G = {}
dofile(arg[1])
local loc = dofile(arg[2])
local function ser(v)
  local t = type(v)
  if t == "string" then return string.format("%q", v)
  elseif t == "number" or t == "boolean" then return tostring(v)
  elseif t == "table" then
    local parts, n = {}, #v
    for i = 1, n do parts[#parts + 1] = ser(v[i]) end
    local keys = {}
    for k in pairs(v) do if not (type(k) == "number" and k >= 1 and k <= n) then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
      local kk = (type(k) == "string" and k:match("^[%a_][%w_]*$")) and k or ("[" .. ser(k) .. "]")
      parts[#parts + 1] = kk .. "=" .. ser(v[k])
    end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return "nil"
end
print("-- AUTO-GENERATED from Balatro challenges.lua / en-us.lua by tools/dump_challenges.lua")
print("CHALLENGES = " .. ser(G.CHALLENGES))
local txt = {}
for k, v in pairs(loc.misc.v_text) do
  if k:match("^ch_") then txt[k] = table.concat(v, " "):gsub("{[^}]*}", ""):gsub("%s+", " ") end
end
print("CH_TEXT = " .. ser(txt))
