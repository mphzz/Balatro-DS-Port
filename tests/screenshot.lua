-- Drives the real index.lua through each screen and logs draw calls for
-- tests/render_shots.py to turn into PNG screenshots.
SCREEN_UP, SCREEN_DOWN, SCREEN_BOTH = 1, 0, 2
RAM, VRAM = 0, 1
local frame, simtime = 0, 0
local log = {}
local cur_alpha = 100
local function C(c) return c and string.format("%d,%d,%d", c[1], c[2], c[3]) or "31,31,31" end
Color = {new = function(r,g,b) return {math.floor(r*255/31), math.floor(g*255/31), math.floor(b*255/31)} end,
         new256 = function(r,g,b) return {r,g,b} end}
local tints = {}
screen = {
  print = function(s,x,y,t,c) table.insert(log, string.format("T|%d|%d|%d|%d|%s|%s", s, x, y, cur_alpha, C(c), t)) end,
  blit = function(s,x,y,img,sx,sy,w,h) table.insert(log, string.format("B|%d|%d|%d|%d|%s|%d|%d|%d|%d|%s|%s", s, x, y, cur_alpha, img.p, sx or 0, sy or 0, w or -1, h or -1, img.mirror and 1 or 0, tints[img] and C(tints[img]) or "")) end,
  drawFillRect = function(s,a,b,c,d,col) table.insert(log, string.format("F|%d|%d|%d|%d|%d|%d|%s", s, a, b, c, d, cur_alpha, C(col))) end,
  drawRect = function(s,a,b,c,d,col) table.insert(log, string.format("R|%d|%d|%d|%d|%d|%d|%s", s, a, b, c, d, cur_alpha, C(col))) end,
  drawLine = function(s,a,b,c,d,col) table.insert(log, string.format("L|%d|%d|%d|%d|%d|%d|%s", s, a, b, c, d, cur_alpha, C(col))) end,
  setAlpha = function(a) cur_alpha = a end,
  drawTextBox = function(s,a,b,c,d,t) print("UI ERROR: "..tostring(t)); os.exit(1) end,
}
Image = {load = function(p) return {p = p} end, scale = function(img, w, h) img.sw, img.sh = w, h end,
  rotate = function() end, mirrorV = function(img, on) img.mirror = on end, mirrorH = function() end,
  setTint = function(img, c) tints[img] = c end, destroy = function() end}
Sprite = {new = function(img, w, h) return {drawFrame = function(self, s, x, y, f)
  local per = ({["sprites/ui/ui.png"] = 10, ["sprites/ui/moreui.png"] = 7})[img.p] or 1
  screen.blit(s, x, y, img, (f % per) * w, math.floor(f / per) * h, w, h) end} end}
Timer = {new = function() local t = {base = simtime, running = false, acc = 0}
  function t:start() if not self.running then self.running = true; self.base = simtime end end
  function t:stop() if self.running then self.acc = self.acc + (simtime - self.base); self.running = false end end
  function t:reset(v) self.acc = v or 0; self.base = simtime end
  function t:getTime() return self.acc + (self.running and (simtime - self.base) or 0) end
  return t end}
Sound = {loadBank = function() end, unloadBank = function() end, loadSFX = function() end, unloadSFX = function() end, startSFX = function() return 1 end, setSFXVolume = function() end, setSFXPitch = function() end, stopSFX = function() end}
Keys = {newPress = {}, held = {}}
Stylus = {newPress = false, X = 0, Y = 0}
local nextkeys = {}
Controls = {read = function()
  for _, k in ipairs({"A","B","X","Y","L","R","Start","Select","Up","Down","Left","Right"}) do Keys.newPress[k] = false; Keys.held[k] = false end
  for k in pairs(nextkeys) do Keys.newPress[k] = true end
  nextkeys = {}
end}
local shots, captured, wait = {}, {}, 0
local function shot(name)
  local f = io.open("tests/shots/" .. name .. ".txt", "w")
  f:write(table.concat(log, "\n")); f:close()
  captured[name] = true
  print("captured " .. name)
