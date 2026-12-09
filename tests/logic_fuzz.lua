-- Headless fuzz test of the game logic (no MicroLua needed).
-- usage: lua5.1 tests/logic_fuzz.lua <runs> <seed>
package.path = "./?.lua;" .. package.path
Color = {new256 = function(r,g,b) return {r,g,b} end, new = function(r,g,b) return {r,g,b} end}
dofile("src/data_gen.lua"); dofile("src/challenges_gen.lua"); dofile("src/utils.lua"); dofile("src/core.lua"); dofile("src/poker.lua")
dofile("src/jokers.lua"); dofile("src/consumables.lua"); dofile("src/blind.lua"); dofile("src/flow.lua")

local RUNS = tonumber(arg[1]) or 200
EASY = (arg[3] ~= "hard")
local SEED = tonumber(arg[2]) or os.time()
local decks = {} for _, b in ipairs(POOLS.Back) do table.insert(decks, b.key) end
local stats = {won=0, lost=0, maxante=0, steps=0, jokers_seen={}, errors=0}

local function best_sel()
  -- pick the highest ranked hand among random 5-subsets (cheap heuristic)
  local best, bestv = nil, -1
  local rank = {}
  for i,h in ipairs(HAND_ORDER) do rank[h] = 20 - i end
  for t=1,25 do
    local idx = {}
    for i=1,#HAND.cards do idx[i]=i end
    shuffle(idx)
    local sel = {}
    for i=1, math.min(math.random(1,5), #idx) do table.insert(sel, HAND.cards[idx[i]]) end
    local name = get_poker_hand_info(sel)
    local v = (rank[name] or 0)*10 + #sel
    if v > bestv then best, bestv = sel, v end
  end
  HAND.highlighted = best or {}
end
local function rnd_sel(n)
  HAND.highlighted = {}
  local idx = {}
  for i=1,#HAND.cards do idx[i]=i end
  shuffle(idx)
  for i=1, math.min(n, #idx) do table.insert(HAND.highlighted, HAND.cards[idx[i]]) end
end

local function step()
  stats.steps = stats.steps + 1
  if STATE == "blind_select" then
    local r = math.random()
    if r < 0.15 and GAME.blind_on_deck ~= "Boss" then skip_blind()
    elseif r < 0.2 and can_reroll_boss() then reroll_boss()
    else select_blind()
      if EASY and STATE=="playing" and math.random() < 0.8 then BLIND.chips = math.min(BLIND.chips, 50) end
    end
  elseif STATE == "playing" then
    -- maybe use/sell something
    if math.random() < 0.15 and #CONS.cards > 0 then
      rnd_sel(math.random(0,3))
      local c = pick(CONS.cards)
      if can_use_consumable(c) then use_consumable(c) end
    elseif math.random() < 0.03 and #JOKERS.cards > 0 then
      local j = pick(JOKERS.cards); if can_sell(j) then sell_card(j) end
    end
    if STATE ~= "playing" then return end
    if #HAND.cards == 0 then return end
    if math.random() < 0.3 and GAME.current_round.discards_left > 0 then
      rnd_sel(math.random(1,5)); discard_hand()
    else
      if math.random()<0.7 then best_sel() else rnd_sel(math.random(1,5)) end; play_hand()
    end
  elseif STATE == "round_eval" then
    cash_out()
    if EASY then ease_dollars(math.random(0, 25)) end
  elseif STATE == "shop" then
    for i=1,4 do
      local r = math.random()
      if r < 0.4 and #SHOP.jokers.cards > 0 then
        local c = pick(SHOP.jokers.cards)
        if c.ability.consumeable and math.random()<0.5 and can_use_consumable(c) then buy_card(c, true) else buy_card(c) end
      elseif r < 0.55 and #SHOP.boosters.cards > 0 then
        local c = pick(SHOP.boosters.cards)
        if can_afford(c.cost) then open_pack(c); return end
      elseif r < 0.65 and #SHOP.vouchers.cards > 0 then
        redeem_voucher(pick(SHOP.vouchers.cards))
      elseif r < 0.75 then reroll_shop()
      elseif r < 0.8 and #CONS.cards > 0 then
        local c = pick(CONS.cards); if can_use_consumable(c) then use_consumable(c) elseif can_sell(c) then sell_card(c) end
      elseif r < 0.83 and #JOKERS.cards > 0 then
        local j = pick(JOKERS.cards); if can_sell(j) then sell_card(j) end
      elseif r < 0.86 and #JOKERS.cards > 1 then
        local a, b = math.random(#JOKERS.cards), math.random(#JOKERS.cards)
        JOKERS.cards[a], JOKERS.cards[b] = JOKERS.cards[b], JOKERS.cards[a]
      end
    end
    if STATE == "shop" then leave_shop() end
  elseif STATE == "pack" then
    if math.random() < 0.15 then skip_pack() return end
    if PACK.deals_hand then rnd_sel(math.random(0,3)) end
    local c = pick(PACK_AREA.cards)
    if c and can_choose_pack_card(c) then choose_pack_card(c)
    else
      -- try any card, else skip
      local ok = false
      for _, cc in ipairs(PACK_AREA.cards) do
        if can_choose_pack_card(cc) then choose_pack_card(cc); ok = true; break end
      end
      if not ok then skip_pack() end
    end
  elseif STATE == "won" then
    if math.random() < 0.5 then STATE = "round_eval" else return "end" end
  elseif STATE == "game_over" then
    return "end"
  end
end

local function invariants()
  -- every playing card is in exactly one area
  local seen = {}
  local total = 0
  for _, a in ipairs({HAND, DECK, DISCARD, PLAY}) do
    for _, c in ipairs(a.cards) do
      assert(not seen[c], "card in two areas")
      seen[c] = true; total = total + 1
    end
  end
  if STATE ~= "pack" or true then
    assert(total == #PLAYING_CARDS, "card count mismatch: areas="..total.." playing_cards="..#PLAYING_CARDS.." state="..STATE)
  end
  for _, c in ipairs(HAND.highlighted) do assert(index_of(HAND.cards, c), "highlighted not in hand") end
  assert(HAND.limit > -20 and HAND.limit < 60, "hand limit weird "..HAND.limit)
  assert(GAME.dollars == GAME.dollars, "NaN dollars")
end

for run = 1, RUNS do
  local seed = SEED + run
  math.randomseed(seed)
  local deck = decks[math.random(#decks)]
  local stake = math.random(1, 8)
  local ok, err = xpcall(function()
    start_run(deck, stake)
    for s = 1, 4000 do
      local r = step()
      invariants()
      for _, j in ipairs(JOKERS.cards) do stats.jokers_seen[j.key] = true end
      if r == "end" then break end
    end
  end, debug.traceback)
  if not ok then
    stats.errors = stats.errors + 1
    print("RUN "..run.." seed="..seed.." deck="..deck.." stake="..stake.." state="..tostring(STATE).." ante="..tostring(GAME and GAME.round_resets.ante))
    print(err)
    if stats.errors > 5 then break end
  else
    if GAME.won then stats.won = stats.won + 1 else stats.lost = stats.lost + 1 end
    stats.maxante = math.max(stats.maxante, GAME.round_resets.ante)
  end
end
local nj = 0 for _ in pairs(stats.jokers_seen) do nj = nj + 1 end
print(string.format("runs=%d errors=%d won=%d lost=%d maxante=%d steps=%d distinct_jokers_owned=%d",
  RUNS, stats.errors, stats.won, stats.lost, stats.maxante, stats.steps, nj))
