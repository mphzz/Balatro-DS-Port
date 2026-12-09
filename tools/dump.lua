-- usage: lua5.1 dump.lua <proto.lua> <en-us.lua> > data_gen.lua
HEX=function(h) return h end
localize=function(k) return k end
G={C=setmetatable({},{__index=function() return "c" end})}
Game={}
dofile(arg[1])
local self={}
Game.init_item_prototypes(self)
local loc=dofile(arg[2])
local function clean(lines)
  if not lines then return nil end
  local s=table.concat(lines," ")
  s=s:gsub("{[^}]*}","")
  s=s:gsub("%s+"," ")
  return s
end
local function ser(v)
  local t=type(v)
  if t=="string" then return string.format("%q",v)
  elseif t=="number" or t=="boolean" then return tostring(v)
  elseif t=="table" then
    local parts={}
    local keys={}
    for k in pairs(v) do table.insert(keys,k) end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    for _,k in ipairs(keys) do
      local kk = type(k)=="number" and "["..k.."]" or (k:match("^[%a_][%w_]*$") and k or "["..string.format("%q",k).."]")
      table.insert(parts, kk.."="..ser(v[k]))
    end
    return "{"..table.concat(parts,",").."}"
  end
  return "nil"
end
local want={Joker=true,Tarot=true,Planet=true,Spectral=true,Voucher=true,Back=true,Booster=true,Enhanced=true,Edition=true}
local fields={"name","effect","set","rarity","cost","config","order","blueprint_compat","eternal_compat","perishable_compat","requires","weight","kind","hidden","enhancement_gate"}
print("-- AUTO-GENERATED from Balatro game.lua / en-us.lua by tools/dump.lua. Do not edit by hand.")
print("P = {}")
local keys={} for k,v in pairs(self.P_CENTERS) do if want[v.set] then table.insert(keys,k) end end
table.sort(keys,function(a,b) local A,B=self.P_CENTERS[a],self.P_CENTERS[b]; if A.set~=B.set then return A.set<B.set end return (A.order or 0)<(B.order or 0) end)
local setloc={Joker="Joker",Tarot="Tarot",Planet="Planet",Spectral="Spectral",Voucher="Voucher",Back="Back",Booster="Other",Enhanced="Enhanced",Edition="Edition"}
for _,k in ipairs(keys) do
  local v=self.P_CENTERS[k]; local o={key=k}
  for _,f in ipairs(fields) do o[f]=v[f] end
  local L=loc.descriptions[setloc[v.set]] and loc.descriptions[setloc[v.set]][k]
  if v.set=="Booster" then
     local bk = k:gsub("_%d$","")
     L = loc.descriptions.Other[bk]
  end
  o.text=L and clean(L.text) or nil
  print("P."..k.."="..ser(o))
end
local function dumpset(name,t,locset)
  print(name.." = {}")
  local ks={} for k in pairs(t) do table.insert(ks,k) end table.sort(ks)
  for _,k in ipairs(ks) do local v=shallow or {} ; local o={}
    for kk,vv in pairs(t[k]) do if kk~="pos" and kk~="soul_pos" and kk~="discovered" and kk~="defeated" and kk~="unlocked" and kk~="vars" then o[kk]=vv end end
    o.key=k
    local L=loc.descriptions[locset] and loc.descriptions[locset][k]
    o.text=L and clean(L.text) or nil
    print(name.."."..k.."="..ser(o))
  end
end
dumpset("P_TAGS",self.P_TAGS,"Tag")
dumpset("P_BLINDS",self.P_BLINDS,"Blind")
dumpset("P_STAKES",self.P_STAKES,"Stake")
