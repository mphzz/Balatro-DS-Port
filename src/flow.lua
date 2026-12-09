-- =====================================================================
-- flow.lua - run flow: start, blinds, drawing, scoring, discards,
-- end of round, cash out, shop, packs, vouchers, tags.
-- (ports of Game:start_run, new_round, end_round, evaluate_play,
--  evaluate_round, update_shop, Card:open/redeem/apply_to_run, Tag)
-- Pure logic: never draws. The UI reads STATE / EVENTS.
-- =====================================================================

-- STATE: "blind_select" | "playing" | "round_eval" | "shop" | "pack" | "game_over" | "won"
STATE = "menu"
EVENTS = {}          -- queue of UI events (popups / score steps)
SCORE_CHIPS, SCORE_MULT = 0, 0   -- running chips/mult during scoring

function emit(ev)
    if GAME then ev.dollars = GAME.dollars end
    table.insert(EVENTS, ev)
end
function emit_msg(card, text, kind)
    emit({t = "msg", card = card, text = text, kind = kind or "other",
          chips = SCORE_CHIPS, mult = SCORE_MULT})
end

-- =====================================================================
-- Run start
-- =====================================================================
function apply_voucher(key)
    local center = P[key]
    local name, extra = center.name, center.config.extra
    if name == "Overstock" or name == "Overstock Plus" then change_shop_size(1) end
    if name == "Tarot Merchant" or name == "Tarot Tycoon" then GAME.tarot_rate = 4 * extra end
    if name == "Planet Merchant" or name == "Planet Tycoon" then GAME.planet_rate = 4 * extra end
    if name == "Hone" or name == "Glow Up" then GAME.edition_rate = extra end
    if name == "Magic Trick" or name == "Illusion" then GAME.playing_card_rate = extra end
    if name == "Crystal Ball" then CONS.limit = CONS.limit + 1 end
    if name == "Clearance Sale" or name == "Liquidation" then GAME.discount_percent = extra; refresh_costs() end
    if name == "Reroll Surplus" or name == "Reroll Glut" then
        GAME.round_resets.reroll_cost = GAME.round_resets.reroll_cost - extra
        GAME.current_round.reroll_cost = math.max(0, GAME.current_round.reroll_cost - extra)
    end
    if name == "Seed Money" or name == "Money Tree" then GAME.interest_cap = extra end
    if name == "Grabber" or name == "Nacho Tong" then
        GAME.round_resets.hands = GAME.round_resets.hands + extra
        ease_hands_played(extra)
    end
    if name == "Paint Brush" or name == "Palette" then HAND.limit = HAND.limit + 1 end
    if name == "Wasteful" or name == "Recyclomancy" then
        GAME.round_resets.discards = GAME.round_resets.discards + extra
        ease_discard(extra)
    end
    if name == "Antimatter" then JOKERS.limit = JOKERS.limit + 1 end
    if name == "Hieroglyph" or name == "Petroglyph" then
        GAME.round_resets.ante = GAME.round_resets.ante - extra
        GAME.round_resets.blind_ante = GAME.round_resets.blind_ante - extra
        if name == "Hieroglyph" then
            GAME.round_resets.hands = GAME.round_resets.hands - extra
            ease_hands_played(-extra)
        else
            GAME.round_resets.discards = GAME.round_resets.discards - extra
            ease_discard(-extra)
        end
    end
end

function change_shop_size(mod)
    GAME.shop.joker_max = GAME.shop.joker_max + mod
end

local CH_SUIT = {D = "Diamonds", C = "Clubs", H = "Hearts", S = "Spades"}
local CH_RANK = {["2"] = "2", ["3"] = "3", ["4"] = "4", ["5"] = "5", ["6"] = "6", ["7"] = "7", ["8"] = "8",
                 ["9"] = "9", T = "10", J = "Jack", Q = "Queen", K = "King", A = "Ace"}
local CH_RANK_CODE = {}
for k, v in pairs(CH_RANK) do CH_RANK_CODE[v] = k end
local CH_SUIT_CODE = {Diamonds = "D", Clubs = "C", Hearts = "H", Spades = "S"}

function get_challenge(id)
    for _, c in ipairs(CHALLENGES or {}) do if c.id == id then return c end end
end

