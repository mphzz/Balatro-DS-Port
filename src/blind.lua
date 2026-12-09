-- =====================================================================
-- blind.lua - the active Blind (port of Balatro's blind.lua)
-- =====================================================================
-- BLIND is the active blind table (nil between rounds).
-- =====================================================================

BLIND = nil

local function hex_color(h)
    if not h or not Color then return nil end
    local r = tonumber(h:sub(1, 2), 16) or 128
    local g = tonumber(h:sub(3, 4), 16) or 128
    local b = tonumber(h:sub(5, 6), 16) or 128
    return Color.new256(r, g, b)
end

BLIND_COLORS = {}
for k, v in pairs(P_BLINDS) do
    if v.boss_colour then BLIND_COLORS[k] = hex_color(v.boss_colour) end
end
if Color then
    BLIND_COLORS.bl_small = Color.new256(62, 125, 201)
    BLIND_COLORS.bl_big = Color.new256(241, 184, 91)
end

function blind_type(b)
    b = b or BLIND
    if not b then return nil end
    if b.name == "Small Blind" then return "Small" end
    if b.name == "Big Blind" then return "Big" end
    return "Boss"
end

function blind_chips_for(key)
    local proto = P_BLINDS[key]
    return get_blind_amount(GAME.round_resets.ante) * proto.mult * GAME.starting_params.ante_scaling
end

function blind_reward_for(key)
    local proto = P_BLINDS[key]
    local d = proto.dollars
    local t = (key == "bl_small" and "Small") or (key == "bl_big" and "Big") or "Boss"
    if GAME.modifiers.no_blind_reward and GAME.modifiers.no_blind_reward[t] then d = 0 end
    return d
end

function set_blind(key)
    local proto = P_BLINDS[key]
    BLIND = {
        key = key, name = proto.name, dollars = blind_reward_for(key),
        debuff = proto.debuff or {}, mult = proto.mult, disabled = false,
        boss = not not proto.boss, showdown = proto.boss and proto.boss.showdown,
        triggered = nil, prepped = true, color = BLIND_COLORS[key],
    }
    BLIND.chips = blind_chips_for(key)
    local n = BLIND.name
    if n == "The Eye" then BLIND.hands = {} end
    if n == "The Mouth" then BLIND.only_hand = false end
    if n == "The Fish" then BLIND.prepped = nil end
    if n == "The Water" then
        BLIND.discards_sub = GAME.current_round.discards_left
        ease_discard(-BLIND.discards_sub)
    end
    if n == "The Needle" then
        BLIND.hands_sub = GAME.round_resets.hands - 1
        ease_hands_played(-BLIND.hands_sub)
    end
    if n == "The Manacle" then HAND.limit = HAND.limit - 1 end
    if n == "Amber Acorn" and #JOKERS.cards > 0 then
        for _, j in ipairs(JOKERS.cards) do j.facing_back = true end
        shuffle(JOKERS.cards)
        enforce_pinned()
    end
    for _, c in ipairs(PLAYING_CARDS) do blind_debuff_card(c) end
    for _, j in ipairs(JOKERS.cards) do blind_debuff_card(j, true) end
end

function blind_defeat()
    if not BLIND then return end
    for _, j in ipairs(JOKERS.cards) do j.facing_back = nil end
    if BLIND.name == "The Manacle" and not BLIND.disabled then HAND.limit = HAND.limit + 1 end
    BLIND = nil
    for _, c in ipairs(PLAYING_CARDS) do c:set_debuff(false) end
    for _, j in ipairs(JOKERS.cards) do
        if not (j.ability.perishable and j.ability.perish_tally <= 0) then j:set_debuff(false) end
    end
end

function blind_disable()
    if not BLIND then return end
    BLIND.disabled = true
    for _, j in ipairs(JOKERS.cards) do j.facing_back = nil end
    local n = BLIND.name
    if n == "The Water" then ease_discard(BLIND.discards_sub or 0) end
    if n == "The Wheel" or n == "The House" or n == "The Mark" or n == "The Fish" then
        for _, c in ipairs(HAND.cards) do c.facing_back = nil end
        for _, c in ipairs(PLAYING_CARDS) do c.ability.wheel_flipped = nil end
    end
    if n == "The Needle" then ease_hands_played(BLIND.hands_sub or 0) end
    if n == "The Wall" then BLIND.chips = BLIND.chips / 2 end
    if n == "Cerulean Bell" then
        for _, c in ipairs(PLAYING_CARDS) do c.ability.forced_selection = nil end
    end
    if n == "The Manacle" then HAND.limit = HAND.limit + 1 end
    if n == "Violet Vessel" then BLIND.chips = BLIND.chips / 3 end
    for _, c in ipairs(PLAYING_CARDS) do blind_debuff_card(c) end
    for _, j in ipairs(JOKERS.cards) do blind_debuff_card(j) end
end

-- called when a hand is played, before scoring. Returns true if the
-- Hook discarded cards (so they leave the hand).
function blind_press_play()
    if not BLIND or BLIND.disabled then return end
    local n = BLIND.name
    if n == "The Hook" then
        local cards = shallow_copy(HAND.cards)
        local chosen = {}
        for i = 1, 2 do
            if #cards > 0 then
                local c, k = pseudorandom_element(cards)
                table.remove(cards, k)
                table.insert(chosen, c)
            end
        end
        BLIND.triggered = true
        if #chosen > 0 then
            discard_cards(chosen, true)
            return true
        end
    end
    if n == "Crimson Heart" then
        if JOKERS.cards[1] then BLIND.triggered = true; BLIND.prepped = true end
    end
    if n == "The Fish" then BLIND.prepped = true end
    if n == "The Tooth" then
        for i = 1, #PLAY.cards do ease_dollars(-1) end
        emit_msg(nil, "-$" .. #PLAY.cards, "money")
        BLIND.triggered = true
    end
end

function blind_modify_hand(cards, poker_hands, text, mult, hand_chips)
    if not BLIND or BLIND.disabled then return mult, hand_chips, false end
    if BLIND.name == "The Flint" then
        BLIND.triggered = true
        return math.max(math.floor(mult * 0.5 + 0.5), 1), math.max(math.floor(hand_chips * 0.5 + 0.5), 0), true
    end
    return mult, hand_chips, false
end

-- returns true if the hand is "Not Allowed" (scores 0)
function blind_debuff_hand(cards, hand, handname, check)
    if not BLIND or BLIND.disabled then return end
    local d = BLIND.debuff
    BLIND.triggered = false
    if d.hand and next(hand[d.hand]) then BLIND.triggered = true; return true end
    if d.h_size_ge and #cards < d.h_size_ge then BLIND.triggered = true; return true end
    if d.h_size_le and #cards > d.h_size_le then BLIND.triggered = true; return true end
    local n = BLIND.name
    if n == "The Eye" then
        if BLIND.hands[handname] then BLIND.triggered = true; return true end
        if not check then BLIND.hands[handname] = true end
    end
    if n == "The Mouth" then
        if BLIND.only_hand and BLIND.only_hand ~= handname then BLIND.triggered = true; return true end
        if not check then BLIND.only_hand = handname end
    end
    if n == "The Arm" then
        BLIND.triggered = false
        if GAME.hands[handname].level > 1 then
            BLIND.triggered = true
            if not check then level_up_hand(nil, handname, nil, -1) end
        end
    end
    if n == "The Ox" then
        BLIND.triggered = false
        if handname == GAME.current_round.most_played_poker_hand then
            BLIND.triggered = true
            if not check then ease_dollars(-GAME.dollars) end
        end
    end
    return false
end

function blind_drawn_to_hand()
    if not BLIND or BLIND.disabled then return end
    if BLIND.name == "Cerulean Bell" then
        local any = false
        for _, c in ipairs(HAND.cards) do if c.ability.forced_selection then any = true end end
        if not any and #HAND.cards > 0 then
            HAND.highlighted = {}
            local c = pick(HAND.cards)
            c.ability.forced_selection = true
            table.insert(HAND.highlighted, c)
        end
    end
    if BLIND.name == "Crimson Heart" and BLIND.prepped and JOKERS.cards[1] then
        local list = {}
        for _, j in ipairs(JOKERS.cards) do
            if not j.debuff or #JOKERS.cards < 2 then table.insert(list, j) end
            j:set_debuff(false)
        end
        local c = pick(list)
        if c then c:set_debuff(true) end
    end
    BLIND.prepped = nil
end

-- should a card drawn to hand stay face down?
function blind_stay_flipped(card)
    if not BLIND or BLIND.disabled then return false end
    local n = BLIND.name
    if n == "The Wheel" and pseudorandom("wheel") < GAME.probabilities.normal / 7 then return true end
    if n == "The House" and GAME.current_round.hands_played == 0 and GAME.current_round.discards_used == 0 then return true end
    if n == "The Mark" and card:is_face(true) then return true end
    if n == "The Fish" and BLIND.prepped then return true end
    return false
end

function blind_debuff_card(card, from_blind)
    if not BLIND then return end
    local is_joker = card.ability.set == "Joker"
    if BLIND.debuff and not BLIND.disabled and not is_joker and card.base then
        if BLIND.debuff.suit and card:is_suit(BLIND.debuff.suit, true) then card:set_debuff(true); return end
        if BLIND.debuff.is_face == "face" and card:is_face(true) then card:set_debuff(true); return end
        if BLIND.name == "The Pillar" and card.ability.played_this_ante then card:set_debuff(true); return end
    end
    if BLIND.name == "Crimson Heart" and not BLIND.disabled and is_joker then return end
    if BLIND.name == "Verdant Leaf" and not BLIND.disabled and not is_joker then card:set_debuff(true); return end
    card:set_debuff(false)
end

-- One-line description of a blind's effect, for the DS screens.
function blind_desc(key)
    local b = P_BLINDS[key]
    local t = b and b.text or ""
    if key == "bl_ox" then
        t = t:gsub("#1#", GAME and GAME.current_round.most_played_poker_hand or "most played hand")
    end
    if key == "bl_mouth" and BLIND and BLIND.key == key and BLIND.only_hand then
        t = t .. " [" .. BLIND.only_hand .. "]"
    end
    return t
end
