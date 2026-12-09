-- Exact-score checks against hand-computed Balatro results.
Color = {new256 = function(r,g,b) return {r,g,b} end, new = function(r,g,b) return {r,g,b} end}
dofile("src/data_gen.lua"); dofile("src/challenges_gen.lua"); dofile("src/utils.lua"); dofile("src/core.lua"); dofile("src/poker.lua")
dofile("src/jokers.lua"); dofile("src/consumables.lua"); dofile("src/blind.lua"); dofile("src/flow.lua")

start_run("b_red", 1)
local pass, fail = 0, 0
local VAL = {A="Ace",K="King",Q="Queen",J="Jack",T="10"}
local SU = {h="Hearts",d="Diamonds",s="Spades",c="Clubs"}
local function C(code, enh, ed, seal)
  local v = code:sub(1,1); v = VAL[v] or v
  local c = Card.new(enh and P[enh] or P.c_base, {suit=SU[code:sub(2,2)], value=v})
  if ed then c:set_edition({[ed]=true}) end
  if seal then c:set_seal(seal) end
  return c
end

-- setup(opts): played = list, held = list, jokers = keys, back, blind
local function score(opts)
  math.randomseed(1)
  start_run(opts.back or "b_red", 1)
  for _, k in ipairs(opts.vouchers or {}) do GAME.used_vouchers[k] = true; apply_voucher(k) end
  for _, j in ipairs(opts.jokers or {}) do
    local key, ed = j, nil
    if type(j) == "table" then key, ed = j[1], j[2] end
    local c = add_joker(key, ed)
    if opts.joker_init then opts.joker_init(c) end
  end
  for _, k in ipairs(opts.cons or {}) do local c = Card.new(P[k]); c:add_to_deck(); area_add(CONS, c) end
  if opts.boss then GAME.round_resets.blind_choices.Boss = opts.boss; GAME.blind_on_deck = "Boss" end
  select_blind()
  BLIND.chips = 1e18
  -- replace hand
  HAND.cards, HAND.highlighted = {}, {}
  for _, c in ipairs(opts.played) do table.insert(PLAYING_CARDS, c); area_add(HAND, c); table.insert(HAND.highlighted, c) end
  for _, c in ipairs(opts.held or {}) do table.insert(PLAYING_CARDS, c); area_add(HAND, c) end
  if BLIND then for _, c in ipairs(PLAYING_CARDS) do blind_debuff_card(c) end end
  if opts.pre then opts.pre() end
  play_hand()
  return GAME.last_hand_score
end

local function check(name, got, want)
  if got == want then pass = pass + 1 else fail = fail + 1; print("FAIL "..name..": got "..tostring(got).." want "..tostring(want)) end
end