function start_run(back_key, stake, challenge)
    if challenge then back_key = "b_challenge"; stake = 1 end
    EVENTS = {}
    PENDING_DESTROY = {}
    BLIND = nil
    GAME = init_game_object()
    GAME.stake = stake or 1
    GAME.back_key = back_key
    if GAME.stake >= 2 then GAME.modifiers.no_blind_reward = {Small = true} end
    if GAME.stake >= 3 then GAME.modifiers.scaling = 2 end
    if GAME.stake >= 4 then GAME.modifiers.enable_eternals_in_shop = true end
    if GAME.stake >= 5 then GAME.starting_params.discards = GAME.starting_params.discards - 1 end
    if GAME.stake >= 6 then GAME.modifiers.scaling = 3 end
    if GAME.stake >= 7 then GAME.modifiers.enable_perishables_in_shop = true end
    if GAME.stake >= 8 then GAME.modifiers.enable_rentals_in_shop = true end

    local cfg = P[back_key].config
    local sp = GAME.starting_params
    if cfg.hands then sp.hands = sp.hands + cfg.hands end
    if cfg.dollars then sp.dollars = sp.dollars + cfg.dollars end
    if cfg.remove_faces then sp.no_faces = true end
    if cfg.spectral_rate then GAME.spectral_rate = cfg.spectral_rate end
    if cfg.discards then sp.discards = sp.discards + cfg.discards end
    if cfg.reroll_discount then sp.reroll_cost = sp.reroll_cost - cfg.reroll_discount end
    if cfg.randomize_rank_suit then sp.erratic_suits_and_ranks = true end
    if cfg.joker_slot then sp.joker_slots = sp.joker_slots + cfg.joker_slot end
    if cfg.hand_size then sp.hand_size = sp.hand_size + cfg.hand_size end
    if cfg.ante_scaling then sp.ante_scaling = cfg.ante_scaling end
    if cfg.consumable_slot then sp.consumable_slots = sp.consumable_slots + cfg.consumable_slot end
    if cfg.no_interest then GAME.modifiers.no_interest = true end
    if cfg.extra_hand_bonus then GAME.modifiers.money_per_hand = cfg.extra_hand_bonus end
    if cfg.extra_discard_bonus then GAME.modifiers.money_per_discard = cfg.extra_discard_bonus end

    -- challenge rules (Game:start_run, args.challenge)
    local ch = challenge
    if ch then
        GAME.challenge = ch.id
        GAME.challenge_name = ch.name
        if ch.rules then
            for _, v in ipairs(ch.rules.modifiers or {}) do sp[v.id] = v.value end
            for _, v in ipairs(ch.rules.custom or {}) do
                if v.id == "no_reward" then
                    GAME.modifiers.no_blind_reward = GAME.modifiers.no_blind_reward or {}
                    GAME.modifiers.no_blind_reward.Small = true
                    GAME.modifiers.no_blind_reward.Big = true
                    GAME.modifiers.no_blind_reward.Boss = true
                elseif v.id == "no_reward_specific" then
                    GAME.modifiers.no_blind_reward = GAME.modifiers.no_blind_reward or {}
                    GAME.modifiers.no_blind_reward[v.value] = true
                elseif v.value then
                    GAME.modifiers[v.id] = v.value
                elseif v.id == "no_shop_jokers" then
                    GAME.joker_rate = 0
                else
                    GAME.modifiers[v.id] = true
                end
            end
        end
        local r = ch.restrictions or {}
        for _, v in ipairs(r.banned_cards or {}) do
            GAME.banned_keys[v.id] = true
            for _, vv in ipairs(v.ids or {}) do GAME.banned_keys[vv] = true end
        end
        for _, v in ipairs(r.banned_tags or {}) do GAME.banned_keys[v.id] = true end
        for _, v in ipairs(r.banned_other or {}) do GAME.banned_keys[v.id] = true end
    end

    new_areas(GAME)
    GAME.round_resets.hands = sp.hands
    GAME.round_resets.discards = sp.discards
    GAME.round_resets.reroll_cost = sp.reroll_cost
    GAME.dollars = sp.dollars
    GAME.base_reroll_cost = sp.reroll_cost
    GAME.current_round.reroll_cost = sp.reroll_cost

    -- build the deck
    local de = ch and ch.deck
    if de and de.cards then
        for _, proto in ipairs(de.cards) do
            local c = Card.new(proto.e and P[proto.e] or P.c_base, {suit = CH_SUIT[proto.s], value = CH_RANK[proto.r]})
            if proto.d then c:set_edition({[proto.d] = true}) end
            if proto.g then c:set_seal(proto.g) end
            table.insert(PLAYING_CARDS, c)
            area_add(DECK, c)
        end
    end
    for _, suit in ipairs((de and de.cards) and {} or SUIT_LIST) do
        for _, value in ipairs(VALUE_LIST) do
            local front = {suit = suit, value = value}
            if sp.erratic_suits_and_ranks then front = random_front() end
            local keep = true
            if sp.no_faces and (front.value == "Jack" or front.value == "Queen" or front.value == "King") then keep = false end
            if de then
                local r, s = CH_RANK_CODE[front.value], CH_SUIT_CODE[front.suit]
                if de.yes_ranks and not de.yes_ranks[r] then keep = false end
                if de.no_ranks and de.no_ranks[r] then keep = false end
                if de.yes_suits and not de.yes_suits[s] then keep = false end
                if de.no_suits and de.no_suits[s] then keep = false end
            end
            if keep then
                if back_key == "b_checkered" then
                    if front.suit == "Clubs" then front.suit = "Spades" end
                    if front.suit == "Diamonds" then front.suit = "Hearts" end
                end
                local c = Card.new((de and de.enhancement) and P[de.enhancement] or P.c_base, front)
                if de and de.edition then c:set_edition({[de.edition] = true}) end
                if de and de.gold_seal then c:set_seal(de.gold_seal) end
                table.insert(PLAYING_CARDS, c)
                area_add(DECK, c)
            end
        end
    end
    GAME.starting_deck_size = #PLAYING_CARDS

    if cfg.voucher then GAME.used_vouchers[cfg.voucher] = true; apply_voucher(cfg.voucher) end
    if cfg.vouchers then
        for _, v in ipairs(cfg.vouchers) do GAME.used_vouchers[v] = true; apply_voucher(v) end
    end
    if cfg.consumables then
        for _, k in ipairs(cfg.consumables) do
            local c = Card.new(P[k]); c:add_to_deck(); area_add(CONS, c)
        end
    end
    if ch then
        for _, v in ipairs(ch.vouchers or {}) do
            GAME.used_vouchers[v.id] = true
            apply_voucher(v.id)
        end
        for _, v in ipairs(ch.jokers or {}) do
            local j = add_joker(v.id, v.edition)
            if v.eternal then j:set_eternal(true) end
            if v.pinned then j.ability.pinned = true end
        end
        for _, v in ipairs(ch.consumeables or {}) do
            local c = Card.new(P[v.id]); c:add_to_deck(); area_add(CONS, c)
        end
    end

    reset_idol_card(); reset_mail_rank(); reset_ancient_card(); reset_castle_card()
    GAME.round_resets.blind_choices.Boss = get_new_boss()
    GAME.current_round.voucher = get_next_voucher_key()
    GAME.round_resets.blind_tags.Small = get_next_tag_key()
    GAME.round_resets.blind_tags.Big = get_next_tag_key()
    GAME.blind_on_deck = "Small"
    choose_orbital_hands()
    STATE = "blind_select"
end

function choose_orbital_hands()
    GAME.orbital_choices = {}
    local hands = {}
    for k, v in pairs(GAME.hands) do if v.visible then table.insert(hands, k) end end
    table.sort(hands)
    GAME.orbital_choices.Small = pick(hands)
    GAME.orbital_choices.Big = pick(hands)
end

function reset_blinds()
    GAME.round_resets.blind_states = {Small = "Select", Big = "Upcoming", Boss = "Upcoming"}
    GAME.blind_on_deck = "Small"
    GAME.round_resets.blind_choices.Boss = get_new_boss()
    GAME.round_resets.boss_rerolled = false
    GAME.round_resets.blind_tags.Small = get_next_tag_key()
    GAME.round_resets.blind_tags.Big = get_next_tag_key()
    choose_orbital_hands()
end

function blind_key_on_deck()
    local d = GAME.blind_on_deck
    if d == "Small" then return "bl_small" end
    if d == "Big" then return "bl_big" end
    return GAME.round_resets.blind_choices.Boss
end

-- =====================================================================
-- Tags
-- =====================================================================
function add_tag(key, orbital_hand)
    local tag = {key = key, name = P_TAGS[key].name, config = deep_copy(P_TAGS[key].config),
                 ability = {orbital_hand = orbital_hand}}
    if key == "tag_orbital" and not tag.ability.orbital_hand then
        local hands = {}
        for k, v in pairs(GAME.hands) do if v.visible then table.insert(hands, k) end end
        tag.ability.orbital_hand = pick(hands)
    end
    for _, t in ipairs(shallow_copy(GAME.tags)) do
        tag_apply(t, {type = "tag_add", tag = tag})
    end
    table.insert(GAME.tags, tag)
    emit_msg(nil, "+" .. tag.name, "other")
    return tag
end

local function tag_yep(tag, msg)
    tag.triggered = true
    remove_value(GAME.tags, tag)
    if msg then emit_msg(nil, msg, "other") end
end

