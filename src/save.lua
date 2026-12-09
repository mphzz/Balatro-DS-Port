-- =====================================================================
-- save.lua - save / continue a run, and the player profile
-- =====================================================================
-- The run is saved at the blind select screen and in the shop (like the
-- PC game, quitting mid-round resumes from the last save point).
-- Files are plain Lua ("return {...}") next to index.lua.
-- =====================================================================

SAVE_FILE = "save.dat"
PROFILE_FILE = "profile.dat"

local function ser(v, out)
    local t = type(v)
    if t == "string" then
        out[#out + 1] = string.format("%q", v)
    elseif t == "number" then
        if v == math.floor(v) and math.abs(v) < 1e15 then
            out[#out + 1] = string.format("%d", v)
        elseif v ~= v then
            out[#out + 1] = "0"
        elseif v == math.huge then
            out[#out + 1] = "1e308"
        elseif v == -math.huge then
            out[#out + 1] = "-1e308"
        else
            out[#out + 1] = string.format("%.17g", v)
        end
    elseif t == "boolean" then
        out[#out + 1] = tostring(v)
    elseif t == "table" then
        if getmetatable(v) then out[#out + 1] = "nil"; return end   -- card refs are not saved here
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            local tk, tx = type(k), type(x)
            if (tk == "string" or tk == "number") and tx ~= "function" and tx ~= "userdata" then
                if tk == "string" then
                    out[#out + 1] = "[" .. string.format("%q", k) .. "]="
                else
                    out[#out + 1] = "[" .. string.format("%d", k) .. "]="
                end
                ser(x, out)
                out[#out + 1] = ","
            end
        end
        out[#out + 1] = "}"
    else
        out[#out + 1] = "nil"
    end
end

function serialize(v)
    local out = {}
    ser(v, out)
    return table.concat(out)
end

local function write_file(path, s)
    local f = io.open(path, "w")
    if not f then return false end
    f:write(s)
    f:close()
    return true
end

local function read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    if not s or s == "" then return nil end
    local fn = loadstring(s)
    if not fn then return nil end
    local ok, data = pcall(fn)
    if ok then return data end
    return nil
end

-- ---------------------------------------------------------------------
-- cards
-- ---------------------------------------------------------------------
local function pack_card(c)
    return {
        key = c.key, sort_id = c.sort_id,
        base = c.base and {suit = c.base.suit, value = c.base.value, times_played = c.base.times_played,
                           original_value = c.base.original_value} or nil,
        ability = deep_copy(c.ability), edition = deep_copy(c.edition), seal = c.seal,
        added = c.added_to_deck, debuff = c.debuff, shop_voucher = c.shop_voucher,
    }
end

local function unpack_card(d)
    local c = setmetatable({}, Card)
    c.sort_id = d.sort_id
    c.config_center = P[d.key] or P.j_joker
    c.key = c.config_center.key
    if d.base then
        c:set_base({suit = d.base.suit, value = d.base.value})
        c.base.times_played = d.base.times_played or 0
        c.base.original_value = d.base.original_value or d.base.value
    end
    c.ability = d.ability or {}
    c.base_cost = c.config_center.cost or 1
    c.edition = d.edition
    c.seal = d.seal
    c.added_to_deck = d.added
    c.debuff = d.debuff
    c.shop_voucher = d.shop_voucher
    c:set_cost()
    return c
end

local function pack_area(a)
    local t = {}
    for i, c in ipairs(a.cards) do t[i] = pack_card(c) end
    return t
end

-- ---------------------------------------------------------------------
-- run
-- ---------------------------------------------------------------------
function can_save_now()
    return GAME and (STATE == "blind_select" or STATE == "shop") and not PACK
end

function save_run()
    if not can_save_now() then return false end
    local last_scoring = GAME.last_scoring
    GAME.last_scoring = nil
    local deck = {}
    for _, a in ipairs({DECK, HAND, DISCARD, PLAY}) do
        for _, c in ipairs(a.cards) do table.insert(deck, pack_card(c)) end
    end
    local data = {
        version = 1, state = STATE, game = GAME, next_sort_id = next_sort_id,
        limits = {jokers = JOKERS.limit, cons = CONS.limit, hand = HAND.limit},
        jokers = pack_area(JOKERS), cons = pack_area(CONS), deck = deck,
        sort_mode = SORT_MODE,
    }
    if STATE == "shop" and SHOP then
        data.shop = {jokers = pack_area(SHOP.jokers), vouchers = pack_area(SHOP.vouchers),
                     boosters = pack_area(SHOP.boosters)}
        for i, c in ipairs(SHOP.boosters.cards) do data.shop.boosters[i].booster_pos = c.ability.booster_pos end
    end
    local s = "return " .. serialize(data)
    GAME.last_scoring = last_scoring
    return write_file(SAVE_FILE, s)
end

function has_saved_run()
    local d = read_file(SAVE_FILE)
    return d ~= nil and d.version == 1 and d.game ~= nil
end

function delete_saved_run()
    write_file(SAVE_FILE, "return nil")
end

local function new_area(limit) return {cards = {}, limit = limit or 999, highlighted = {}} end

function load_run()
    local d = read_file(SAVE_FILE)
    if not d or not d.game then return false end
    EVENTS = {}
    PENDING_DESTROY = {}
    BLIND = nil
    PACK = nil
    GAME = d.game
    new_areas(GAME)
    JOKERS.limit = d.limits.jokers
    CONS.limit = d.limits.cons
    HAND.limit = d.limits.hand
    next_sort_id = d.next_sort_id or 1000
    SORT_MODE = d.sort_mode or "rank"
    for _, cd in ipairs(d.jokers or {}) do area_add(JOKERS, unpack_card(cd)) end
    for _, cd in ipairs(d.cons or {}) do area_add(CONS, unpack_card(cd)) end
    for _, cd in ipairs(d.deck or {}) do
        local c = unpack_card(cd)
        table.insert(PLAYING_CARDS, c)
        area_add(DECK, c)
    end
    STATE = d.state or "blind_select"
    if STATE == "shop" and d.shop then
        SHOP = {jokers = new_area(), vouchers = new_area(), boosters = new_area()}
        for _, cd in ipairs(d.shop.jokers or {}) do area_add(SHOP.jokers, unpack_card(cd)) end
        for _, cd in ipairs(d.shop.vouchers or {}) do area_add(SHOP.vouchers, unpack_card(cd)) end
        for _, cd in ipairs(d.shop.boosters or {}) do
            local c = unpack_card(cd)
            c.ability.booster_pos = cd.booster_pos or c.ability.booster_pos
            area_add(SHOP.boosters, c)
        end
    elseif STATE == "shop" then
        open_shop()
    end
    return true
end

-- signature of everything a save would capture; saving happens when it changes
function save_signature()
    if not GAME then return "" end
    local t = {STATE, GAME.dollars, GAME.round, GAME.blind_on_deck, #GAME.tags,
               GAME.round_resets.blind_choices.Boss, GAME.current_round.reroll_cost,
               #PLAYING_CARDS, JOKERS.limit, CONS.limit, HAND.limit}
    for _, c in ipairs(JOKERS.cards) do t[#t + 1] = c.sort_id end
    t[#t + 1] = "|"
    for _, c in ipairs(CONS.cards) do t[#t + 1] = c.sort_id end
    if SHOP then
        t[#t + 1] = "|"
        for _, a in ipairs({SHOP.jokers, SHOP.vouchers, SHOP.boosters}) do
            for _, c in ipairs(a.cards) do t[#t + 1] = c.sort_id end
        end
    end
    return table.concat(t, ",")
end

-- ---------------------------------------------------------------------
-- profile (settings + stats + best stake won per deck)
-- ---------------------------------------------------------------------
PROFILE = {speed = 1, cards = "easy", decks = {}, challenges = {}, stats = {runs = 0, wins = 0, losses = 0, best_hand = 0,
           best_ante = 0, most_money = 0, best_round = 0}}

function load_profile()
    local d = read_file(PROFILE_FILE)
    if type(d) == "table" then
        PROFILE.speed = d.speed or 1
        PROFILE.cards = (d.cards == "classic") and "classic" or "easy"
        PROFILE.decks = d.decks or {}
        PROFILE.challenges = d.challenges or {}
        for k, v in pairs(d.stats or {}) do PROFILE.stats[k] = v end
    end
end

function save_profile()
    write_file(PROFILE_FILE, "return " .. serialize(PROFILE))
end

function profile_track()
    if not GAME then return end
    local s = PROFILE.stats
    local changed = false
    if (GAME.last_hand_score or 0) > s.best_hand then s.best_hand = GAME.last_hand_score; changed = true end
    if GAME.round_resets.ante > s.best_ante then s.best_ante = GAME.round_resets.ante; changed = true end
    if GAME.dollars > s.most_money then s.most_money = GAME.dollars; changed = true end
    if GAME.round > s.best_round then s.best_round = GAME.round; changed = true end
    return changed
end

function profile_run_ended(won)
    profile_track()
    local s = PROFILE.stats
    if won then
        s.wins = s.wins + 1
        if GAME.challenge then
            PROFILE.challenges[GAME.challenge] = true
        else
            local best = PROFILE.decks[GAME.back_key] or 0
            if GAME.stake > best then PROFILE.decks[GAME.back_key] = GAME.stake end
        end
    else
        s.losses = s.losses + 1
    end
    save_profile()
end