-- 1. Pair of aces + 3 kickers: (10+11+11)*2 = 64
check("pair+kickers", score{played={C"Ah",C"Ad",C"2c",C"7s",C"9h"}}, 64)
-- 2. Jolly Joker on Full House: (40+10+10+10+5+5)*(4+8)=80*12=960
check("jolly full house", score{played={C"Kh",C"Kd",C"Kc",C"5s",C"5h"}, jokers={"j_jolly"}}, 960)
-- 3. Four Fingers flush with 4 hearts + 1 club: flush scoring = 4 hearts: (35+2+3+4+9)*4=212
check("four fingers flush", score{played={C"2h",C"3h",C"4h",C"9h",C"Kc"}, jokers={"j_four_fingers"}}, 212)
-- 4. Shortcut straight 2-4-6-8-T: (30+2+4+6+8+10)*4 = 240
check("shortcut straight", score{played={C"2h",C"4d",C"6c",C"8s",C"Th"}, jokers={"j_shortcut"}}, 240)
-- 5. Red seal high card ace: High Card (5 + 11 + 11)*1 = 27
check("red seal", score{played={C("Ah",nil,nil,"Red")}}, 27)
-- 6. Steel king held, play single 2: (5+2)*1*1.5 = 10.5 -> floor 10
check("steel held", score{played={C"2h"}, held={C("Ks","m_steel")}}, 10)
-- 7. Mime + steel held: 7 * 1.5 * 1.5 = 15.75 -> 15
check("mime steel", score{played={C"2h"}, held={C("Ks","m_steel")}, jokers={"j_mime"}}, 15)
-- 8. Blueprint copying Joker: (5+11)*(1+4+4) = 144
check("blueprint joker", score{played={C"Ah"}, jokers={"j_blueprint","j_joker"}}, 144)
-- 9. Glass card: (5+11)*1*2 = 32
check("glass", score{played={C("Ah","m_glass")}}, 32)
-- 10. Plasma deck: pair of 5s: chips 10+5+5=20, mult 2 -> balanced (11,11) -> 121
check("plasma", score{played={C"5h",C"5d"}, back="b_plasma"}, 121)
-- 11. The Flint: pair of 5s: base 10/2 -> 5,1 ; +5+5 = 15*1 = 15
check("flint", score{played={C"5h",C"5d"}, boss="bl_flint"}, 15)
-- 12. Baron with 2 kings held, high card 2: 7 * 1.5 * 1.5 = 15.75 -> 15
check("baron", score{played={C"2h"}, held={C"Kh",C"Kd"}, jokers={"j_baron"}}, 15)
-- 13. Polychrome Joker: (5+11)*(1+4)*1.5 = 120
check("poly joker", score{played={C"Ah"}, jokers={{"j_joker","polychrome"}}}, 120)
-- 14. Stone card + king: High card (5+10+50)*1 = 65
check("stone", score{played={C"Kh",C("2c","m_stone")}}, 65)
-- 15. Splash: high card with A,2: (5+11+2)*1 = 18
check("splash", score{played={C"Ah",C"2c"}, jokers={"j_splash"}}, 18)
-- 16. Raised Fist: lowest held is 3 -> +6 mult: (5+11)*(1+6) = 112
check("raised fist", score{played={C"Ah"}, held={C"3h",C"9d"}, jokers={"j_raised_fist"}}, 112)
-- 17. Hanging Chad: first scored card retriggered twice more: (5+11*3)*1 = 38
check("hanging chad", score{played={C"Ah"}, jokers={"j_hanging_chad"}}, 38)
-- 18. Foil card: (5+11+50)=66
check("foil card", score{played={C("Ah",nil,"foil")}}, 66)
-- 19. Bonus + Mult enhancements: (5+11+30)*(1+4) = 230 ; Mult card A: (5+11)*(1+4)=80
check("bonus card", score{played={C("Ah","m_bonus")}}, 46)
check("mult card", score{played={C("Ah","m_mult")}}, 80)
-- 20. Wild card flush (4 hearts + wild spade): (35+2+3+4+9+10)*4 = 252
check("wild flush", score{played={C"2h",C"3h",C"4h",C"9h",C("Ks","m_wild")}}, 252)
-- 21. Smeared joker: hearts+diamonds flush: (35+2+3+4+9+10)*4=252
check("smeared flush", score{played={C"2h",C"3d",C"4h",C"9d",C"Kh"}, jokers={"j_smeared"}}, 252)
-- 22. Club boss debuffs clubs: pair of 7 (h,c): (10+7)*2 = 34
check("the club", score{played={C"7h",C"7c"}, boss="bl_club"}, 34)
-- 23. Psychic: playing 2 cards -> not allowed: 0
check("psychic", score{played={C"7h",C"7c"}, boss="bl_psychic"}, 0)
-- 24. Observatory + Mercury held: pair 5s: (10+5+5)*2*1.5 = 60
check("observatory", score{played={C"5h",C"5d"}, vouchers={"v_telescope","v_observatory"}, cons={"c_mercury"}}, 60)
-- 25. Four of a Kind contains Pair (Jolly yes) but not Two Pair (Mad no): (60+4*9)*(7+8) = 96*15=1440
check("4oak jolly", score{played={C"9h",C"9d",C"9c",C"9s"}, jokers={"j_jolly","j_mad"}}, 1440)
-- 26. Sock and Buskin on pair of kings: (10+10*2+10*2)*2 = 100
check("sock buskin", score{played={C"Kh",C"Kd"}, jokers={"j_sock_and_buskin"}}, 100)
-- 27. Joker Stencil alone (5 slots, 1 used): x(4+1)=5: (5+11)*1*5=80
check("stencil", score{played={C"Ah"}, jokers={"j_stencil"}}, 80)
-- 28. Baseball card + uncommon (Hack is uncommon) : (5+11)*1*1.5=24
check("baseball", score{played={C"Ah"}, jokers={"j_hack","j_baseball"}}, 24)
-- 29. Flush Five: 5x Ah: (160 + 55)*16 = 3440
check("flush five", score{played={C"Ah",C"Ah",C"Ah",C"Ah",C"Ah"}}, 3440)
-- 30. Straight with ace low A2345: (30+11+2+3+4+5)*4 = 220
check("ace low straight", score{played={C"Ah",C"2d",C"3c",C"4s",C"5h"}}, 220)
-- 31. Gold seal gives $3 (score 16) - check money separately
do local s = score{played={C("Ah",nil,nil,"Gold")}}; check("gold seal score", s, 16) end
-- 32. Lucky card w/ Oops x2 sometimes... skip (random)
-- 33. The Duo + Two Pair: (20+5+5+9+9)*2*2 = 232
check("duo two pair", score{played={C"5h",C"5d",C"9c",C"9s",C"2h"}, jokers={"j_duo"}}, 192)
-- 34. Holo joker before main: Joker holo: (5+11)*(1+10+4) = 240
check("holo joker", score{played={C"Ah"}, jokers={{"j_joker","holo"}}}, 240)
-- 35. Pareidolia + Scary Face on a 2: (5+2+30)*1=37
check("pareidolia", score{played={C"2h"}, jokers={"j_pareidolia","j_scary_face"}}, 37)