-- returns a result for 'eval' / 'store_joker_create' / 'store_joker_modify' etc.
function tag_apply(tag, ctx)
    if tag.triggered or tag.config.type ~= ctx.type then return end
    local n = tag.name
    if ctx.type == "eval" then
        if n == "Investment Tag" and GAME.last_blind_boss then
            tag_yep(tag)
            return {dollars = tag.config.dollars}
        end
    elseif ctx.type == "immediate" then
        if n == "Top-up Tag" then
            for i = 1, tag.config.spawn_jokers do
                if #JOKERS.cards < JOKERS.limit then
                    local c = create_card("Joker", JOKERS, nil, 0)
                    c:add_to_deck(); area_add(JOKERS, c)
                end
            end
            tag_yep(tag, "Top-up!")
        elseif n == "Skip Tag" then
            ease_dollars((GAME.skips or 0) * tag.config.skip_bonus); tag_yep(tag, "Speed!")
        elseif n == "Garbage Tag" then
            ease_dollars((GAME.unused_discards or 0) * tag.config.dollars_per_discard); tag_yep(tag, "Garbage!")
        elseif n == "Handy Tag" then
            ease_dollars((GAME.hands_played or 0) * tag.config.dollars_per_hand); tag_yep(tag, "Handy!")
        elseif n == "Economy Tag" then
            ease_dollars(math.min(tag.config.max, math.max(0, GAME.dollars))); tag_yep(tag, "Economy!")
        elseif n == "Orbital Tag" then
            level_up_hand(nil, tag.ability.orbital_hand, nil, tag.config.levels)
            tag_yep(tag, tag.ability.orbital_hand .. " +3")
        end
    elseif ctx.type == "new_blind_choice" then
        local packs = {["Charm Tag"] = "p_arcana_mega_" .. math.random(1, 2),
                       ["Meteor Tag"] = "p_celestial_mega_" .. math.random(1, 2),
                       ["Ethereal Tag"] = "p_spectral_normal_1",
                       ["Standard Tag"] = "p_standard_mega_1",
                       ["Buffoon Tag"] = "p_buffoon_mega_1"}
        if packs[n] then
            tag_yep(tag)
            local card = Card.new(P[packs[n]])
            card.cost = 0
            card.from_tag = true
            open_pack(card, "blind_select")
            return true
        end
        if n == "Boss Tag" then
            tag_yep(tag)
            reroll_boss(true)
            return true
        end
    elseif ctx.type == "voucher_add" then
        if n == "Voucher Tag" then
            tag_yep(tag)
            local key = get_next_voucher_key()
            local c = Card.new(P[key])
            c.shop_voucher = false
            area_add(SHOP.vouchers, c)
        end
    elseif ctx.type == "tag_add" then
        if n == "Double Tag" and ctx.tag.key ~= "tag_double" then
            tag_yep(tag, "Double!")
            local t = {key = ctx.tag.key, name = ctx.tag.name, config = deep_copy(ctx.tag.config),
                       ability = deep_copy(ctx.tag.ability)}
            table.insert(GAME.tags, t)
        end
    elseif ctx.type == "round_start_bonus" then
        if n == "Juggle Tag" then
            HAND.limit = HAND.limit + tag.config.h_size
            GAME.round_resets.temp_handsize = (GAME.round_resets.temp_handsize or 0) + tag.config.h_size
            tag_yep(tag, "Juggle!")
        end
    elseif ctx.type == "store_joker_create" then
        local card = nil
        if n == "Rare Tag" then
            local owned = {}
            local count = 0
            for _, v in ipairs(JOKERS.cards) do
                if v.config_center.rarity == 3 and not owned[v.key] then owned[v.key] = true; count = count + 1 end
            end
            if #RARITY_POOLS[3] > count then
                card = create_card("Joker", "shop", nil, 1)
                card.ability.couponed = true; card:set_cost()
                tag_yep(tag)
            end
        elseif n == "Uncommon Tag" then
            card = create_card("Joker", "shop", nil, 0.9)
            card.ability.couponed = true; card:set_cost()
            tag_yep(tag)
        end
        return card
    elseif ctx.type == "shop_start" then
        if n == "D6 Tag" and not GAME.shop_d6ed then
            GAME.shop_d6ed = true
            GAME.round_resets.temp_reroll_cost = 0
            calculate_reroll_cost(true)
            tag_yep(tag, "D6!")
        end
    elseif ctx.type == "store_joker_modify" then
        local c = ctx.card
        if not c.edition and c.ability.set == "Joker" then
            local eds = {["Foil Tag"] = "foil", ["Holographic Tag"] = "holo",
                         ["Polychrome Tag"] = "polychrome", ["Negative Tag"] = "negative"}
            if eds[n] then
                c:set_edition({[eds[n]] = true})
                c.ability.couponed = true
                c:set_cost()
                tag_yep(tag)
                return true
            end
        end
    elseif ctx.type == "shop_final_pass" then
        if n == "Coupon Tag" and SHOP and not GAME.shop_free then
            GAME.shop_free = true
            for _, v in ipairs(SHOP.jokers.cards) do v.ability.couponed = true; v:set_cost() end
            for _, v in ipairs(SHOP.boosters.cards) do v.ability.couponed = true; v:set_cost() end
            tag_yep(tag, "Coupon!")
        end
    end
end

function tags_apply_all(type_, extra)
    local res = nil
    for _, t in ipairs(shallow_copy(GAME.tags)) do
        local ctx = {type = type_}
        if extra then for k, v in pairs(extra) do ctx[k] = v end end
        local r = tag_apply(t, ctx)
        if r and type_ == "new_blind_choice" then return r end
        if r then res = r end
    end
    return res
end

-- =====================================================================
-- Blind select
-- =====================================================================
function select_blind()
    local key = blind_key_on_deck()
    GAME.round = GAME.round + 1
    GAME.round_resets.blind = key
    GAME.round_resets.blind_states[GAME.blind_on_deck] = "Current"
    new_round()
end

function skip_blind()
    if GAME.blind_on_deck == "Boss" then return end
    local tagkey = GAME.round_resets.blind_tags[GAME.blind_on_deck]
    local orbital = GAME.orbital_choices and GAME.orbital_choices[GAME.blind_on_deck]
    GAME.skips = (GAME.skips or 0) + 1
    GAME.round_resets.blind_states[GAME.blind_on_deck] = "Skipped"
    GAME.blind_on_deck = (GAME.blind_on_deck == "Small") and "Big" or "Boss"
    GAME.round_resets.blind_states[GAME.blind_on_deck] = "Select"
    if tagkey then add_tag(tagkey, orbital) end
    update_joker_values()
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do j:calculate_joker({skip_blind = true}) end
    tags_apply_all("immediate")
    tags_apply_all("new_blind_choice")
end

function can_reroll_boss()
    return (GAME.dollars - GAME.bankrupt_at) - 10 >= 0 and
        (GAME.used_vouchers.v_retcon or (GAME.used_vouchers.v_directors_cut and not GAME.round_resets.boss_rerolled))
end

function reroll_boss(from_tag)
    GAME.round_resets.boss_rerolled = true
    if not from_tag then ease_dollars(-10) end
    GAME.round_resets.blind_choices.Boss = get_new_boss()
end

-- =====================================================================
-- Rounds
-- =====================================================================
function new_round()
    local cr = GAME.current_round
    cr.discards_left = math.max(0, GAME.round_resets.discards + GAME.round_bonus.discards)
    cr.hands_left = math.max(1, GAME.round_resets.hands + GAME.round_bonus.next_hands)
    cr.hands_played = 0
    cr.discards_used = 0
    cr.reroll_cost_increase = 0
    cr.used_packs = {}
    for _, h in pairs(GAME.hands) do h.played_this_round = 0 end
    for _, c in ipairs(PLAYING_CARDS) do c.ability.wheel_flipped = nil end
    cr.free_rerolls = #find_joker("Chaos the Clown")
    calculate_reroll_cost(true)
    GAME.round_bonus.next_hands = 0
    GAME.round_bonus.discards = 0
    GAME.chips = 0

    set_blind(GAME.round_resets.blind)
    update_joker_values()
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do
        j:calculate_joker({setting_blind = true, blind = BLIND})
    end
    flush_destroy()
    tags_apply_all("round_start_bonus")
    shuffle(DECK.cards)
    STATE = "playing"
    GAME.first_hand_drawn = false
    draw_to_hand()
end

function hand_space_limit()
    local neg = 0
    for _, c in ipairs(HAND.cards) do if c.edition and c.edition.negative then neg = neg + 1 end end
    local lux = 0
    if GAME.modifiers.minus_hand_size_per_X_dollar then
        lux = math.floor(GAME.dollars / GAME.modifiers.minus_hand_size_per_X_dollar)
    end
    return HAND.limit + neg - lux
end

