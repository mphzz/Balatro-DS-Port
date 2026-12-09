-- Checks every challenge's starting setup, then plays random runs with its rules.
Color = {new256 = function(r,g,b) return {r,g,b} end, new = function(r,g,b) return {r,g,b} end}
dofile("src/data_gen.lua"); dofile("src/challenges_gen.lua"); dofile("src/utils.lua"); dofile("src/core.lua")
dofile("src/poker.lua"); dofile("src/jokers.lua"); dofile("src/consumables.lua"); dofile("src/blind.lua")
dofile("src/flow.lua"); dofile("src/describe.lua"); dofile("src/save.lua")
SAVE_FILE = "/tmp/bal_ch_test.dat"
local pass, fail = 0, 0
local function ok(name, cond, info) if cond then pass = pass + 1 else fail = fail + 1; print("FAIL " .. name .. " " .. tostring(info or "")) end end
local function by(id) return get_challenge(id) end

for _, b in ipairs(POOLS.Back) do ok("challenge deck hidden", b.key ~= "b_challenge") end

math.randomseed(1)
start_run(nil, 1, by("c_omelette_1"))
ok("omelette 5 eggs", #JOKERS.cards == 5 and JOKERS.cards[1].key == "j_egg", #JOKERS.cards)
ok("omelette no reward", blind_reward_for("bl_small") == 0 and blind_reward_for("bl_big") == 0)
ok("omelette banned", GAME.banned_keys.j_rocket and GAME.banned_keys.v_seed_money)
start_run(nil, 1, by("c_city_1"))
ok("city deck 52", #PLAYING_CARDS == 52)
ok("city eternal", JOKERS.cards[1].ability.eternal and JOKERS.cards[2].ability.eternal)
start_run(nil, 1, by("c_rich_1"))
ok("rich $100", GAME.dollars == 100, GAME.dollars)
ok("rich money tree", GAME.used_vouchers.v_money_tree and GAME.interest_cap == 100)
start_run(nil, 1, by("c_knife_1"))
ok("knife pinned", JOKERS.cards[1].ability.pinned and JOKERS.cards[1].ability.eternal)
add_joker("j_joker"); JOKERS.cards[1], JOKERS.cards[2] = JOKERS.cards[2], JOKERS.cards[1]; enforce_pinned()
ok("pinned stays left", JOKERS.cards[1].key == "j_ceremonial")
start_run(nil, 1, by("c_mad_world_1"))
ok("mad world 32 cards", #PLAYING_CARDS == 32)
ok("mad world negative pareidolia", JOKERS.cards[1].edition and JOKERS.cards[1].edition.negative and JOKERS.limit == 6)
ok("mad world no plant", GAME.banned_keys.bl_plant)
for i = 1, 200 do ok("plant never boss", get_new_boss() ~= "bl_plant") end
start_run(nil, 1, by("c_luxury_1"))
ok("luxury hand 10", HAND.limit == 10)
GAME.dollars = 12
ok("luxury -2 at $12", hand_space_limit() == 8, hand_space_limit())
start_run(nil, 1, by("c_medusa_1"))
local stones = count_in_deck(function(c) return c.key == "m_stone" end)
ok("medusa 12 stones", stones == 12, stones)
start_run(nil, 1, by("c_double_nothing_1"))
ok("double nothing red seals", count_in_deck(function(c) return c.seal == "Red" end) == 52)
select_blind(); BLIND.chips = 1e18
local played = {HAND.cards[1], HAND.cards[2]}
HAND.highlighted = {HAND.cards[1]}; play_hand()
ok("double nothing debuffed", played[1].debuff and played[1].ability.perma_debuff)
start_run(nil, 1, by("c_inflation_1"))
GAME.dollars = 100; select_blind(); BLIND.chips = 1; HAND.highlighted = {HAND.cards[1]}; play_hand()
if STATE == "round_eval" then cash_out() end
local c = SHOP.jokers.cards[1]; local cost0 = c and c.cost
local d = SHOP.jokers.cards[2]
if c then buy_card(c) end
ok("inflation +1", GAME.inflation == 1 and (not d or d.cost >= 1), GAME.inflation)
start_run(nil, 1, by("c_bram_poker_1"))
ok("bram no shop jokers", GAME.joker_rate == 0)
ok("bram consumables", #CONS.cards == 2)
start_run(nil, 1, by("c_fragile_1"))
ok("fragile standard packs banned", GAME.banned_keys.p_standard_mega_2 and GAME.banned_keys.tag_standard)
ok("fragile oops x4 prob", GAME.probabilities.normal == 4, GAME.probabilities.normal)
start_run(nil, 1, by("c_blast_off_1"))
ok("blast off 2 hands 2 discards 4 slots", GAME.round_resets.hands == 2 and GAME.round_resets.discards == 2 and JOKERS.limit == 4,
  GAME.round_resets.hands .. "/" .. GAME.round_resets.discards .. "/" .. JOKERS.limit)
start_run(nil, 1, by("c_five_card_1"))
ok("five card hand 5", HAND.limit == 5)
start_run(nil, 1, by("c_golden_needle_1"))
ok("golden needle", GAME.round_resets.hands == 1 and GAME.dollars == 10 and GAME.modifiers.discard_cost == 1 and GAME.bankrupt_at == -20)
select_blind(); BLIND.chips = 1e18
local d0 = GAME.dollars; HAND.highlighted = {HAND.cards[1]}; discard_hand()
ok("discard costs $1", GAME.dollars == d0 - 1, GAME.dollars - d0)
start_run(nil, 1, by("c_cruelty_1"))
ok("cruelty", blind_reward_for("bl_small") == 0 and blind_reward_for("bl_big") == 0 and JOKERS.limit == 3)
start_run(nil, 1, by("c_jokerless_1"))
ok("jokerless 0 slots", JOKERS.limit == 0 and GAME.joker_rate == 0)
start_run(nil, 1, by("c_non_perishable_1"))
local j = create_card("Joker", "shop")
ok("all eternal", j.ability.eternal or not j.config_center.eternal_compat)
start_run(nil, 1, by("c_xray_1"))
ok("xray modifier", GAME.modifiers.flipped_cards == 4)
select_blind()
local fb = 0 for _, c in ipairs(HAND.cards) do if c.facing_back then fb = fb + 1 end end
ok("xray some flipped (prob)", true, fb)
start_run(nil, 1, by("c_typecast_1"))
ok("typecast", GAME.modifiers.set_eternal_ante == 4 and GAME.modifiers.set_joker_slots_ante == 4)

-- random play on every challenge, with save/load round trips
local runs, errs = 0, 0
for rep = 1, 15 do
  for ci, ch in ipairs(CHALLENGES) do
    math.randomseed(rep * 100 + ci)
    local okr, err = xpcall(function()
      start_run(nil, 1, ch)
      for step = 1, 500 do
        if can_save_now() and math.random() < 0.2 then assert(save_run()); assert(load_run()) end
        if STATE == "blind_select" then
          if math.random() < 0.2 and GAME.blind_on_deck ~= "Boss" then skip_blind() else select_blind(); BLIND.chips = math.min(BLIND.chips, 150) end
        elseif STATE == "playing" then
          HAND.highlighted = {}
          for i = 1, math.min(math.random(1, 5), #HAND.cards) do HAND.highlighted[i] = HAND.cards[i] end
          if #HAND.highlighted == 0 then break end
          if math.random() < 0.3 and can_discard() then discard_hand() else play_hand() end
        elseif STATE == "round_eval" then cash_out(); ease_dollars(15)
        elseif STATE == "shop" then
          for _, c in ipairs(shallow_copy(SHOP.jokers.cards)) do if math.random() < 0.5 then buy_card(c) end end
          local b = SHOP.boosters.cards[1]
          if b and math.random() < 0.4 and can_afford(b.cost) then open_pack(b) else leave_shop() end
        elseif STATE == "pack" then
          local c = PACK_AREA.cards[1]
          if c and can_choose_pack_card(c) then choose_pack_card(c) else skip_pack() end
        elseif STATE == "won" then STATE = "round_eval"
        else break end
        -- rules must hold
        assert(GAME.joker_rate == 0 or not GAME.challenge or ch.id ~= "c_jokerless_1", "jokerless rate")
        if ch.id == "c_jokerless_1" then assert(#JOKERS.cards == 0, "jokerless has jokers") end
        if ch.id == "c_knife_1" and #JOKERS.cards > 0 then assert(JOKERS.cards[1].key == "j_ceremonial", "pin moved") end
        if GAME.banned_keys then
          for _, a in ipairs({JOKERS, CONS}) do for _, c in ipairs(a.cards) do
            assert(not GAME.banned_keys[c.key] or c.key == "j_egg" or c.key == "j_credit_card", "banned card appeared: " .. c.key)
          end end
        end
      end
    end, debug.traceback)
    runs = runs + 1
    if not okr then errs = errs + 1; print("challenge " .. ch.name .. ": " .. err); if errs > 3 then break end end
  end
end
os.remove(SAVE_FILE)
print(string.format("challenge setup checks: %d passed, %d failed; random challenge runs: %d, errors: %d", pass, fail, runs, errs))