end
local step = 0
local setup_done = false
function render()
  frame = frame + 1; simtime = simtime + 17
  local m = UI.mode
  wait = wait + 1
  if m == "title" then
    if not captured.title and wait > 20 then shot("title") end
    local function go(act) for i, it in ipairs(title_items()) do if it[2] == act then UI.title_idx = i end end; nextkeys.A = true; wait = 0 end
    if captured.title and not captured.collection and wait > 22 then go("collection")
    elseif captured.collection and not captured.options and wait > 3 then go("options")
    elseif captured.options and not captured.deck_select and wait > 3 then go("new")
    elseif captured.deck_select and wait > 3 then go("challenges") end
  elseif m == "challenges" then
    if wait == 3 then UI.ch_idx = 14 end
    if wait > 8 and not captured.challenges then shot("challenges") end
    if captured.challenges and wait > 10 then nextkeys.A = true; wait = 0 end
  elseif m == "collection" then
    if wait == 3 then UI.coll_idx = 13 end
    if wait > 8 and not captured.collection then shot("collection") end
    if wait == 10 then UI.coll_tab = 9; UI.coll_idx = 20 end
    if wait > 14 and not captured.collection_blinds then shot("collection_blinds"); nextkeys.B = true; wait = 0 end
  elseif m == "options" then
    if wait > 8 and not captured.options then shot("options"); nextkeys.B = true; wait = 0 end
  elseif m == "deck_select" then
    if wait == 3 then nextkeys.Right = true end
    if wait == 6 then nextkeys.Up = true end
    if wait > 12 and not captured.deck_select then shot("deck_select") end
    if captured.deck_select and wait > 14 then nextkeys.B = true; wait = 0 end
  elseif m == "blind_select" then
    if not setup_done then
      setup_done = true
      math.randomseed(3)
      for _, k in ipairs({"j_joker", "j_blueprint", "j_jolly", "j_baron", "j_hiker"}) do add_joker(k) end
      JOKERS.cards[4]:set_edition({polychrome = true})
      JOKERS.cards[2]:set_edition({foil = true})
      JOKERS.cards[5]:set_edition({holo = true})
      add_joker("j_ice_cream", "negative")
      JOKERS.cards[3].ability.eternal = true; JOKERS.cards[3].ability.rental = true
      for _, k in ipairs({"c_magician", "c_jupiter"}) do local c = Card.new(P[k]); c:add_to_deck(); area_add(CONS, c) end
      CONS.cards[1]:set_edition({negative = true})
      add_tag("tag_double"); add_tag("tag_juggle")
      GAME.dollars = 47
    end
    if wait > 20 and not captured.blind_select then shot("blind_select") end
    if captured.blind_select and wait > 25 then
      if not captured.boss_select then GAME.blind_on_deck = "Boss"; GAME.round_resets.blind_choices.Boss = "bl_club" end
      if wait > 30 and not captured.boss_select then shot("boss_select") end
      if captured.boss_select then nextkeys.A = true; wait = 0 end
    end
  elseif m == "playing" then
    if wait == 2 then
      -- make the hand interesting
      HAND.cards[1]:set_ability(P.m_glass); HAND.cards[2]:set_edition({foil = true}); HAND.cards[3]:set_seal("Red")
      HAND.cards[4]:set_ability(P.m_stone); HAND.cards[5].facing_back = true
      HAND.cards[6]:set_edition({holo = true}); HAND.cards[7]:set_edition({polychrome = true}); HAND.cards[8]:set_edition({negative = true})
    end
    if wait == 5 or wait == 8 or wait == 11 then nextkeys.Up = true end
    if wait == 14 then nextkeys.Right = true end
    if wait > 20 and not captured.playing then shot("playing") end
    if captured.playing and not captured.items and wait == 24 then nextkeys.X = true end
    if wait == 28 and not captured.items then nextkeys.Right = true end
    if wait > 32 and not captured.items then shot("items") end
    if captured.items and wait == 36 then nextkeys.B = true end
    if captured.items and wait > 40 then nextkeys.A = true; wait = 0 end
  elseif m == "scoring" then
    if wait > 45 and not captured.scoring then shot("scoring") end
    -- a big hand: keep chips x mult far above the blind so the boxes burn
    if captured.scoring and not captured.flames then
      UI.anim.chips, UI.anim.mult = 180, 40
      UI.anim.next_t = now() + 500
      if wait > 110 then shot("flames") end
    end
    -- a few more frames of the same fire, for an animated preview
    if captured.flames and not captured.flames_anim then
      UI.anim.chips, UI.anim.mult = 180, 40
      UI.anim.next_t = now() + 500
      FLAME_N = (FLAME_N or 0) + 1
      if FLAME_N % 2 == 0 then shot(string.format("anim/flame_%02d", FLAME_N / 2)) end
      if FLAME_N >= 48 then captured.flames_anim = true end
    end
    Keys.held.A = captured.flames_anim
  elseif m == "round_eval" then
    if wait > 10 and not captured.round_eval then shot("round_eval") end
    if captured.round_eval then nextkeys.A = true; wait = 0 end
  elseif m == "shop" then
    if wait > 10 and not captured.shop then shot("shop") end
    if captured.shop and not captured.pack then UI.row = 2; UI.col = #SHOP.vouchers.cards + 1; GAME.dollars = 99; nextkeys.A = true; wait = 0 end
    if captured.pack and not captured.info and UI.overlay ~= "info" then nextkeys.Start = true; wait = 0 end
    if captured.info and wait > 5 then nextkeys.X = true end
  elseif m == "pack" then
    if wait > 10 and not captured.pack then shot("pack") end
    if captured.pack then nextkeys.B = true end
  else
    if wait > 10 then shot(m) ; error("DONE") end
  end
  if UI.overlay == "info" and not captured.info then
    local tabs = {"info_hands", "info_blinds", "info_vouchers", "info_deck", "info_rules"}
    local i = math.floor(wait / 8) + 1
    if i <= 5 then
      if wait % 8 == 1 then
        UI.info_tab = i
        if i == 3 then GAME.used_vouchers.v_overstock_norm = true; GAME.used_vouchers.v_grabber = true; GAME.used_vouchers.v_telescope = true end
        if i == 4 then UI.deck_row = 2; UI.deck_col = 3 end
      end
      if wait % 8 == 6 then shot(tabs[i]) end
    else
      captured.info = true; nextkeys.B = true
    end
  end
  if captured.info and captured.shop and m == "blind_select" then error("DONE") end
  if frame > 6000 then error("DONE") end
  log = {}
end
os.execute("mkdir -p tests/shots")
local ok, err = pcall(dofile, "index.lua")
if not tostring(err):find("DONE") then print(err) end
