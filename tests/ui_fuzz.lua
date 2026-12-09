-- Runs the real index.lua against a stubbed MicroLua API with random input.
-- usage: lua5.1 tests/ui_fuzz.lua <frames> <seed>
local FRAMES = tonumber(arg[1]) or 20000
local SEED = tonumber(arg[2]) or 1
EASY = (arg[3] ~= "hard")
MEMTEST = (arg[4] == "mem")
IDLE = (os.getenv("FUZZ_IDLE") == "1")
IDLE_MODES = {}
VRAM_LIMIT = tonumber(arg[5] or "") and tonumber(arg[5]) * 1024 or nil  -- optional: simulate a full VRAM
DESTROY_LEAKS = (arg[6] == "leak")   -- optional: Image.destroy never returns VRAM
PAL_LEAKS = (arg[6] == "leak" or arg[6] == "palleak")   -- ... or never returns palettes
PAL_LIMIT = 32 * 1024
LIVE_LIMIT = 30
math.randomseed(SEED)
local real_random = math.random

SCREEN_UP, SCREEN_DOWN, SCREEN_BOTH = 1, 0, 2
RAM, VRAM = 0, 1
local frame = 0
local simtime = 0
local errors = {}
local function check(cond, msg) if not cond then error("API misuse: " .. msg, 3) end end
local function isnum(v) return type(v) == "number" and v == v end

Color = {new = function(r,g,b) check(isnum(r) and isnum(g) and isnum(b), "Color.new"); return {r,g,b} end,
         new256 = function(r,g,b) check(isnum(r) and isnum(g) and isnum(b), "Color.new256"); return {r,g,b} end}
local function chk_scr(s) check(s == SCREEN_UP or s == SCREEN_DOWN, "bad screen " .. tostring(s)) end
local alpha_stack = 0
screen = {
  print = function(s, x, y, t, c) chk_scr(s); check(isnum(x) and isnum(y), "print coords"); check(type(t) == "string", "print text not string: " .. type(t)); check(c == nil or type(c) == "table", "print color") end,
  blit = function(s, x, y, img, sx, sy, w, h) chk_scr(s); check(isnum(x) and isnum(y), "blit coords"); check(type(img) == "table" and img.__img, "blit image"); check(not img.dead, "blit of destroyed image " .. tostring(img.__img)); if img.black then MEM.black = (MEM.black or 0) + 1 end end,
  drawFillRect = function(s, a, b, c, d, col) chk_scr(s); check(isnum(a) and isnum(b) and isnum(c) and isnum(d), "fillrect coords"); check(type(col) == "table", "fillrect color nil") end,
  drawRect = function(s, a, b, c, d, col) chk_scr(s); check(isnum(a) and isnum(b) and isnum(c) and isnum(d), "rect coords"); check(type(col) == "table", "rect color nil") end,
  drawLine = function(s, a, b, c, d, col) chk_scr(s); check(type(col) == "table", "line color") end,
  setAlpha = function(a) check(isnum(a) and a >= 0 and a <= 100, "alpha " .. tostring(a)) end,
  drawTextBox = function(s, a, b, c, d, t) table.insert(errors, t); error("UI_ERROR_SHOWN") end,
}
-- VRAM model: textures are padded to powers of two, 16-bit colour
MEM = {pal = 0, vram = 0, vram_peak = 0, live = 0, live_peak = 0, loads = 0, lua_peak = 0, lua_after_gc = {}}
local function png_size(p)
  local f = io.open(p, "rb"); if not f then return nil end
  local d = f:read(24); f:close()
  local function be(i) local a, b, c, e = d:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + e end
  return be(17), be(21)
