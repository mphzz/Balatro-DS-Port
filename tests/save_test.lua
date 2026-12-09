-- Save/load round trip: play random runs, save+reload at every save point,
-- check the game state survives, keep playing from the loaded state.
Color = {new256 = function(r,g,b) return {r,g,b} end, new = function(r,g,b) return {r,g,b} end}
dofile("src/data_gen.lua"); dofile("src/challenges_gen.lua"); dofile("src/utils.lua"); dofile("src/core.lua"); dofile("src/poker.lua")
dofile("src/jokers.lua"); dofile("src/consumables.lua"); dofile("src/blind.lua"); dofile("src/flow.lua")
dofile("src/describe.lua"); dofile("src/save.lua")
SAVE_FILE = "/tmp/bal_save_test.dat"
local function snapshot()
  local t = {save_signature(), GAME.round_resets.ante, GAME.chips, #DECK.cards, HAND.limit,
    GAME.current_round.hands_left, GAME.current_round.discards_left, GAME.interest_cap}
  for _, c in ipairs(JOKERS.cards) do
    t[#t+1] = c.key .. (c.edition and c.edition.type or "") .. tostring(c.ability.x_mult) .. tostring(c.ability.mult) ..
      tostring(c.sell_cost) .. tostring(c.ability.eternal)
  end
  for _, c in ipairs(PLAYING_CARDS) do t[#t+1] = c.key .. c.base.value .. c.base.suit .. (c.seal or "") .. (c.ability.perma_bonus or 0) end
  for k, v in pairs(GAME.hands) do t[#t+1] = k .. v.level .. v.played end
  table.sort(t, function(a, b) return tostring(a) < tostring(b) end)
  return table.concat(t, "|")
end
local loads, errs = 0, 0
for run = 1, 150 do
  math.randomseed(run)
  local decks = {} for _, b in ipairs(POOLS.Back) do decks[#decks+1] = b.key end
  start_run(decks[math.random(#decks)], math.random(1, 8))
  local ok, err = xpcall(function()
    for step = 1, 600 do
      if can_save_now() and math.random() < 0.5 then
        local before = snapshot()
        assert(save_run(), "save failed")
        assert(load_run(), "load failed")
        loads = loads + 1
        local after = snapshot()
        if before ~= after then error("state differs after load (state=" .. STATE .. ")") end
      end
      if STATE == "blind_select" then
        if math.random() < 0.2 and GAME.blind_on_deck ~= "Boss" then skip_blind() else select_blind(); BLIND.chips = math.min(BLIND.chips, 100) end
      elseif STATE == "playing" then
        HAND.highlighted = {}
        for i = 1, math.min(5, #HAND.cards) do HAND.highlighted[i] = HAND.cards[i] end
        if math.random() < 0.3 and can_discard() then discard_hand() else play_hand() end
      elseif STATE == "round_eval" then cash_out(); ease_dollars(20)
      elseif STATE == "shop" then
        local c = SHOP.jokers.cards[1]
        if c and math.random() < 0.6 then buy_card(c) end
        local v = SHOP.vouchers.cards[1]
        if v and math.random() < 0.3 then redeem_voucher(v) end
        local b = SHOP.boosters.cards[1]
        if b and math.random() < 0.3 and can_afford(b.cost) then open_pack(b) else
          if math.random() < 0.3 then reroll_shop() end
          leave_shop()
        end
      elseif STATE == "pack" then
        local c = PACK_AREA.cards[1]
        if c and can_choose_pack_card(c) then choose_pack_card(c) else skip_pack() end
      elseif STATE == "won" then STATE = "round_eval"
      else break end
    end
  end, debug.traceback)
  if not ok then errs = errs + 1; print("run " .. run .. ": " .. err); if errs > 3 then break end end
end
print("save/load round trips: " .. loads .. ", errors: " .. errs)
os.remove(SAVE_FILE)
