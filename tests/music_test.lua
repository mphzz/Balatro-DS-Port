-- Checks the music layer logic against Balatro's modulate_sound rules.
local fails, n = 0, 0
local function eq(a, b, what) n = n + 1; if a ~= b then fails = fails + 1; print("FAIL " .. what .. ": got " .. tostring(a) .. " want " .. tostring(b)) end end
local now = 0
Timer = {new = function() return {start = function() end, getTime = function() return now end} end}
local calls = {vol = {}, pitch = {}, started = {}}
Sound = {loadBank = function() end, unloadBank = function() end, loadSFX = function() end, unloadSFX = function() end,
  startSFX = function(id) table.insert(calls.started, id); return 100 + id end,
  setSFXVolume = function(h, v) calls.vol[h - 100 + 1] = v end,
  setSFXPitch = function(h, p) calls.pitch[h - 100 + 1] = p end,
  stopSFX = function() end}
UI = {mode = "title"}
dofile("src/music.lua")

local function run(ms) local t = 0; while t < ms do now = now + 16; t = t + 16; music_update() end end
local function loudest() local b, bv = 0, -1; for i = 1, 5 do if (calls.vol[i] or 0) > bv then b, bv = i, calls.vol[i] or 0 end end; return b end

music_start()
eq(#calls.started, 5, "all five layers started")
eq(calls.vol[1], 160, "music1 starts at full"); eq(calls.vol[2], 0, "music2 starts silent")

-- title screen ignores leftover run state
STATE = "shop"; BLIND = {boss = true}
eq(music_desired_track(), 1, "menus always music1")

UI.mode = "blind_select"; STATE = "blind_select"; BLIND = nil
eq(music_desired_track(), 1, "blind select")
STATE = "playing"; BLIND = {boss = false}
eq(music_desired_track(), 1, "small/big blind")
BLIND = {boss = true}
eq(music_desired_track(), 5, "boss blind")
run(3000); eq(loudest(), 5, "boss layer fades in"); eq(calls.vol[1], 0, "music1 faded out")
STATE = "round_eval"; eq(music_desired_track(), 5, "boss music until the blind is defeated")
BLIND = nil; eq(music_desired_track(), 1, "back to music1 after defeat")
STATE = "shop"; eq(music_desired_track(), 4, "shop")
STATE = "pack"
for _, k in ipairs({"Arcana", "Spectral", "Standard", "Buffoon"}) do PACK = {kind = k}; eq(music_desired_track(), 2, k .. " pack") end
PACK = {kind = "Celestial"}; eq(music_desired_track(), 3, "Celestial pack")
STATE = "playing"; BLIND = {boss = true}; PACK = nil

-- crossfade speed: dt*3 per second, so after ~0.23 s the new layer is about halfway
STATE = "shop"; BLIND = nil
for i = 1, 5 do MUSIC.vol[i] = (i == 1) and 1 or 0 end
now = now + 16; music_update()
run(224)
local v4 = calls.vol[4]
n = n + 1; if not (v4 > 60 and v4 < 100) then fails = fails + 1; print("FAIL fade halfway: music4=" .. v4) end

-- game over: pitch eases to half, other states leave it alone
eq(calls.pitch[1], nil, "pitch untouched during normal play")
STATE = "game_over"; run(8000)
n = n + 1; if not (calls.pitch[1] and calls.pitch[1] <= 520) then fails = fails + 1; print("FAIL game over pitch " .. tostring(calls.pitch[1])) end
eq(calls.pitch[1], calls.pitch[5], "all layers share one pitch")
UI.mode = "title"; run(8000)
n = n + 1; if not (calls.pitch[1] >= 1015) then fails = fails + 1; print("FAIL pitch back to normal " .. tostring(calls.pitch[1])) end

-- a long hitch is clamped instead of snapping
UI.mode = "shop"; STATE = "pack"; PACK = {kind = "Celestial"}
for i = 1, 5 do MUSIC.vol[i] = (i == 4) and 1 or 0 end
now = now + 5000; music_update()
n = n + 1; if not (calls.vol[3] < 160) then fails = fails + 1; print("FAIL hitch snapped the mix") end

print(string.format("music_test: %d/%d checks passed", n - fails, n))
os.exit(fails == 0 and 0 or 1)