end
local function pow2(n) local p = 8; while p < n do p = p * 2 end; return p end
Image = {
  load = function(p, d)
    local w, h = png_size(p); check(w, "missing image " .. p)
    if DRAWING then MIDFRAME = (MIDFRAME or 0) + 1; MIDFRAME_WHAT = p end
    local img = {__img = p, bytes = (d == VRAM) and pow2(w) * pow2(h) * 2 or 0}
    -- palette memory: real loads still succeed when it is full, but the
    -- image then draws black -- count those so the test can catch them
    if MEM.pal + 256 > PAL_LIMIT then img.black = true else img.pal = 256; MEM.pal = MEM.pal + 256 end
    -- the hardware also seems to draw pictures dark once ~32 are live
    if MEM.live >= LIVE_LIMIT and not (UI and UI.mode == "arttest") then img.black = true end
    if VRAM_LIMIT and MEM.vram + img.bytes > VRAM_LIMIT then MEM.fails = (MEM.fails or 0) + 1; error("Image.load: out of VRAM") end
    MEM.vram = MEM.vram + img.bytes; MEM.live = MEM.live + 1; MEM.loads = MEM.loads + 1
    if MEM.vram > MEM.vram_peak then MEM.vram_peak = MEM.vram end
    if MEM.live > MEM.live_peak then MEM.live_peak = MEM.live end
    return img end,
  scale = function() end, rotate = function() end, mirrorV = function() end, mirrorH = function() end,
  setTint = function(img, c) check(type(c) == "table", "tint color") end,
  destroy = function(img) check(img and img.__img, "destroy non-image"); if DRAWING then MIDFRAME = (MIDFRAME or 0) + 1; MIDFRAME_WHAT = "free " .. tostring(img.__img) end; check(not img.dead, "double destroy " .. tostring(img.__img))
    img.dead = true; if not DESTROY_LEAKS then MEM.vram = MEM.vram - img.bytes end; MEM.live = MEM.live - 1
    if img.pal and not PAL_LEAKS then MEM.pal = MEM.pal - img.pal end end,
  width = function() return 64 end, height = function() return 64 end,
}
Sprite = {new = function(img, w, h, d) check(type(img) == "table" and not img.dead, "sprite img"); return {drawFrame = function(self, s, x, y, f) chk_scr(s); check(isnum(x) and isnum(y) and isnum(f), "drawFrame") end} end}
Timer = {new = function() local t = {base = simtime, running = false, acc = 0}
  function t:start() if not self.running then self.running = true; self.base = simtime end end
  function t:stop() if self.running then self.acc = self.acc + (simtime - self.base); self.running = false end end
  function t:reset(v) self.acc = v or 0; self.base = simtime end
  function t:getTime() return self.acc + (self.running and (simtime - self.base) or 0) end
  return t end}
System = System or {}
System.CurrentVramFree = function() return (VRAM_LIMIT or 1024 * 1024) - MEM.vram end
System.CurrentPalFree = function() return PAL_LIMIT - MEM.pal end
SND = {loaded = {}, playing = {}, vol = {}, pitch = {}, next = 1, top_frames = {}}
Sound = {loadBank = function(p) local f = io.open(p, "rb"); check(f, "missing soundbank"); f:close() end,
  unloadBank = function() end,
  loadSFX = function(id) SND.loaded[id] = true end, unloadSFX = function(id) SND.loaded[id] = nil end,
  startSFX = function(id) check(SND.loaded[id], "startSFX before loadSFX"); local h = SND.next; SND.next = h + 1; SND.playing[h] = id; return h end,
  setSFXVolume = function(h, v) check(SND.playing[h], "volume on dead handle"); check(isnum(v) and v >= 0 and v <= 255 and v == math.floor(v), "bad volume " .. tostring(v)); SND.vol[h] = v end,
  setSFXPitch = function(h, p) check(SND.playing[h], "pitch on dead handle"); check(isnum(p) and p >= 256 and p <= 2048, "bad pitch " .. tostring(p)); SND.pitch[h] = p end,
  stopSFX = function(h) SND.playing[h] = nil end}