print(string.format("scoring tests: %d passed, %d failed", pass, fail))

-- ---------- scaling / state jokers and consumables ----------
local p2, f2 = 0, 0
local function ok(name, cond, info) if cond then p2 = p2 + 1 else f2 = f2 + 1; print("FAIL "..name.." "..tostring(info or "")) end end
math.randomseed(5)
start_run("b_red", 1)
select_blind(); BLIND.chips = 1e18
-- Green Joker: +1 per hand, -1 per discard
local g = add_joker("j_green_joker")
HAND.highlighted = {HAND.cards[1]}; play_hand()
ok("green +1", g.ability.mult == 1, g.ability.mult)
HAND.highlighted = {HAND.cards[1]}; play_hand()
ok("green +2", g.ability.mult == 2, g.ability.mult)
HAND.highlighted = {HAND.cards[1]}; discard_hand()
ok("green -1 on discard", g.ability.mult == 1, g.ability.mult)
-- Ice cream decays
local ic = add_joker("j_ice_cream")
HAND.highlighted = {HAND.cards[1]}; play_hand()
ok("ice cream -5", ic.ability.extra.chips == 95, ic.ability.extra.chips)
-- Planet use levels up
local merc = Card.new(P.c_mercury); merc:add_to_deck(); area_add(CONS, merc)
use_consumable(merc)
ok("mercury lvl2", GAME.hands["Pair"].level == 2 and GAME.hands["Pair"].chips == 25 and GAME.hands["Pair"].mult == 3)
-- Tarot: The Empress makes Mult cards
local emp = Card.new(P.c_empress); emp:add_to_deck(); area_add(CONS, emp)
HAND.highlighted = {HAND.cards[1], HAND.cards[2]}
ok("empress usable", can_use_consumable(emp))
use_consumable(emp)
ok("empress applied", HAND.cards[1].key == "m_mult" or HAND.cards[2].key == "m_mult")
-- Strength raises rank
local before = HAND.cards[3].base.id
local st = Card.new(P.c_strength); st:add_to_deck(); area_add(CONS, st)
local tgt = HAND.cards[3]
HAND.highlighted = {tgt}; use_consumable(st)
ok("strength", tgt.base.id == (before == 14 and 2 or before + 1), tgt.base.id)
-- Hanged Man destroys
local n0 = #PLAYING_CARDS
local hm = Card.new(P.c_hanged_man); hm:add_to_deck(); area_add(CONS, hm)
HAND.highlighted = {HAND.cards[1], HAND.cards[2]}; use_consumable(hm)
ok("hanged man", #PLAYING_CARDS == n0 - 2, #PLAYING_CARDS)
-- Cryptid copies
n0 = #PLAYING_CARDS
local cr = Card.new(P.c_cryptid); cr:add_to_deck(); area_add(CONS, cr)
HAND.highlighted = {HAND.cards[1]}; use_consumable(cr)
ok("cryptid", #PLAYING_CARDS == n0 + 2, #PLAYING_CARDS)
-- Black Hole
local bh = Card.new(P.c_black_hole); bh:add_to_deck(); area_add(CONS, bh)
use_consumable(bh)
ok("black hole", GAME.hands["High Card"].level == 2 and GAME.hands["Pair"].level == 3)
-- Selling: sell value and money
local d0 = GAME.dollars
local jj = add_joker("j_joker")
sell_card(jj)
ok("sell joker $1", GAME.dollars == d0 + 1, GAME.dollars - d0)
-- Eternal can't be sold
local et = add_joker("j_joker", nil, true)
ok("eternal unsellable", not can_sell(et))
-- Negative joker adds a slot
local lim = JOKERS.limit
add_joker("j_joker", "negative")
ok("negative slot", JOKERS.limit == lim + 1)
-- Vouchers
local hs = HAND.limit
GAME.used_vouchers.v_paint_brush = true; apply_voucher("v_paint_brush")
ok("paint brush", HAND.limit == hs + 1)
-- Juggler hand size and removal
local jg = add_joker("j_juggler")
ok("juggler +1", HAND.limit == hs + 2)
jg:remove()
ok("juggler removed", HAND.limit == hs + 1)
-- Credit card debt
add_joker("j_credit_card")
ok("credit card", GAME.bankrupt_at == -20)
-- Oops doubles probabilities
add_joker("j_oops")
ok("oops", GAME.probabilities.normal == 2)
-- Blind amounts
ok("ante 8 white", get_blind_amount(8) == 50000)
ok("ante 9", get_blind_amount(9) == 110000, get_blind_amount(9))
ok("ante 10", get_blind_amount(10) == 560000, get_blind_amount(10))
print(string.format("state tests: %d passed, %d failed", p2, f2))
