-- =====================================================================
-- poker.lua - poker hand evaluation (port of Balatro's
-- evaluate_poker_hand / get_flush / get_straight / get_X_same)
-- =====================================================================
-- Works on any 1-5 card selection: a Pair + 3 random cards is a Pair,
-- and only the 2 paired cards score (the rest are kickers).
-- Honours Four Fingers, Shortcut, Smeared Joker, Wild & Stone cards.
-- =====================================================================

local function get_flush(hand)
    local four_fingers = next(find_joker("Four Fingers"))
    local need = 5 - (four_fingers and 1 or 0)
    if #hand > 5 or #hand < need then return {} end
    for _, suit in ipairs(SUIT_LIST) do
        local t = {}
        for i = 1, #hand do
            if hand[i]:is_suit(suit, nil, true) then t[#t + 1] = hand[i] end
        end
        if #t >= need then return {t} end
    end
    return {}
end

local function get_straight(hand)
    local four_fingers = next(find_joker("Four Fingers"))
    local need = 5 - (four_fingers and 1 or 0)
    if #hand > 5 or #hand < need then return {} end
    local t, IDS = {}, {}
    for i = 1, #hand do
        local id = hand[i]:get_id()
        if id > 1 and id < 15 then
            IDS[id] = IDS[id] or {}
            table.insert(IDS[id], hand[i])
        end
    end
    local straight_length, straight = 0, false
    local can_skip = next(find_joker("Shortcut"))
    local skipped_rank = false
    for j = 1, 14 do
        local key = (j == 1) and 14 or j
        if IDS[key] then
            straight_length = straight_length + 1
            skipped_rank = false
            for _, v in ipairs(IDS[key]) do t[#t + 1] = v end
        elseif can_skip and not skipped_rank and j ~= 14 then
            skipped_rank = true
        else
            straight_length = 0
            skipped_rank = false
            if not straight then t = {} end
            if straight then break end
        end
        if straight_length >= need then straight = true end
    end
    if not straight then return {} end
    return {t}
end

local function get_X_same(num, hand)
    local vals = {}
    for i = #hand, 1, -1 do
        local curr = {hand[i]}
        local id_i = hand[i]:get_id()
        for j = 1, #hand do
            if i ~= j and id_i == hand[j]:get_id() then table.insert(curr, hand[j]) end
        end
        if #curr == num and id_i > 0 then vals[id_i] = curr end
    end
    local ret = {}
    for i = 14, 1, -1 do if vals[i] then table.insert(ret, vals[i]) end end
    return ret
end

local function get_highest(hand)
    local highest = nil
    for _, v in ipairs(hand) do
        if not highest or v:get_nominal() > highest:get_nominal() then highest = v end
    end
    if #hand > 0 then return {{highest}} end
    return {}
end

-- Stone cards return a random negative id each call; cache ids so a
-- single evaluation is consistent.
local function with_cached_ids(hand, fn)
    local saved = {}
    for _, c in ipairs(hand) do
        local id = c:get_id()
        saved[c] = c.get_id
        c.get_id = function() return id end
    end
    local r = {fn()}
    for _, c in ipairs(hand) do c.get_id = nil end
    return unpack(r)
end

function evaluate_poker_hand(hand)
    return with_cached_ids(hand, function()
        local results = {}
        for _, h in ipairs(HAND_ORDER) do results[h] = {} end
        local parts = {
            _5 = get_X_same(5, hand), _4 = get_X_same(4, hand), _3 = get_X_same(3, hand),
            _2 = get_X_same(2, hand), _flush = get_flush(hand), _straight = get_straight(hand),
            _highest = get_highest(hand),
        }
        if next(parts._5) and next(parts._flush) then results["Flush Five"] = parts._5 end
        if next(parts._3) and next(parts._2) and next(parts._flush) then
            local fh = {}
            for _, c in ipairs(parts._3[1]) do fh[#fh + 1] = c end
            for _, c in ipairs(parts._2[1]) do fh[#fh + 1] = c end
            results["Flush House"] = {fh}
        end
        if next(parts._5) then results["Five of a Kind"] = parts._5 end
        if next(parts._flush) and next(parts._straight) then
            local ret = {}
            for _, v in ipairs(parts._flush[1]) do ret[#ret + 1] = v end
            for _, v in ipairs(parts._straight[1]) do
                local inside = false
                for _, vv in ipairs(parts._flush[1]) do if vv == v then inside = true end end
                if not inside then ret[#ret + 1] = v end
            end
            results["Straight Flush"] = {ret}
        end
        if next(parts._4) then results["Four of a Kind"] = parts._4 end
        if next(parts._3) and next(parts._2) then
            local fh = {}
            for _, c in ipairs(parts._3[1]) do fh[#fh + 1] = c end
            for _, c in ipairs(parts._2[1]) do fh[#fh + 1] = c end
            results["Full House"] = {fh}
        end
        if next(parts._flush) then results["Flush"] = parts._flush end
        if next(parts._straight) then results["Straight"] = parts._straight end
        if next(parts._3) then results["Three of a Kind"] = parts._3 end
        if (#parts._2 == 2) or (#parts._3 == 1 and #parts._2 == 1) then
            local a, b = parts._2[1], parts._2[2] or parts._3[1]
            local tp = {}
            for _, c in ipairs(a) do tp[#tp + 1] = c end
            for _, c in ipairs(b) do tp[#tp + 1] = c end
            results["Two Pair"] = {tp}
        end
        if next(parts._2) then results["Pair"] = parts._2 end
        if next(parts._highest) then results["High Card"] = parts._highest end
        if results["Five of a Kind"][1] then
            local f = results["Five of a Kind"][1]
            results["Four of a Kind"] = {{f[1], f[2], f[3], f[4]}}
        end
        if results["Four of a Kind"][1] then
            local f = results["Four of a Kind"][1]
            results["Three of a Kind"] = {{f[1], f[2], f[3]}}
        end
        if results["Three of a Kind"][1] then
            local f = results["Three of a Kind"][1]
            results["Pair"] = {{f[1], f[2]}}
        end
        return results
    end)
end

-- get_poker_hand_info(cards) -> text, disp_text, poker_hands, scoring_hand
function get_poker_hand_info(cards)
    if #cards == 0 then return "", "", {}, {} end
    local poker_hands = evaluate_poker_hand(cards)
    local text, scoring = "NULL", {}
    for _, h in ipairs(HAND_ORDER) do
        if next(poker_hands[h]) then
            text = h
            scoring = poker_hands[h][1]
            break
        end
    end
    local disp = text
    if text == "Straight Flush" then
        local min = 10
        for _, c in ipairs(scoring) do if c.base.id < min then min = c.base.id end end
        if min >= 10 then disp = "Royal Flush" end
    end
    local sc = {}
    for i, c in ipairs(scoring) do sc[i] = c end
    return text, disp, poker_hands, sc
end

-- Full scoring hand incl. Splash / Stone cards, in played order.
function get_scoring_hand(cards, scoring)
    local splash = next(find_joker("Splash"))
    local inside = {}
    for _, c in ipairs(scoring) do inside[c] = true end
    local res = {}
    for _, c in ipairs(cards) do
        if inside[c] or splash or c.ability.effect == "Stone Card" then table.insert(res, c) end
    end
    return res
end

function get_hand_type(cards)
    local text, disp = get_poker_hand_info(cards)
    return text, disp
end