function draw_to_hand(n)
    local space = n or math.min(#DECK.cards, hand_space_limit() - #HAND.cards)
    if BLIND and BLIND.name == "The Serpent" and not BLIND.disabled and
        (GAME.current_round.hands_played > 0 or GAME.current_round.discards_used > 0) then
        space = math.min(#DECK.cards, 3)
    end
    for i = 1, space do
        local c = table.remove(DECK.cards)
        if not c then break end
        c.area = HAND
        table.insert(HAND.cards, c)
        c.facing_back = nil
        if STATE == "playing" and blind_stay_flipped(c) then c.facing_back = true end
        if GAME.modifiers.flipped_cards and pseudorandom("flipped_card") < 1 / GAME.modifiers.flipped_cards then
            c.facing_back = true
        end
    end
    sort_hand()
    if STATE == "playing" then
        blind_drawn_to_hand()
        if not GAME.first_hand_drawn then
            GAME.first_hand_drawn = true
            for _, j in ipairs(shallow_copy(JOKERS.cards)) do
                j:calculate_joker({first_hand_drawn = true})
            end
            sort_hand()
        end
        if #HAND.cards == 0 and #DECK.cards == 0 then
            end_round()
        end
    end
end

SORT_MODE = "rank"
function sort_hand()
    table.sort(HAND.cards, function(a, b)
        if SORT_MODE == "suit" then
            local sa, sb = a:get_nominal("suit"), b:get_nominal("suit")
            if sa ~= sb then return sa > sb end
            return a.sort_id < b.sort_id
        end
        local na, nb = a:get_nominal(), b:get_nominal()
        if na ~= nb then return na > nb end
        return a.sort_id < b.sort_id
    end)
end

-- =====================================================================
-- Playing a hand (play_cards_from_highlighted + evaluate_play)
-- =====================================================================
function can_play()
    return STATE == "playing" and #HAND.highlighted > 0 and #HAND.highlighted <= 5 and
        GAME.current_round.hands_left > 0
end

function play_hand()
    if not can_play() then return end
    EVENTS = {}
    BLIND.triggered = false
    for _, c in ipairs(PLAYING_CARDS) do c.ability.forced_selection = nil end
    ease_hands_played(-1)
    PLAY.cards = {}
    for _, c in ipairs(HAND.highlighted) do
        remove_value(HAND.cards, c)
        c.base.times_played = c.base.times_played + 1
        c.ability.played_this_ante = true
        c.area = PLAY
        c.facing_back = nil
        table.insert(PLAY.cards, c)
    end
    HAND.highlighted = {}
    blind_press_play()
    evaluate_play()
    -- played cards to discard pile
    for _, c in ipairs(PLAY.cards) do
        if not c.shattered and not c.destroyed then
            c.area = DISCARD
            table.insert(DISCARD.cards, c)
        end
    end
    PLAY.cards = {}
    GAME.hands_played = GAME.hands_played + 1
    GAME.current_round.hands_played = GAME.current_round.hands_played + 1
    flush_destroy()
    after_hand()
end

-- what happens after a hand resolves (G.STATES.DRAW_TO_HAND logic)
function after_hand()
    if GAME.chips >= BLIND.chips then
        end_round()
    elseif GAME.current_round.hands_left < 1 then
        end_round()
    else
        draw_to_hand()
    end
end

local function score_ev(card, area, text, kind)
    emit({t = "score", card = card, area = area, text = text, kind = kind,
          chips = SCORE_CHIPS, mult = SCORE_MULT})
end

local function mod_mult(m) return m end
local function mod_chips(c)
    if GAME.modifiers.chips_dollar_cap then c = math.min(c, math.max(GAME.dollars, 0)) end
    return c
end

function evaluate_play()
    local text, disp_text, poker_hands, scoring_hand = get_poker_hand_info(PLAY.cards)
    local h = GAME.hands[text]
    h.played = h.played + 1
    h.played_this_round = h.played_this_round + 1
    GAME.last_hand_played = text
    h.visible = true
    scoring_hand = get_scoring_hand(PLAY.cards, scoring_hand)
    GAME.last_scoring = scoring_hand
    emit({t = "hand", name = disp_text, hand = text, level = h.level, chips = h.chips, mult = h.mult,
          scoring = scoring_hand})

    local mult, hand_chips = 0, 0
    local jok = shallow_copy(JOKERS.cards)
    update_joker_values()
    if not blind_debuff_hand(PLAY.cards, poker_hands, text) then
        mult = mod_mult(h.mult)
        hand_chips = mod_chips(h.chips)
        SCORE_CHIPS, SCORE_MULT = hand_chips, mult

        -- before
        for i = 1, #jok do
            local eff = jok[i]:calculate_joker({cardarea = "jokers", full_hand = PLAY.cards,
                scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands, before = true})
            if eff then
                if eff.level_up then level_up_hand(jok[i], text) end
                if eff.message then emit_msg(eff.card or jok[i], eff.message, "other") end
            end
        end
        mult = mod_mult(h.mult)
        hand_chips = mod_chips(h.chips)
        local modded
        mult, hand_chips, modded = blind_modify_hand(PLAY.cards, poker_hands, text, mult, hand_chips)
        SCORE_CHIPS, SCORE_MULT = hand_chips, mult
        emit({t = "base", chips = hand_chips, mult = mult})

        -- scoring cards
        for i = 1, #scoring_hand do
            local card = scoring_hand[i]
            if card.debuff then
                BLIND.triggered = true
                score_ev(card, "play", "Debuffed", "other")
            else
                local reps = {1}
                local seal = card:calculate_seal({repetition = true})
                if seal then for r = 1, seal.repetitions do table.insert(reps, seal) end end
                for j = 1, #jok do
                    local ev = jok[j]:calculate_joker({cardarea = "play", full_hand = PLAY.cards,
                        scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands,
                        other_card = card, repetition = true})
                    if ev and ev.repetitions then
                        for r = 1, ev.repetitions do table.insert(reps, ev) end
                    end
                end
                for j = 1, #reps do
                    if reps[j] ~= 1 then score_ev(card, "play", "Again!", "other") end
                    local effects = {}
                    -- the card itself (eval_card for G.play)
                    local base = {}
                    local c_ch = card:get_chip_bonus(); if c_ch > 0 then base.chips = c_ch end
                    local c_m = card:get_chip_mult(); if c_m > 0 then base.mult = c_m end
                    local c_x = card:get_chip_x_mult(); if c_x > 0 then base.x_mult = c_x end
                    local c_d = card:get_p_dollars(); if c_d > 0 then base.p_dollars = c_d end
                    base.edition = card:get_edition()
                    table.insert(effects, base)
                    for k = 1, #jok do
                        local ev = jok[k]:calculate_joker({cardarea = "play", full_hand = PLAY.cards,
                            scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands,
                            other_card = card, individual = true})
                        if ev then table.insert(effects, ev) end
                    end
                    card.lucky_trigger = nil
                    for _, e in ipairs(effects) do
                        local src = e.card or card
                        if e.chips then
                            hand_chips = mod_chips(hand_chips + e.chips); SCORE_CHIPS = hand_chips
                            score_ev(src, src == card and "play" or "joker", "+" .. e.chips, "chips")
                        end
                        if e.mult then
                            mult = mod_mult(mult + e.mult); SCORE_MULT = mult
                            score_ev(src, src == card and "play" or "joker", "+" .. e.mult .. " Mult", "mult")
                        end
                        if e.p_dollars then
                            ease_dollars(e.p_dollars)
                            score_ev(card, "play", "+$" .. e.p_dollars, "money")
                        end
                        if e.dollars then
                            ease_dollars(e.dollars)
                            score_ev(src, "joker", "+$" .. e.dollars, "money")
                        end
                        if e.extra then
                            if e.extra.mult_mod then mult = mod_mult(mult + e.extra.mult_mod) end
                            if e.extra.chip_mod then hand_chips = mod_chips(hand_chips + e.extra.chip_mod) end
                            SCORE_CHIPS, SCORE_MULT = hand_chips, mult
                            if e.extra.message then score_ev(src, "joker", e.extra.message, "other") end
                        end
                        if e.x_mult then
                            mult = mod_mult(mult * e.x_mult); SCORE_MULT = mult
                            score_ev(src, src == card and "play" or "joker", "X" .. e.x_mult .. " Mult", "xmult")
                        end
                        if e.edition then
                            hand_chips = mod_chips(hand_chips + (e.edition.chip_mod or 0))
                            mult = mult + (e.edition.mult_mod or 0)
                            mult = mod_mult(mult * (e.edition.x_mult_mod or 1))
                            SCORE_CHIPS, SCORE_MULT = hand_chips, mult
                            local t = (e.edition.chip_mod and ("+" .. e.edition.chip_mod)) or
                                (e.edition.mult_mod and ("+" .. e.edition.mult_mod .. " Mult")) or
                                (e.edition.x_mult_mod and ("X" .. e.edition.x_mult_mod .. " Mult"))
                            score_ev(card, "play", t, e.edition.chip_mod and "chips" or (e.edition.x_mult_mod and "xmult" or "mult"))
                        end
                    end
                end
            end
        end

        -- held in hand
        for i = 1, #HAND.cards do
            local card = HAND.cards[i]
            local reps = {1}
            local j = 1
            while j <= #reps do
                if reps[j] ~= 1 then score_ev(card, "hand", "Again!", "other") end
                local effects = {}
                local base = {}
                local hm = card:get_chip_h_mult(); if hm > 0 then base.h_mult = hm end
                local hx = card:get_chip_h_x_mult(); if hx > 0 then base.x_mult = hx end
                table.insert(effects, base)
                for k = 1, #jok do
                    local ev = jok[k]:calculate_joker({cardarea = "hand", full_hand = PLAY.cards,
                        scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands,
                        other_card = card, individual = true})
                    if ev then table.insert(effects, ev) end
                end
                if reps[j] == 1 then
                    local seal = card:calculate_seal({repetition = true})
                    if seal and (next(effects[1]) or #effects > 1) then
                        for r = 1, seal.repetitions do table.insert(reps, seal) end
                    end
                    for k = 1, #jok do
                        local ev = jok[k]:calculate_joker({cardarea = "hand", full_hand = PLAY.cards,
                            scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands,
                            other_card = card, repetition = true, card_effects = effects})
                        if ev and ev.repetitions then
                            for r = 1, ev.repetitions do table.insert(reps, ev) end
                        end
                    end
                end
                for _, e in ipairs(effects) do
                    local src = e.card or card
                    if e.dollars then
                        ease_dollars(e.dollars)
                        score_ev(src, e.card and "joker" or "hand", "+$" .. e.dollars, "money")
                    end
                    if e.h_mult then
                        mult = mod_mult(mult + e.h_mult); SCORE_MULT = mult
                        score_ev(card, "hand", "+" .. e.h_mult .. " Mult", "mult")
                    end
                    if e.x_mult then
                        mult = mod_mult(mult * e.x_mult); SCORE_MULT = mult
                        score_ev(card, "hand", "X" .. e.x_mult .. " Mult", "xmult")
                    end
                    if e.message and not e.h_mult and not e.x_mult and not e.dollars then
                        score_ev(src, "joker", e.message, "other")
                    end
                end
                j = j + 1
            end
        end

        -- jokers + consumables (Observatory)
        local all = shallow_copy(jok)
        for _, c in ipairs(CONS.cards) do table.insert(all, c) end
        for i = 1, #all do
            local _card = all[i]
            local ed = (_card.ability.set == "Joker") and _card:get_edition() or nil
            if ed then
                if ed.chip_mod then
                    hand_chips = mod_chips(hand_chips + ed.chip_mod); SCORE_CHIPS = hand_chips
                    score_ev(_card, "joker", "+" .. ed.chip_mod, "chips")
                end
                if ed.mult_mod then
                    mult = mod_mult(mult + ed.mult_mod); SCORE_MULT = mult
                    score_ev(_card, "joker", "+" .. ed.mult_mod .. " Mult", "mult")
                end
            end
            local eff = _card:calculate_joker({cardarea = "jokers", full_hand = PLAY.cards,
                scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands, joker_main = true})
            if eff then
                local src = eff.card or _card
                if eff.mult_mod then mult = mod_mult(mult + eff.mult_mod) end
                if eff.chip_mod then hand_chips = mod_chips(hand_chips + eff.chip_mod) end
                if eff.Xmult_mod then mult = mod_mult(mult * eff.Xmult_mod) end
                SCORE_CHIPS, SCORE_MULT = hand_chips, mult
                local kind = eff.Xmult_mod and "xmult" or (eff.chip_mod and "chips") or (eff.mult_mod and "mult")
                    or (eff.dollars and "money") or "other"
                if eff.message then score_ev(src, "joker", eff.message, kind) end
            end
            for _, v in ipairs(jok) do
                local e2 = v:calculate_joker({full_hand = PLAY.cards, scoring_hand = scoring_hand,
                    scoring_name = text, poker_hands = poker_hands, other_joker = _card})
                if e2 then
                    if e2.mult_mod then mult = mod_mult(mult + e2.mult_mod) end
                    if e2.chip_mod then hand_chips = mod_chips(hand_chips + e2.chip_mod) end
                    if e2.Xmult_mod then mult = mod_mult(mult * e2.Xmult_mod) end
                    SCORE_CHIPS, SCORE_MULT = hand_chips, mult
                    if e2.message then score_ev(v, "joker", e2.message, e2.Xmult_mod and "xmult" or "mult") end
                end
            end
            if ed and ed.x_mult_mod then
                mult = mod_mult(mult * ed.x_mult_mod); SCORE_MULT = mult
                score_ev(_card, "joker", "X" .. ed.x_mult_mod .. " Mult", "xmult")
            end
        end

        -- deck effect (Plasma)
        if GAME.back_key == "b_plasma" then
            local tot = hand_chips + mult
            hand_chips = math.floor(tot / 2)
            mult = math.floor(tot / 2)
            SCORE_CHIPS, SCORE_MULT = hand_chips, mult
            emit({t = "msg", card = nil, text = "Balanced", kind = "other", chips = hand_chips, mult = mult})
        end

        -- destroyed cards (Sixth Sense, Glass)
        local destroyed = {}
        for i = 1, #scoring_hand do
            local c = scoring_hand[i]
            local d = nil
            for j = 1, #jok do
                d = jok[j]:calculate_joker({destroying_card = c, full_hand = PLAY.cards})
                if d then break end
            end
            if c.ability.name == "Glass Card" and not c.debuff and
                pseudorandom("glass") < GAME.probabilities.normal / c.ability.extra then
                d = true
            end
            if d then
                if c.ability.name == "Glass Card" then c.shattered = true end
                c.destroyed = true
                table.insert(destroyed, c)
            end
        end
        if #destroyed > 0 then
            for j = 1, #jok do
                jok[j]:calculate_joker({cardarea = "jokers", remove_playing_cards = true, removed = destroyed})
            end
            local glass = {}
            for _, v in ipairs(destroyed) do if v.shattered then table.insert(glass, v) end end
            for _, v in ipairs(destroyed) do
                score_ev(v, "play", v.shattered and "Shattered!" or "Destroyed!", "other")
                remove_value(PLAYING_CARDS, v)
            end
        end
    else
        mult, hand_chips = 0, 0
        SCORE_CHIPS, SCORE_MULT = 0, 0
        emit({t = "msg", card = nil, text = "Not Allowed!", kind = "other", chips = 0, mult = 0})
        for j = 1, #jok do
            local eff = jok[j]:calculate_joker({cardarea = "jokers", full_hand = PLAY.cards,
                scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands, debuffed_hand = true})
            if eff and eff.message then score_ev(jok[j], "joker", eff.message, "money") end
        end
    end

    local total = math.floor(hand_chips * mult)
    if GAME.modifiers.debuff_played_cards then
        for _, c in ipairs(scoring_hand) do c.ability.perma_debuff = true; c.debuff = true end
    end
    GAME.chips = GAME.chips + total
    GAME.last_hand_score = total
    emit({t = "final", score = total, chips = hand_chips, mult = mult, round_score = GAME.chips})
    SCORE_CHIPS, SCORE_MULT = 0, 0

    for j = 1, #jok do
        local eff = jok[j]:calculate_joker({cardarea = "jokers", full_hand = PLAY.cards,
            scoring_hand = scoring_hand, scoring_name = text, poker_hands = poker_hands, after = true})
        if eff and eff.message then emit_msg(eff.card or jok[j], eff.message, "other") end
    end
end

-- =====================================================================
-- Discarding
-- =====================================================================
function can_discard()
    return STATE == "playing" and #HAND.highlighted > 0 and GAME.current_round.discards_left > 0
end

-- cards: list to discard; hook=true when The Hook does it
function discard_cards(cards, hook)
    for _, c in ipairs(PLAYING_CARDS) do c.ability.forced_selection = nil end
    if #cards == 0 then return end
    local jok = shallow_copy(JOKERS.cards)
    for j = 1, #jok do
        jok[j]:calculate_joker({pre_discard = true, full_hand = cards, hook = hook})
    end
    local destroyed = {}
    for i = 1, #cards do
        local c = cards[i]
        c:calculate_seal({discard = true})
        local removed = false
        for j = 1, #jok do
            local ev = jok[j]:calculate_joker({discard = true, other_card = c, full_hand = cards})
            if ev then
                if ev.remove then removed = true end
                if ev.message then emit_msg(ev.card or jok[j], ev.message, "other") end
            end
        end
        remove_value(HAND.cards, c)
        remove_value(HAND.highlighted, c)
        if removed then
            if c.ability.name == "Glass Card" then c.shattered = true end
            c.destroyed = true
            table.insert(destroyed, c)
        else
            c.ability.discarded = true
            c.area = DISCARD
            c.facing_back = nil
            table.insert(DISCARD.cards, c)
        end
    end
    if #destroyed > 0 then
        for j = 1, #jok do
            jok[j]:calculate_joker({cardarea = "jokers", remove_playing_cards = true, removed = destroyed})
        end
        for _, c in ipairs(destroyed) do c:remove() end
    end
    if not hook then
        if GAME.modifiers.discard_cost then ease_dollars(-GAME.modifiers.discard_cost) end
        ease_discard(-1)
        GAME.current_round.discards_used = GAME.current_round.discards_used + 1
    end
    flush_destroy()
end

function discard_hand()
    if not can_discard() then return end
    EVENTS = {}
    discard_cards(shallow_copy(HAND.highlighted))
    HAND.highlighted = {}
    draw_to_hand()
end

-- =====================================================================
-- End of round
-- =====================================================================
function end_round()
    local game_over = true
    local game_won = false
    if GAME.chips - BLIND.chips >= 0 then game_over = false end
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do
        local ev = j:calculate_joker({end_of_round = true, game_over = game_over})
        if ev then
            if ev.saved then game_over = false end
            if ev.message then emit_msg(j, ev.message, "other") end
        end
        j:calculate_rental()
        j:calculate_perishable()
    end
    flush_destroy()
    if GAME.round_resets.ante == GAME.win_ante and blind_type() == "Boss" then
        game_won = true
    end
    if game_over then
        STATE = "game_over"
        return
    end
    GAME.unused_discards = (GAME.unused_discards or 0) + GAME.current_round.discards_left
    if blind_type() == "Boss" then
        local best, played, order = "High Card", -1, 100
        for k, v in pairs(GAME.hands) do
            if v.played > played or (v.played == played and order > v.order) then
                played = v.played; best = k; order = v.order
            end
        end
        GAME.current_round.most_played_poker_hand = best
    end

    -- held-in-hand end of round effects (Gold cards, Blue seals) + Mime / Red seal
    for i = 1, #HAND.cards do
        local card = HAND.cards[i]
        local reps = {1}
        local j = 1
        while j <= #reps do
            local effects = {card:get_end_of_round_effect()}
            for _, jk in ipairs(JOKERS.cards) do
                local ev = jk:calculate_joker({cardarea = "hand", other_card = card, individual = true, end_of_round = true})
                if ev then table.insert(effects, ev) end
            end
            if reps[j] == 1 then
                local seal = card:calculate_seal({repetition = true})
                if seal and (next(effects[1]) or #effects > 1) then
                    for r = 1, seal.repetitions do table.insert(reps, seal) end
                end
                for _, jk in ipairs(JOKERS.cards) do
                    local ev = jk:calculate_joker({cardarea = "hand", other_card = card, repetition = true,
                        end_of_round = true, card_effects = effects})
                    if ev and ev.repetitions then for r = 1, ev.repetitions do table.insert(reps, ev) end end
                end
            end
            for _, e in ipairs(effects) do
                if e.h_dollars then
                    ease_dollars(e.h_dollars)
                    emit_msg(card, "+$" .. e.h_dollars, "money")
                end
            end
            j = j + 1
        end
    end

    -- hand + discard back into the deck
    for _, c in ipairs(HAND.cards) do c.area = DECK; c.facing_back = nil; table.insert(DECK.cards, c) end
    HAND.cards = {}; HAND.highlighted = {}
    for _, c in ipairs(DISCARD.cards) do c.area = DECK; table.insert(DECK.cards, c) end
    DISCARD.cards = {}

    GAME.last_blind_boss = BLIND.boss
    GAME.last_blind_key = BLIND.key
    GAME.cash_out = evaluate_round()
    local was_boss = (blind_type() == "Boss")
    local bt = blind_type()
    blind_defeat()

    if bt == "Small" then
        GAME.round_resets.blind_states.Small = "Defeated"
        GAME.blind_on_deck = "Big"
    elseif bt == "Big" then
        GAME.round_resets.blind_states.Big = "Defeated"
        GAME.blind_on_deck = "Boss"
    else
        GAME.current_round.voucher = get_next_voucher_key()
        GAME.round_resets.blind_states.Boss = "Defeated"
        if GAME.modifiers.set_eternal_ante and GAME.round_resets.ante == GAME.modifiers.set_eternal_ante then
            for _, j in ipairs(JOKERS.cards) do j:set_eternal(true) end
        end
        if GAME.modifiers.set_joker_slots_ante and GAME.round_resets.ante == GAME.modifiers.set_joker_slots_ante then
            JOKERS.limit = 0
        end
        for _, c in ipairs(PLAYING_CARDS) do c.ability.played_this_ante = nil end
        GAME.round_resets.ante = GAME.round_resets.ante + 1
        GAME.round_resets.blind_ante = GAME.round_resets.ante
        GAME.voucher_restock = nil
        GAME.need_reset_blinds = true
    end
    if GAME.round_resets.temp_handsize then
        HAND.limit = HAND.limit - GAME.round_resets.temp_handsize
        GAME.round_resets.temp_handsize = nil
    end
    if GAME.round_resets.temp_reroll_cost then
        GAME.round_resets.temp_reroll_cost = nil
        calculate_reroll_cost(true)
    end
    reset_idol_card(); reset_mail_rank(); reset_ancient_card(); reset_castle_card()
    for _, c in ipairs(PLAYING_CARDS) do c.ability.discarded = nil; c.ability.forced_selection = nil end

    if game_won and not GAME.won then
        GAME.won = true
        STATE = "won"
        return
    end
    STATE = "round_eval"
end

-- builds the cash-out rows; returns {rows = {{label, amount}}, total}
function evaluate_round()
    local rows, total = {}, 0
    local function add(label, amt)
        if amt and amt ~= 0 then table.insert(rows, {label, amt}); total = total + amt end
    end
    if GAME.chips - BLIND.chips >= 0 then add("Blind Reward", BLIND.dollars) end
    if GAME.back_key == "b_anaglyph" and BLIND.boss then add_tag("tag_double") end
    if GAME.current_round.hands_left > 0 and not GAME.modifiers.no_extra_hand_money then
        add("Remaining Hands", GAME.current_round.hands_left * (GAME.modifiers.money_per_hand or 1))
    end
    if GAME.current_round.discards_left > 0 and GAME.modifiers.money_per_discard then
        add("Remaining Discards", GAME.current_round.discards_left * GAME.modifiers.money_per_discard)
    end
    for _, j in ipairs(JOKERS.cards) do
        local r = j:calculate_dollar_bonus()
        if r then add(j.ability.name, r) end
    end
    GAME.last_blind_boss = BLIND.boss
    for _, t in ipairs(shallow_copy(GAME.tags)) do
        local r = tag_apply(t, {type = "eval"})
        if r then add(t.name, r.dollars) end
    end
    if GAME.dollars >= 5 and not GAME.modifiers.no_interest then
        add("Interest", GAME.interest_amount * math.min(math.floor(GAME.dollars / 5), GAME.interest_cap / 5))
    end
    return {rows = rows, total = total}
end

function cash_out()
    ease_dollars(GAME.cash_out.total)
    GAME.cash_out = nil
    shuffle(DECK.cards)
    GAME.current_round.jokers_purchased = 0
    GAME.current_round.discards_left = math.max(0, GAME.round_resets.discards + GAME.round_bonus.discards)
    GAME.current_round.hands_left = math.max(1, GAME.round_resets.hands + GAME.round_bonus.next_hands)
    GAME.shop_free = nil
    GAME.shop_d6ed = nil
    GAME.chips = 0
    if GAME.need_reset_blinds then
        GAME.need_reset_blinds = nil
        reset_blinds()
    end
    open_shop()
end

-- =====================================================================
-- Shop
-- =====================================================================
function create_card_for_shop()
    local forced = nil
    for _, t in ipairs(shallow_copy(GAME.tags)) do
        if not forced then
            forced = tag_apply(t, {type = "store_joker_create"})
            if forced then
                for _, t2 in ipairs(shallow_copy(GAME.tags)) do
                    if tag_apply(t2, {type = "store_joker_modify", card = forced}) then break end
                end
                return forced
            end
        end
    end
    local total = GAME.joker_rate + GAME.tarot_rate + GAME.planet_rate + GAME.playing_card_rate + GAME.spectral_rate
    local polled = pseudorandom("cdt") * total
    local check = 0
    local types = {
        {"Joker", GAME.joker_rate}, {"Tarot", GAME.tarot_rate}, {"Planet", GAME.planet_rate},
        {(GAME.used_vouchers.v_illusion and pseudorandom("illusion") > 0.6) and "Enhanced" or "Base", GAME.playing_card_rate},
        {"Spectral", GAME.spectral_rate},
    }
    for _, v in ipairs(types) do
        if polled > check and polled <= check + v[2] then
            local card = create_card(v[1], "shop")
            for _, t in ipairs(shallow_copy(GAME.tags)) do
                if tag_apply(t, {type = "store_joker_modify", card = card}) then break end
            end
            if (v[1] == "Base" or v[1] == "Enhanced") and GAME.used_vouchers.v_illusion and pseudorandom("illusion") > 0.8 then
                local p = pseudorandom("illusion")
                local ed = {}
                if p > 1 - 0.15 then ed.polychrome = true elseif p > 0.5 then ed.holo = true else ed.foil = true end
                card:set_edition(ed)
            end
            return card
        end
        check = check + v[2]
    end
    return create_card("Joker", "shop")
end

function get_pack()
    if not GAME.first_shop_buffoon and not GAME.banned_keys["p_buffoon_normal_1"] then
        GAME.first_shop_buffoon = true
        return P["p_buffoon_normal_" .. math.random(1, 2)]
    end
    local cume = 0
    for _, v in ipairs(POOLS.Booster) do if not GAME.banned_keys[v.key] then cume = cume + (v.weight or 1) end end
    local poll = pseudorandom("pack") * cume
    local it = 0
    for _, v in ipairs(POOLS.Booster) do
        if not GAME.banned_keys[v.key] then
            it = it + (v.weight or 1)
            if it >= poll and it - (v.weight or 1) <= poll then return v end
        end
    end
    return POOLS.Booster[1]
end

local function new_area(limit) return {cards = {}, limit = limit or 999, highlighted = {}} end

function open_shop()
    STATE = "shop"
    SHOP = {jokers = new_area(), vouchers = new_area(), boosters = new_area()}
    tags_apply_all("shop_start")
    TEMP_CREATED = SHOP.jokers
    for i = 1, GAME.shop.joker_max do
        local c = create_card_for_shop()
        if not index_of(SHOP.jokers.cards, c) then table.insert(SHOP.jokers.cards, c) end
        c.area = SHOP.jokers
    end
    TEMP_CREATED = nil
    if GAME.current_round.voucher and P[GAME.current_round.voucher] then
        local c = Card.new(P[GAME.current_round.voucher])
        c.shop_voucher = true
        area_add(SHOP.vouchers, c)
    end
    tags_apply_all("voucher_add")
    for i = 1, 2 do
        local cr = GAME.current_round
        cr.used_packs = cr.used_packs or {}
        if not cr.used_packs[i] then cr.used_packs[i] = get_pack().key end
        if cr.used_packs[i] ~= "USED" then
            local c = Card.new(P[cr.used_packs[i]])
            c.ability.booster_pos = i
            area_add(SHOP.boosters, c)
        end
    end
    tags_apply_all("shop_final_pass")
end

function can_afford(cost)
    return GAME.dollars - GAME.bankrupt_at - cost >= 0
end

function has_buy_space(card)
    if card.ability.set == "Joker" then
        return #JOKERS.cards < JOKERS.limit + ((card.edition and card.edition.negative) and 1 or 0)
    end
    if card.ability.consumeable then
        return #CONS.cards < CONS.limit + ((card.edition and card.edition.negative) and 1 or 0)
    end
    return true
end

-- buy a shop joker/consumable/playing card. use_now: buy & use consumable
function buy_card(card, use_now)
    if not can_afford(card.cost) then return false, "Not enough money" end
    if not use_now and not has_buy_space(card) then return false, "No space" end
    EVENTS = {}
    area_remove(card.area, card)
    ease_dollars(-card.cost)
    if card.ability.set == "Default" or card.ability.set == "Enhanced" then
        table.insert(PLAYING_CARDS, card)
        area_add(DECK, card)
        card:add_to_deck()
        playing_card_joker_effects({card})
    elseif use_now then
        use_consumable(card)
        apply_inflation()
        return true
    elseif card.ability.consumeable then
        card:add_to_deck(); area_add(CONS, card)
    else
        card:add_to_deck(); area_add(JOKERS, card)
        GAME.current_round.jokers_purchased = (GAME.current_round.jokers_purchased or 0) + 1
    end
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do j:calculate_joker({buying_card = true, card = card}) end
    flush_destroy()
    apply_inflation()
    return true
end

function redeem_voucher(card)
    if not can_afford(card.cost) then return false, "Not enough money" end
    area_remove(card.area, card)
    GAME.used_vouchers[card.key] = true
    if card.shop_voucher then GAME.current_round.voucher = nil end
    ease_dollars(-card.cost)
    apply_voucher(card.key)
    for _, j in ipairs(JOKERS.cards) do j:calculate_joker({buying_card = true, card = card}) end
    apply_inflation()
    return true
end

function can_sell(card)
    return (card.area == JOKERS or card.area == CONS) and not card.ability.eternal
end

function sell_card(card)
    if not can_sell(card) then return false end
    EVENTS = {}
    card:calculate_joker({selling_self = true})
    local is_joker = card.ability.set == "Joker"
    local area = card.area
    area_remove(area, card)
    ease_dollars(card.sell_cost)
    card:remove()
    if is_joker and BLIND and BLIND.name == "Verdant Leaf" then blind_disable() end
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do
        j:calculate_joker({selling_card = true, card = card})
    end
    flush_destroy()
    return true
end

function reroll_cost() return GAME.current_round.reroll_cost end

function reroll_shop()
    local cr = GAME.current_round
    if cr.reroll_cost > 0 and not can_afford(cr.reroll_cost) then return false end
    EVENTS = {}
    ease_dollars(-cr.reroll_cost)
    local final_free = cr.free_rerolls > 0
    cr.free_rerolls = math.max(cr.free_rerolls - 1, 0)
    calculate_reroll_cost(final_free)
    SHOP.jokers.cards = {}
    TEMP_CREATED = SHOP.jokers
    for i = 1, GAME.shop.joker_max do
        local c = create_card_for_shop()
        if not index_of(SHOP.jokers.cards, c) then table.insert(SHOP.jokers.cards, c) end
        c.area = SHOP.jokers
    end
    TEMP_CREATED = nil
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do j:calculate_joker({reroll_shop = true}) end
    return true
end

function leave_shop()
    EVENTS = {}
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do j:calculate_joker({ending_shop = true}) end
    flush_destroy()
    SHOP = nil
    if GAME.need_reset_blinds then
        GAME.need_reset_blinds = nil
        reset_blinds()
    end
    STATE = "blind_select"
end

-- =====================================================================
-- Consumable use (from consumable slots, shop "buy & use", or packs)
-- =====================================================================
function hand_available()
    return STATE == "playing" or (STATE == "pack" and PACK and PACK.deals_hand)
end

function can_use_consumable(card)
    if not card.ability.consumeable then return false end
    return card:can_use_consumeable(hand_available())
end

function use_consumable(card)
    EVENTS = {}
    if card:check_use() then return false end
    local highlighted = shallow_copy(HAND.highlighted)
    if card.area then area_remove(card.area, card) end
    card:use_consumeable(card.area)
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do
        j:calculate_joker({using_consumeable = true, consumeable = card, highlighted = highlighted})
    end
    card:remove()
    flush_destroy()
    sort_hand()
    return true
end

-- =====================================================================
-- Booster packs
-- =====================================================================
PACK = nil

function open_pack(card, return_state)
    EVENTS = {}
    if card.cost > 0 then ease_dollars(-card.cost) end
    if card.area then area_remove(card.area, card) end
    if card.ability.booster_pos then GAME.current_round.used_packs[card.ability.booster_pos] = "USED" end
    local name = card.ability.name
    local cfg = card.config_center.config
    PACK = {card = card, name = name, choices = cfg.choose or 1, size = cfg.extra,
            return_state = return_state or STATE, deals_hand = false, kind = card.config_center.kind}
    PACK_AREA = {cards = {}, limit = 99}
    TEMP_CREATED = PACK_AREA
    for i = 1, cfg.extra do
        local c
        if name:find("Arcana") then
            if GAME.used_vouchers.v_omen_globe and pseudorandom("omen") > 0.8 then
                c = create_card("Spectral", "pack", nil, nil, true, true)
            else
                c = create_card("Tarot", "pack", nil, nil, true, true)
            end
        elseif name:find("Celestial") then
            local forced = nil
            if GAME.used_vouchers.v_telescope and i == 1 then
                local best, tally = nil, 0
                for _, h in ipairs(HAND_ORDER) do
                    if GAME.hands[h].visible and GAME.hands[h].played > tally then best = h; tally = GAME.hands[h].played end
                end
                if best then forced = PLANET_FOR_HAND[best] end
            end
            c = create_card("Planet", "pack", nil, nil, true, true, forced)
        elseif name:find("Spectral") then
            c = create_card("Spectral", "pack", nil, nil, true, true)
        elseif name:find("Standard") then
            c = create_card(pseudorandom("std") > 0.6 and "Enhanced" or "Base", "pack")
            c:set_edition(poll_edition("standard_edition", 2, true))
            if pseudorandom("stdseal") > 1 - 0.02 * 10 then
                local s = pseudorandom("stdsealtype")
                if s > 0.75 then c:set_seal("Red") elseif s > 0.5 then c:set_seal("Blue")
                elseif s > 0.25 then c:set_seal("Gold") else c:set_seal("Purple") end
            end
        elseif name:find("Buffoon") then
            c = create_card("Joker", "pack", nil, nil, true, true)
        end
        if c and not index_of(PACK_AREA.cards, c) then table.insert(PACK_AREA.cards, c) end
        if c then c.area = PACK_AREA end
    end
    TEMP_CREATED = nil
    STATE = "pack"
    if name:find("Arcana") or name:find("Spectral") then
        PACK.deals_hand = true
        shuffle(DECK.cards)
        draw_to_hand(math.min(#DECK.cards, math.max(HAND.limit, 1)))
        sort_hand()
    end
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do j:calculate_joker({open_booster = true, card = card}) end
    flush_destroy()
    apply_inflation()
end

function can_choose_pack_card(c)
    if c.ability.set == "Joker" then return has_buy_space(c) end
    if c.ability.consumeable then
        if c.ability.set == "Planet" then return true end
        return c:can_use_consumeable(PACK and PACK.deals_hand)
    end
    return true
end

function choose_pack_card(c)
    if not can_choose_pack_card(c) then return false end
    EVENTS = {}
    remove_value(PACK_AREA.cards, c)
    c.area = nil
    if c.ability.consumeable then
        use_consumable(c)
    elseif c.ability.set == "Joker" then
        c:add_to_deck(); area_add(JOKERS, c)
    else
        table.insert(PLAYING_CARDS, c)
        area_add(DECK, c)
        c:add_to_deck()
        playing_card_joker_effects({c})
    end
    PACK.choices = PACK.choices - 1
    if PACK.choices <= 0 or #PACK_AREA.cards == 0 then end_pack() end
    return true
end

function skip_pack()
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do j:calculate_joker({skipping_booster = true}) end
    end_pack()
end

function end_pack()
    if PACK and PACK.deals_hand then
        for _, c in ipairs(HAND.cards) do c.area = DECK; c.facing_back = nil; table.insert(DECK.cards, c) end
        HAND.cards = {}
        HAND.highlighted = {}
    end
    local ret = PACK and PACK.return_state or "shop"
    PACK = nil
    PACK_AREA = nil
    flush_destroy()
    STATE = ret
    if ret == "blind_select" then
        -- a Tag pack opened during a skip: other blind-choice tags may still fire
        tags_apply_all("new_blind_choice")
    end
end