Debug = {print = function() end, ON = function() end, OFF = function() end}
local keynames = {"A","B","X","Y","L","R","Start","Select","Up","Down","Left","Right"}
Keys = {newPress = {}, held = {}, released = {}}
Stylus = {X = 0, Y = 0, newPress = false, held = false}
local weights = {A=14, B=4, X=6, Y=6, L=2, R=2, Start=1, Select=3, Up=10, Down=3, Left=6, Right=6}
local mode_seen = {}
Controls = {read = function()
  DRAWING = true
  for _, k in ipairs(keynames) do Keys.newPress[k] = false; Keys.held[k] = false end
  Stylus.newPress = false
  -- idle mode: now and then leave the game alone for 1-6 minutes of frames
  if IDLE then
    if (IDLE_LEFT or 0) > 0 then IDLE_LEFT = IDLE_LEFT - 1; IDLE_FRAMES = (IDLE_FRAMES or 0) + 1
      if UI then IDLE_MODES[UI.mode] = (IDLE_MODES[UI.mode] or 0) + 1 end
      return end
    if real_random() < 1 / 400 then IDLE_LEFT = real_random(3600, 21600); IDLE_COUNT = (IDLE_COUNT or 0) + 1; return end
  end
  if real_random() < 0.5 then
    local tot = 0 for _, w in pairs(weights) do tot = tot + w end
    local r = real_random() * tot
    for _, k in ipairs(keynames) do r = r - weights[k]; if r <= 0 then
      -- avoid quitting from the title screen too often
      if not (k == "Start" and UI and UI.mode == "title") then Keys.newPress[k] = true end
      break end end
  end
  if real_random() < 0.05 then Stylus.newPress = true; Stylus.X = real_random(0,255); Stylus.Y = real_random(0,191) end
  if real_random() < 0.3 then Keys.held.A = true end
end}
function render()
  DRAWING = false
  frame = frame + 1
  simtime = simtime + 17
  if UI then mode_seen[UI.mode] = (mode_seen[UI.mode] or 0) + 1 end
  if MUSIC then
    check(not MUSIC.err, "music error: " .. tostring(MUSIC.err))
    local best, bv = 0, -1
    for i = 1, 5 do local v = SND.vol[MUSIC.handles[i]] or 0; if v > bv then best, bv = i, v end end
    SND.top_frames[best] = (SND.top_frames[best] or 0) + 1
  end
  if MEMTEST then
    local kb = collectgarbage("count"); if kb > MEM.lua_peak then MEM.lua_peak = kb end
    if frame % 2000 == 0 then collectgarbage("collect"); table.insert(MEM.lua_after_gc, math.floor(collectgarbage("count"))) end
    -- every ~3000 frames: close the lid for 2-10 minutes (clock jumps, no frames)
    if frame % 3000 == 1500 then simtime = simtime + real_random(120, 600) * 1000; MEM.lids = (MEM.lids or 0) + 1 end
  end
  if frame >= FRAMES then error("FUZZ_DONE") end
  if EASY and BLIND and BLIND.chips > 60 and STATE == "playing" then BLIND.chips = 60 end
  if EASY and GAME and STATE == "shop" and GAME.dollars < 30 then GAME.dollars = GAME.dollars + 10 end
end

local ok, err = pcall(dofile, "index.lua")
local done = (not ok) and tostring(err):find("FUZZ_DONE")
if #errors > 0 then
  print("UI ERROR SHOWN at frame " .. frame .. ":\n" .. errors[1])
  os.exit(1)
elseif not ok and not done then
  print("CRASH at frame " .. frame .. ": " .. tostring(err))
  os.exit(1)
end
local ms = {}
for k, v in pairs(mode_seen) do table.insert(ms, k .. "=" .. v) end
table.sort(ms)
print("frames=" .. frame .. " ok; modes: " .. table.concat(ms, " ") .. " ante=" .. tostring(GAME and GAME.round_resets.ante))
local tf = {}
for i = 1, 5 do table.insert(tf, "music" .. i .. "=" .. (SND.top_frames[i] or 0)) end
print("loudest layer per frame: " .. table.concat(tf, " "))
if MEMTEST then
  print(string.format("VRAM now %dKB peak %dKB, images live %d peak %d, loads %d, lid closes %d",
    math.floor(MEM.vram / 1024), math.floor(MEM.vram_peak / 1024), MEM.live, MEM.live_peak, MEM.loads, MEM.lids or 0))
  if VRAM_LIMIT then print("loads refused for lack of VRAM: " .. (MEM.fails or 0)) end
  print("black (no palette) image draws: " .. (MEM.black or 0))
  if (MEM.black or 0) > 0 then print("BLACK BOXES DRAWN"); os.exit(1) end
  print(string.format("Lua heap peak %dKB, after full GC: %s", MEM.lua_peak, table.concat(MEM.lua_after_gc, " ")))
  -- leak check: live heap late in the run must not be well above early on
  local g = MEM.lua_after_gc
  if #g >= 6 then
    -- compare the lowest readings of the first and last third: a big hand or
    -- a long endless run raises memory for a while, a leak raises the floor
    local n = math.floor(#g / 3)
    local a, b = math.huge, math.huge
    for i = 1, n do a = math.min(a, g[i]); b = math.min(b, g[#g - n + i]) end
    if b > a * 1.25 then print(string.format("MEMORY LEAK: live heap floor grew from %dKB to %dKB", a, b)); os.exit(1) end
    print("no leak: live heap stays flat")
  end
end
if MIDFRAME then print("TEXTURES TOUCHED MID-FRAME: " .. MIDFRAME .. " (last: " .. MIDFRAME_WHAT .. ")"); os.exit(1) end
if IDLE then
  local t = {}
  for k, v in pairs(IDLE_MODES) do table.insert(t, k .. "=" .. math.floor(v / 3600) .. "min") end
  table.sort(t)
  print(string.format("idle stretches: %d, idle frames %d (~%d min at 60fps): %s",
    IDLE_COUNT or 0, IDLE_FRAMES or 0, math.floor((IDLE_FRAMES or 0) / 3600), table.concat(t, " ")))
end
