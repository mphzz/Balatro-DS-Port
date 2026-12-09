-- =====================================================================
-- core.lua - game state, card objects, pools, creation helpers
-- =====================================================================
-- Mirrors the structure of Balatro's own code (G.GAME, Card:set_ability,
-- create_card, get_current_pool, poll_edition ...) so the joker /
-- consumable / blind logic can be ported almost line for line.
-- Names here: GAME ~ G.GAME, JOKERS/CONS/HAND/DECK/DISCARD/PLAY ~ the
-- matching CardAreas, PLAYING_CARDS ~ G.playing_cards.
-- =====================================================================

P.c_base = {key = "c_base", set = "Default", name = "Default Base", config = {}, order = 0}

SUIT_LIST = {"Spades", "Hearts", "Clubs", "Diamonds"}
SUIT_LETTER = {Spades = "s", Hearts = "h", Clubs = "c", Diamonds = "d"}
SUIT_COLOR_KEY = SUIT_LETTER
VALUE_LIST = {"2", "3", "4", "5", "6", "7", "8", "9", "10", "Jack", "Queen", "King", "Ace"}
VALUE_ID = {["2"]=2, ["3"]=3, ["4"]=4, ["5"]=5, ["6"]=6, ["7"]=7, ["8"]=8, ["9"]=9,
            ["10"]=10, Jack=11, Queen=12, King=13, Ace=14}
ID_VALUE = {}
for v, id in pairs(VALUE_ID) do ID_VALUE[id] = v end
VALUE_NOMINAL = {["2"]=2, ["3"]=3, ["4"]=4, ["5"]=5, ["6"]=6, ["7"]=7, ["8"]=8, ["9"]=9,
                 ["10"]=10, Jack=10, Queen=10, King=10, Ace=11}
FACE_NOMINAL = {Jack=0.1, Queen=0.2, King=0.3, Ace=0.4}
SUIT_NOMINAL = {Diamonds=0.01, Clubs=0.02, Hearts=0.03, Spades=0.04}
-- sprite-sheet rank char (the original port's convention)
ID_RANKCHAR = {[2]="2", [3]="3", [4]="4", [5]="5", [6]="6", [7]="7", [8]="8", [9]="9",
               [10]="1", [11]="j", [12]="q", [13]="k", [14]="a"}
VALUE_SHORT = {["2"]="2", ["3"]="3", ["4"]="4", ["5"]="5", ["6"]="6", ["7"]="7", ["8"]="8",
               ["9"]="9", ["10"]="10", Jack="J", Queen="Q", King="K", Ace="A"}

HAND_ORDER = {"Flush Five", "Flush House", "Five of a Kind", "Straight Flush",
              "Four of a Kind", "Full House", "Flush", "Straight", "Three of a Kind",
              "Two Pair", "Pair", "High Card"}

-- ---------------------------------------------------------------------
-- Pools (like G.P_CENTER_POOLS / G.P_JOKER_RARITY_POOLS)
-- ---------------------------------------------------------------------
POOLS = {Joker = {}, Tarot = {}, Planet = {}, Spectral = {}, Voucher = {}, Back = {},
         Booster = {}, Enhanced = {}, Edition = {}, Tag = {}, Tarot_Planet = {}}
RARITY_POOLS = {{}, {}, {}, {}}
for k, v in pairs(P) do
    if POOLS[v.set] and k ~= "b_challenge" then table.insert(POOLS[v.set], v) end
    if v.set == "Tarot" or v.set == "Planet" then table.insert(POOLS.Tarot_Planet, v) end
    if v.set == "Joker" then table.insert(RARITY_POOLS[v.rarity], v) end
end
for k, v in pairs(P_TAGS) do table.insert(POOLS.Tag, v) end
local function by_order(a, b) return (a.order or 0) < (b.order or 0) end
for _, pool in pairs(POOLS) do table.sort(pool, by_order) end
for i = 1, 4 do table.sort(RARITY_POOLS[i], by_order) end
PLANET_FOR_HAND = {}
for _, v in ipairs(POOLS.Planet) do
    if v.config.hand_type then PLANET_FOR_HAND[v.config.hand_type] = v.key end
end

-- ---------------------------------------------------------------------
-- Random helpers (Balatro's pseudorandom, without seeds)
-- ---------------------------------------------------------------------
function pseudorandom(seed, min, max)
    if min and max then return math.random(min, max) end
    return math.random()
end

-- returns value, key. Works on arrays and on key->value sets.
function pseudorandom_element(t)
    if #t > 0 then
        local i = math.random(#t)
        return t[i], i
    end
    local keys = {}
    for k in pairs(t) do table.insert(keys, k) end
    if #keys == 0 then return nil end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local k = keys[math.random(#keys)]
    return t[k], k
end

function chance(odds)
    return math.random() < (GAME.probabilities.normal / odds)
end

-- ---------------------------------------------------------------------
-- Card areas
-- ---------------------------------------------------------------------
local function new_area(limit) return {cards = {}, limit = limit or 999, highlighted = {}} end

function area_add(area, card, pos)
    if pos then table.insert(area.cards, pos, card) else table.insert(area.cards, card) end
    card.area = area
end

function area_remove(area, card)
    remove_value(area.cards, card)
    if area.highlighted then remove_value(area.highlighted, card) end
    if card.area == area then card.area = nil end
end

-- ---------------------------------------------------------------------
-- Card object
-- ---------------------------------------------------------------------
Card = {}
Card.__index = Card
next_sort_id = 1

function Card.new(center, front)
    local self = setmetatable({}, Card)
    self.sort_id = next_sort_id
    next_sort_id = next_sort_id + 1
    if type(center) == "string" then center = P[center] end
    if front then self:set_base(front) end
    self:set_ability(center, true)
    self:set_cost()
    return self
end

-- front = {suit = "Hearts", value = "Ace"}
function Card:set_base(front)
    local old = self.base
    self.base = {
        suit = front.suit, value = front.value, id = VALUE_ID[front.value],
        nominal = VALUE_NOMINAL[front.value],
        face_nominal = FACE_NOMINAL[front.value] or 0,
        suit_nominal = SUIT_NOMINAL[front.suit],
        times_played = old and old.times_played or 0,
        original_value = old and old.original_value or front.value,
    }
    self.playing_card_front = true
end

function Card:set_ability(center, initial)
    local old_center = self.config_center
    self.config_center = center
    self.key = center.key
    if self.ability and old_center and old_center.config.bonus then
        self.ability.bonus = self.ability.bonus - old_center.config.bonus
    end
    local cfg = center.config or {}
    self.ability = {
        name = center.name, effect = center.effect, set = center.set,
        mult = cfg.mult or 0, h_mult = cfg.h_mult or 0, h_x_mult = cfg.h_x_mult or 0,
        h_dollars = cfg.h_dollars or 0, p_dollars = cfg.p_dollars or 0,
        t_mult = cfg.t_mult or 0, t_chips = cfg.t_chips or 0,
        x_mult = cfg.Xmult or 1, h_size = cfg.h_size or 0, d_size = cfg.d_size or 0,
        extra = deep_copy(cfg.extra), extra_value = 0, type = cfg.type or "",
        order = center.order,
        forced_selection = self.ability and self.ability.forced_selection or nil,
        perma_bonus = self.ability and self.ability.perma_bonus or 0,
        bonus = (self.ability and self.ability.bonus or 0) + (cfg.bonus or 0),
        eternal = self.ability and self.ability.eternal,
        perishable = self.ability and self.ability.perishable,
        perish_tally = self.ability and self.ability.perish_tally,
        rental = self.ability and self.ability.rental,
        played_this_ante = self.ability and self.ability.played_this_ante,
    }
    if center.set == "Tarot" or center.set == "Planet" or center.set == "Spectral" then
        self.ability.consumeable = cfg
    end
    local n = center.name
    if n == "Invisible Joker" then self.ability.invis_rounds = 0 end
    if n == "To Do List" then
        local hands = {}
        for k, v in pairs(GAME.hands) do if v.visible then table.insert(hands, k) end end
        table.sort(hands)
        self.ability.to_do_poker_hand = pick(hands)
    end
    if n == "Caino" then self.ability.caino_xmult = 1 end
    if n == "Yorick" then self.ability.yorick_discards = self.ability.extra.discards end
    if n == "Loyalty Card" then
        self.ability.burnt_hand = 0
        self.ability.loyalty_remaining = self.ability.extra.every
    end
    self.base_cost = center.cost or 1
    self.ability.hands_played_at_create = GAME and GAME.hands_played or 0
    if not initial and BLIND then blind_debuff_card(self) end
end

function Card:set_cost()
    self.extra_cost = 0 + (GAME.inflation or 0)
    if self.edition then
        self.extra_cost = self.extra_cost + (self.edition.holo and 3 or 0) + (self.edition.foil and 2 or 0) +
            (self.edition.polychrome and 5 or 0) + (self.edition.negative and 5 or 0)
    end
    self.cost = math.max(1, math.floor((self.base_cost + self.extra_cost + 0.5) * (100 - GAME.discount_percent) / 100))
    if self.ability.set == "Joker" and self.ability.rental then self.cost = 1 end
    if (self.ability.set == "Planet" or (self.ability.set == "Booster" and self.ability.name:find("Celestial")))
        and next(find_joker("Astronomer")) then self.cost = 0 end
    self.sell_cost = math.max(1, math.floor(self.cost / 2)) + (self.ability.extra_value or 0)
    if self.ability.couponed then self.cost = 0 end
end

function Card:set_edition(edition)
    local was_negative = self.edition and self.edition.negative
    self.edition = nil
    if not edition then
        if was_negative and self.added_to_deck then self:change_slot_limit(-1) end
        self:set_cost()
        return
    end
    if edition.holo then
        self.edition = {mult = P.e_holo.config.extra, holo = true, type = "holo"}
    elseif edition.foil then
        self.edition = {chips = P.e_foil.config.extra, foil = true, type = "foil"}
    elseif edition.polychrome then
        self.edition = {x_mult = P.e_polychrome.config.extra, polychrome = true, type = "polychrome"}
    elseif edition.negative then
        self.edition = {negative = true, type = "negative"}
        if self.added_to_deck and not was_negative then self:change_slot_limit(1) end
    end
    if was_negative and not (self.edition and self.edition.negative) and self.added_to_deck then
        self:change_slot_limit(-1)
    end
    self:set_cost()
end

function Card:change_slot_limit(mod)
    if self.ability.consumeable then CONS.limit = CONS.limit + mod
    elseif self.ability.set == "Joker" then JOKERS.limit = JOKERS.limit + mod
    elseif self.base then HAND.limit = HAND.limit + mod end
end

function Card:set_seal(seal) self.seal = seal end
function Card:set_eternal(v) if self.config_center.eternal_compat and not self.ability.perishable then self.ability.eternal = v end end
function Card:set_perishable(v)
    if self.config_center.perishable_compat and not self.ability.eternal then
        self.ability.perishable = true
        self.ability.perish_tally = GAME.perishable_rounds
    end
end
function Card:set_rental(v) self.ability.rental = v; self:set_cost() end

function Card:set_debuff(should_debuff)
    if self.ability.perma_debuff then
        self.debuff = true
        return
    end
    if self.ability.perishable and self.ability.perish_tally and self.ability.perish_tally <= 0 then
        if not self.debuff then
            self.debuff = true
            if self.area == JOKERS then self:remove_from_deck(true) end
        end
        return
    end
    if should_debuff ~= self.debuff then
        if self.area == JOKERS then
            if should_debuff then self:remove_from_deck(true) else self:add_to_deck(true) end
        end
        self.debuff = should_debuff
    end
end

function Card:change_suit(new_suit)
    self:set_base({suit = new_suit, value = self.base.value})
    if BLIND then blind_debuff_card(self) end
end

function Card:get_id()
    if self.ability.effect == "Stone Card" and not self.vampired then
        return -math.random(100, 1000000)
    end
    return self.base.id
end

function Card:get_nominal(mod)
    local mult = 1
    if mod == "suit" then mult = 1000 end
    if self.ability.effect == "Stone Card" then mult = -1000 end
    return self.base.nominal + self.base.suit_nominal * mult + self.base.face_nominal + 0.000001 * self.sort_id
end

function Card:is_face(from_boss)
    if self.debuff and not from_boss then return end
    local id = self:get_id()
    if id == 11 or id == 12 or id == 13 or next(find_joker("Pareidolia")) then return true end
end

function Card:is_suit(suit, bypass_debuff, flush_calc)
    if flush_calc then
        if self.ability.effect == "Stone Card" then return false end
        if self.ability.name == "Wild Card" and not self.debuff then return true end
        if next(find_joker("Smeared Joker")) and
            (self.base.suit == "Hearts" or self.base.suit == "Diamonds") == (suit == "Hearts" or suit == "Diamonds") then
            return true
        end
        return self.base.suit == suit
    end
    if self.debuff and not bypass_debuff then return end
    if self.ability.effect == "Stone Card" then return false end
    if self.ability.name == "Wild Card" then return true end
    if next(find_joker("Smeared Joker")) and
        (self.base.suit == "Hearts" or self.base.suit == "Diamonds") == (suit == "Hearts" or suit == "Diamonds") then
        return true
    end
    return self.base.suit == suit
end

-- playing-card scoring pieces (Card:get_chip_* in Balatro)
function Card:get_chip_bonus()
    if self.debuff then return 0 end
    if self.ability.effect == "Stone Card" then return self.ability.bonus + (self.ability.perma_bonus or 0) end
    return self.base.nominal + self.ability.bonus + (self.ability.perma_bonus or 0)
end
function Card:get_chip_mult()
    if self.debuff then return 0 end
    if self.ability.set == "Joker" then return 0 end
    if self.ability.effect == "Lucky Card" then
        if pseudorandom("lucky_mult") < GAME.probabilities.normal / 5 then
            self.lucky_trigger = true
            return self.ability.mult
        end
        return 0
    end
    return self.ability.mult
end
function Card:get_chip_x_mult()
    if self.debuff then return 0 end
    if self.ability.set == "Joker" then return 0 end
    if self.ability.x_mult <= 1 then return 0 end
    return self.ability.x_mult
end
function Card:get_chip_h_mult() if self.debuff then return 0 end return self.ability.h_mult end
function Card:get_chip_h_x_mult() if self.debuff then return 0 end return self.ability.h_x_mult end
function Card:get_edition()
    if self.debuff then return end
    if self.edition then
        local ret = {card = self}
        if self.edition.x_mult then ret.x_mult_mod = self.edition.x_mult end
        if self.edition.mult then ret.mult_mod = self.edition.mult end
        if self.edition.chips then ret.chip_mod = self.edition.chips end
        return ret
    end
end
function Card:get_p_dollars()
    if self.debuff then return 0 end
    local ret = 0
    if self.seal == "Gold" then ret = ret + 3 end
    if self.ability.p_dollars > 0 then
        if self.ability.effect == "Lucky Card" then
            if pseudorandom("lucky_money") < GAME.probabilities.normal / 15 then
                self.lucky_trigger = true
                ret = ret + self.ability.p_dollars
            end
        else
            ret = ret + self.ability.p_dollars
        end
    end
    return ret
end

function Card:get_end_of_round_effect()
    if self.debuff then return {} end
    local ret = {}
    if self.ability.h_dollars > 0 then ret.h_dollars = self.ability.h_dollars; ret.card = self end
    if self.seal == "Blue" and #CONS.cards < CONS.limit then
        if GAME.last_hand_played then
            local c = create_card("Planet", CONS, nil, nil, nil, nil, PLANET_FOR_HAND[GAME.last_hand_played])
            c:add_to_deck(); area_add(CONS, c)
            emit_msg(self, "+Planet", "planet")
        end
        ret.effect = true
    end
    return ret
end

function Card:calculate_seal(context)
    if self.debuff then return nil end
    if context.repetition then
        if self.seal == "Red" then
            return {message = "Again!", repetitions = 1, card = self}
        end
    end
    if context.discard then
        if self.seal == "Purple" and #CONS.cards < CONS.limit then
            local c = create_card("Tarot", CONS)
            c:add_to_deck(); area_add(CONS, c)
            emit_msg(self, "+Tarot", "tarot")
        end
    end
end

function Card:calculate_rental()
    if self.ability.rental then
        ease_dollars(-GAME.rental_rate)
        emit_msg(self, "-$" .. GAME.rental_rate, "money")
    end
end

function Card:calculate_perishable()
    if self.ability.perishable and self.ability.perish_tally > 0 then
        if self.ability.perish_tally == 1 then
            self.ability.perish_tally = 0
            emit_msg(self, "Disabled!", "other")
            self:set_debuff()
        else
            self.ability.perish_tally = self.ability.perish_tally - 1
        end
    end
end

function Card:calculate_dollar_bonus()
    if self.debuff then return end
    if self.ability.set == "Joker" then
        local n = self.ability.name
        if n == "Golden Joker" then return self.ability.extra end
        if n == "Cloud 9" then
            local t = count_in_deck(function(c) return c:get_id() == 9 end)
            if t > 0 then return self.ability.extra * t end
        end
        if n == "Rocket" then return self.ability.extra.dollars end
        if n == "Satellite" then
            local used = 0
            for k, v in pairs(GAME.consumeable_usage) do if v.set == "Planet" then used = used + 1 end end
            if used == 0 then return end
            return self.ability.extra * used
        end
        if n == "Delayed Gratification" and GAME.current_round.discards_used == 0 and GAME.current_round.discards_left > 0 then
            return GAME.current_round.discards_left * self.ability.extra
        end
    end
end

-- add_to_deck / remove_from_deck: the passive effects of jokers/vouchers
function Card:add_to_deck(from_debuff)
    if self.added_to_deck then return end
    self.added_to_deck = true
    if self.ability.set == "Enhanced" or self.ability.set == "Default" then return end
    if self.ability.h_size ~= 0 then HAND.limit = HAND.limit + self.ability.h_size end
    if self.ability.d_size > 0 then
        GAME.round_resets.discards = GAME.round_resets.discards + self.ability.d_size
        ease_discard(self.ability.d_size)
    end
    local n = self.ability.name
    if n == "Credit Card" then GAME.bankrupt_at = GAME.bankrupt_at - self.ability.extra end
    if n == "Chicot" and BLIND and BLIND.boss and not BLIND.disabled then
        blind_disable(); emit_msg(self, "Boss Disabled", "other")
    end
    if n == "Chaos the Clown" then
        GAME.current_round.free_rerolls = GAME.current_round.free_rerolls + 1
        calculate_reroll_cost(true)
    end
    if n == "Turtle Bean" then HAND.limit = HAND.limit + self.ability.extra.h_size end
    if n == "Oops! All 6s" then GAME.probabilities.normal = GAME.probabilities.normal * 2 end
    if n == "To the Moon" then GAME.interest_amount = GAME.interest_amount + self.ability.extra end
    if n == "Troubadour" then
        HAND.limit = HAND.limit + self.ability.extra.h_size
        GAME.round_resets.hands = GAME.round_resets.hands + self.ability.extra.h_plays
    end
    if n == "Stuntman" then HAND.limit = HAND.limit - self.ability.extra.h_size end
    if n == "Astronomer" then refresh_costs() end
    if self.edition and self.edition.negative then
        if from_debuff then
            self.ability.queue_negative_removal = nil
        else
            if self.ability.consumeable then CONS.limit = CONS.limit + 1
            else JOKERS.limit = JOKERS.limit + 1 end
        end
    end
end

function Card:remove_from_deck(from_debuff)
    if not self.added_to_deck then return end
    self.added_to_deck = false
    if self.ability.set == "Enhanced" or self.ability.set == "Default" then return end
    if self.ability.h_size ~= 0 then HAND.limit = HAND.limit - self.ability.h_size end
    if self.ability.d_size > 0 then
        GAME.round_resets.discards = GAME.round_resets.discards - self.ability.d_size
        ease_discard(-self.ability.d_size)
    end
    local n = self.ability.name
    if n == "Credit Card" then GAME.bankrupt_at = GAME.bankrupt_at + self.ability.extra end
    if n == "Chaos the Clown" then
        GAME.current_round.free_rerolls = GAME.current_round.free_rerolls - 1
        calculate_reroll_cost(true)
    end
    if n == "Turtle Bean" then HAND.limit = HAND.limit - self.ability.extra.h_size end
    if n == "Oops! All 6s" then GAME.probabilities.normal = GAME.probabilities.normal / 2 end
    if n == "To the Moon" then GAME.interest_amount = GAME.interest_amount - self.ability.extra end
    if n == "Troubadour" then
        HAND.limit = HAND.limit - self.ability.extra.h_size
        GAME.round_resets.hands = GAME.round_resets.hands - self.ability.extra.h_plays
    end
    if n == "Stuntman" then HAND.limit = HAND.limit + self.ability.extra.h_size end
    if n == "Astronomer" then refresh_costs() end
    if self.edition and self.edition.negative then
        if from_debuff then
            self.ability.queue_negative_removal = true
        else
            if self.ability.consumeable then CONS.limit = CONS.limit - 1
            else JOKERS.limit = JOKERS.limit - 1 end
        end
    end
end

-- Remove a card from the game entirely (destroyed / sold / used).
function Card:remove()
    self.removed = true
    if self.area then area_remove(self.area, self) end
    self:remove_from_deck()
    if self.ability.queue_negative_removal then
        if self.ability.consumeable then CONS.limit = CONS.limit - 1
        else JOKERS.limit = JOKERS.limit - 1 end
    end
    if self.base and self.playing_card_front then
        remove_value(PLAYING_CARDS, self)
        remove_value(HAND.cards, self); remove_value(HAND.highlighted, self)
        remove_value(DECK.cards, self); remove_value(DISCARD.cards, self)
        remove_value(PLAY.cards, self)
    end
end

-- copy_card(other, new_card, playing_card, strip_edition)
function copy_card(other, new_card, strip_edition)
    new_card = new_card or setmetatable({sort_id = next_sort_id}, Card)
    next_sort_id = next_sort_id + 1
    local was_added = new_card.added_to_deck
    new_card:set_ability(other.config_center, true)
    new_card.ability.type = other.ability.type
    if other.base then new_card:set_base({suit = other.base.suit, value = other.base.value}) end
    for k, v in pairs(other.ability) do
        if type(v) == "table" then new_card.ability[k] = deep_copy(v) else new_card.ability[k] = v end
    end
    if not strip_edition then
        local e = other.edition
        new_card:set_edition(e and {[e.type] = true} or nil)
    end
    new_card:set_seal(other.seal)
    new_card.debuff = other.debuff
    new_card.added_to_deck = was_added
    new_card:set_cost()
    return new_card
end

-- Inflation challenge: every purchase raises all prices by $1
function apply_inflation()
    if GAME.modifiers.inflation then
        GAME.inflation = GAME.inflation + 1
        refresh_costs()
    end
end

-- pinned Jokers (On a Knife's Edge) always stay on the left
function enforce_pinned()
    local pinned, rest = {}, {}
    for _, j in ipairs(JOKERS.cards) do
        if j.ability.pinned then table.insert(pinned, j) else table.insert(rest, j) end
    end
    if #pinned == 0 then return end
    for _, j in ipairs(rest) do table.insert(pinned, j) end
    JOKERS.cards = pinned
end

function refresh_costs()
    for _, a in ipairs({JOKERS, CONS}) do for _, c in ipairs(a.cards) do c:set_cost() end end
    if SHOP then
        for _, a in ipairs({SHOP.jokers, SHOP.boosters, SHOP.vouchers}) do
            for _, c in ipairs(a.cards) do c:set_cost() end
        end
    end
end

-- ---------------------------------------------------------------------
-- Queries
-- ---------------------------------------------------------------------
function find_joker(name, non_debuff)
    local found = {}
    if JOKERS then
        for _, v in ipairs(JOKERS.cards) do
            if v.ability.name == name and (non_debuff or not v.debuff) then table.insert(found, v) end
        end
    end
    if CONS then
        for _, v in ipairs(CONS.cards) do
            if v.ability.name == name and (non_debuff or not v.debuff) then table.insert(found, v) end
        end
    end
    return found
end

function count_in_deck(pred)
    local n = 0
    for _, c in ipairs(PLAYING_CARDS) do if pred(c) then n = n + 1 end end
    return n
end

-- keys currently "in use" (Balatro's G.GAME.used_jokers)
function key_in_use(key)
    for _, a in ipairs({JOKERS, CONS, PACK_AREA, SHOP and SHOP.jokers, TEMP_CREATED}) do
        if a then for _, c in ipairs(a.cards) do if c.key == key then return true end end end
    end
    return false
end

-- ---------------------------------------------------------------------
-- Pools / creation (common_events.lua equivalents)
-- ---------------------------------------------------------------------
function get_current_pool(_type, _rarity, _legendary)
    local pool, starting = {}, nil
    if _type == "Joker" then
        local rarity = _rarity or pseudorandom("rarity")
        rarity = (_legendary and 4) or (rarity > 0.95 and 3) or (rarity > 0.7 and 2) or 1
        starting = RARITY_POOLS[rarity]
    else
        starting = POOLS[_type]
    end
    local showman = next(find_joker("Showman"))
    for _, v in ipairs(starting) do
        local add = nil
        if _type == "Enhanced" then
            add = true
        elseif _type == "Tag" then
            if not v.min_ante or v.min_ante <= GAME.round_resets.ante then add = true end
        elseif not (key_in_use(v.key) and not showman) then
            if v.set == "Voucher" then
                if not GAME.used_vouchers[v.key] then
                    local include = true
                    if v.requires then
                        for _, vv in pairs(v.requires) do
                            if not GAME.used_vouchers[vv] then include = false end
                        end
                    end
                    if SHOP then
                        for _, vv in ipairs(SHOP.vouchers.cards) do if vv.key == v.key then include = false end end
                    end
                    if include then add = true end
                end
            elseif v.set == "Planet" then
                if not v.config.softlock or GAME.hands[v.config.hand_type].played > 0 then add = true end
            elseif v.enhancement_gate then
                for _, c in ipairs(PLAYING_CARDS) do
                    if c.key == v.enhancement_gate then add = true; break end
                end
            else
                add = true
            end
            if v.name == "Black Hole" or v.name == "The Soul" then add = false end
        end
        if v.key == "j_gros_michel" and GAME.pool_flags.gros_michel_extinct then add = nil end
        if v.key == "j_cavendish" and not GAME.pool_flags.gros_michel_extinct then add = nil end
        if add and not GAME.banned_keys[v.key] then table.insert(pool, v.key) end
    end
    if #pool == 0 then
        if _type == "Tarot" or _type == "Tarot_Planet" then pool = {"c_strength"}
        elseif _type == "Planet" then pool = {"c_pluto"}
        elseif _type == "Spectral" then pool = {"c_incantation"}
        elseif _type == "Voucher" then pool = {"v_blank"}
        elseif _type == "Tag" then pool = {"tag_handy"}
        else pool = {"j_joker"} end
    end
    return pool
end

function poll_edition(_key, _mod, _no_neg, _guaranteed)
    _mod = _mod or 1
    local p = pseudorandom(_key)
    if _guaranteed then
        if p > 1 - 0.003 * 25 and not _no_neg then return {negative = true}
        elseif p > 1 - 0.006 * 25 then return {polychrome = true}
        elseif p > 1 - 0.02 * 25 then return {holo = true}
        elseif p > 1 - 0.04 * 25 then return {foil = true} end
    else
        if p > 1 - 0.003 * _mod and not _no_neg then return {negative = true}
        elseif p > 1 - 0.006 * GAME.edition_rate * _mod then return {polychrome = true}
        elseif p > 1 - 0.02 * GAME.edition_rate * _mod then return {holo = true}
        elseif p > 1 - 0.04 * GAME.edition_rate * _mod then return {foil = true} end
    end
    return nil
end

function random_front()
    return {suit = SUIT_LIST[math.random(4)], value = VALUE_LIST[math.random(13)]}
end

-- create_card(_type, area, legendary, _rarity, skip_mat, soulable, forced_key)
-- area: "shop" / "pack" / JOKERS / CONS (only used for sticker logic)
function create_card(_type, area, legendary, _rarity, skip_materialize, soulable, forced_key)
    local center = nil
    local showman = next(find_joker("Showman"))
    if not forced_key and soulable and not GAME.banned_keys["c_soul"] then
        if (_type == "Tarot" or _type == "Spectral" or _type == "Tarot_Planet") and
            not (key_in_use("c_soul") and not showman) then
            if pseudorandom("soul") > 0.997 then forced_key = "c_soul" end
        end
        if (_type == "Planet" or _type == "Spectral") and not (key_in_use("c_black_hole") and not showman) then
            if pseudorandom("soul") > 0.997 then forced_key = "c_black_hole" end
        end
    end
    if _type == "Base" then forced_key = "c_base" end
    if forced_key and not GAME.banned_keys[forced_key] then
        center = P[forced_key]
        _type = (center.set ~= "Default" and center.set or _type)
    else
        local pool = get_current_pool(_type, _rarity, legendary)
        center = P[pseudorandom_element(pool)]
    end
    local front = nil
    if _type == "Base" or _type == "Enhanced" then front = random_front() end
    local card = Card.new(center, front)
    if _type == "Joker" then
        if GAME.modifiers.all_eternal then card:set_eternal(true) end
        if area == "shop" or area == "pack" then
            local poll = pseudorandom("etperpoll")
            if GAME.modifiers.enable_eternals_in_shop and poll > 0.7 then
                card:set_eternal(true)
            elseif GAME.modifiers.enable_perishables_in_shop and poll > 0.4 and poll <= 0.7 then
                card:set_perishable(true)
            end
            if GAME.modifiers.enable_rentals_in_shop and pseudorandom("ssjr") > 0.7 then
                card:set_rental(true)
            end
        end
        card:set_edition(poll_edition("edi"))
    end
    -- reserve the key so the same batch doesn't duplicate it
    if TEMP_CREATED then table.insert(TEMP_CREATED.cards, card) end
    return card
end

function create_playing_card(front, center, to_hand)
    local c = Card.new(center or P.c_base, front or random_front())
    table.insert(PLAYING_CARDS, c)
    if to_hand then area_add(HAND, c) else area_add(DECK, c) end
    if BLIND then blind_debuff_card(c) end
    return c
end

function add_joker(key, edition, eternal)
    local c = Card.new(P[key])
    if edition then c:set_edition({[edition] = true}) end
    c:add_to_deck()
    area_add(JOKERS, c)
    if eternal then c:set_eternal(true) end
    return c
end

-- Called when playing cards are added to the deck (Hologram etc.)
function playing_card_joker_effects(cards)
    for i = 1, #JOKERS.cards do
        JOKERS.cards[i]:calculate_joker({playing_card_added = true, cards = cards})
    end
end

-- ---------------------------------------------------------------------
-- Economy / counters
-- ---------------------------------------------------------------------
function ease_dollars(mod)
    GAME.dollars = GAME.dollars + mod
    if UI_on_dollars then UI_on_dollars(mod) end
end
function ease_discard(mod)
    GAME.current_round.discards_left = math.max(0, GAME.current_round.discards_left + mod)
end
function ease_hands_played(mod)
    GAME.current_round.hands_left = GAME.current_round.hands_left + mod
end

function level_up_hand(card, hand, instant, amount)
    amount = amount or 1
    local h = GAME.hands[hand]
    h.level = math.max(0, h.level + amount)
    h.mult = math.max(h.s_mult + h.l_mult * (h.level - 1), 1)
    h.chips = math.max(h.s_chips + h.l_chips * (h.level - 1), 0)
    if UI_on_level_up then UI_on_level_up(hand, amount) end
end

function calculate_reroll_cost(skip_increment)
    local cr = GAME.current_round
    if cr.free_rerolls < 0 then cr.free_rerolls = 0 end
    if cr.free_rerolls > 0 then cr.reroll_cost = 0; return end
    cr.reroll_cost_increase = cr.reroll_cost_increase or 0
    if not skip_increment then cr.reroll_cost_increase = cr.reroll_cost_increase + 1 end
    cr.reroll_cost = (GAME.round_resets.temp_reroll_cost or GAME.round_resets.reroll_cost) + cr.reroll_cost_increase
end

function set_consumeable_usage(card)
    if card.config_center.set == "Tarot" or card.config_center.set == "Planet" then
        local fool = card.key ~= "c_fool"
        if fool then GAME.last_tarot_planet = card.key end
    end
    GAME.consumeable_usage[card.key] = GAME.consumeable_usage[card.key] or {count = 0, set = card.ability.set}
    GAME.consumeable_usage[card.key].count = GAME.consumeable_usage[card.key].count + 1
    GAME.consumeable_usage_total = GAME.consumeable_usage_total or {tarot = 0, planet = 0, spectral = 0, tarot_planet = 0, all = 0}
    local t = GAME.consumeable_usage_total
    if card.config_center.set == "Tarot" then t.tarot = t.tarot + 1; t.tarot_planet = t.tarot_planet + 1
    elseif card.config_center.set == "Planet" then t.planet = t.planet + 1; t.tarot_planet = t.tarot_planet + 1
    elseif card.config_center.set == "Spectral" then t.spectral = t.spectral + 1 end
    t.all = t.all + 1
end

-- ---------------------------------------------------------------------
-- Blind amounts / bosses / per-round cards
-- ---------------------------------------------------------------------
local BLIND_AMOUNTS = {
    {300, 800, 2000, 5000, 11000, 20000, 35000, 50000},
    {300, 900, 2600, 8000, 20000, 36000, 60000, 100000},
    {300, 1000, 3200, 9000, 25000, 60000, 110000, 200000},
}
function get_blind_amount(ante)
    local k = 0.75
    local amounts = BLIND_AMOUNTS[GAME.modifiers.scaling or 1]
    if ante < 1 then return 100 end
    if ante <= 8 then return amounts[ante] end
    local a, b, c, d = amounts[8], 1.6, ante - 8, 1 + 0.2 * (ante - 8)
    local amount = math.floor(a * (b + (k * c) ^ d) ^ c)
    if amount > 1e300 then return amount end
    amount = amount - amount % (10 ^ math.floor(math.log10(amount) - 1))
    return amount
end

function get_new_boss()
    local ante = GAME.round_resets.ante
    local eligible = {}
    for k, v in pairs(P_BLINDS) do
        if v.boss then
            if not v.boss.showdown and (v.boss.min <= math.max(1, ante) and (math.max(1, ante) % GAME.win_ante ~= 0 or ante < 2)) then
                eligible[k] = true
            elseif v.boss.showdown and ante % GAME.win_ante == 0 and ante >= 2 then
                eligible[k] = true
            end
        end
    end
    for k in pairs(GAME.banned_keys) do eligible[k] = nil end
    local min_use = 100
    for k in pairs(eligible) do
        eligible[k] = GAME.bosses_used[k]
        if eligible[k] <= min_use then min_use = eligible[k] end
    end
    for k in pairs(eligible) do if eligible[k] > min_use then eligible[k] = nil end end
    local _, boss = pseudorandom_element(eligible)
    GAME.bosses_used[boss] = GAME.bosses_used[boss] + 1
    return boss
end

function get_next_voucher_key()
    return pseudorandom_element(get_current_pool("Voucher"))
end

function get_next_tag_key()
    return pseudorandom_element(get_current_pool("Tag"))
end

function reset_idol_card()
    local cr = GAME.current_round
    cr.idol_card = {rank = "Ace", suit = "Spades", id = 14}
    local valid = {}
    for _, v in ipairs(PLAYING_CARDS) do if v.ability.effect ~= "Stone Card" then table.insert(valid, v) end end
    if valid[1] then
        local c = pick(valid)
        cr.idol_card = {rank = c.base.value, suit = c.base.suit, id = c.base.id}
    end
end
function reset_mail_rank()
    local cr = GAME.current_round
    cr.mail_card = {rank = "Ace", id = 14}
    local valid = {}
    for _, v in ipairs(PLAYING_CARDS) do if v.ability.effect ~= "Stone Card" then table.insert(valid, v) end end
    if valid[1] then
        local c = pick(valid)
        cr.mail_card = {rank = c.base.value, id = c.base.id}
    end
end
function reset_ancient_card()
    local suits = {}
    for _, s in ipairs(SUIT_LIST) do
        if s ~= GAME.current_round.ancient_card.suit then table.insert(suits, s) end
    end
    GAME.current_round.ancient_card.suit = pick(suits)
end
function reset_castle_card()
    local cr = GAME.current_round
    cr.castle_card = {suit = "Spades"}
    local valid = {}
    for _, v in ipairs(PLAYING_CARDS) do if v.ability.effect ~= "Stone Card" then table.insert(valid, v) end end
    if valid[1] then cr.castle_card.suit = pick(valid).base.suit end
end

-- ---------------------------------------------------------------------
-- Game object (Game:init_game_object)
-- ---------------------------------------------------------------------
function init_game_object()
    local bosses_used = {}
    for k, v in pairs(P_BLINDS) do if v.boss then bosses_used[k] = 0 end end
    local hands = {}
    local defs = {
        ["Flush Five"] = {false, 1, 16, 160, 3, 50}, ["Flush House"] = {false, 2, 14, 140, 4, 40},
        ["Five of a Kind"] = {false, 3, 12, 120, 3, 35}, ["Straight Flush"] = {true, 4, 8, 100, 4, 40},
        ["Four of a Kind"] = {true, 5, 7, 60, 3, 30}, ["Full House"] = {true, 6, 4, 40, 2, 25},
        ["Flush"] = {true, 7, 4, 35, 2, 15}, ["Straight"] = {true, 8, 4, 30, 3, 30},
        ["Three of a Kind"] = {true, 9, 3, 30, 2, 20}, ["Two Pair"] = {true, 10, 2, 20, 1, 20},
        ["Pair"] = {true, 11, 2, 10, 1, 15}, ["High Card"] = {true, 12, 1, 5, 1, 10},
    }
    for name, d in pairs(defs) do
        hands[name] = {visible = d[1], order = d[2], mult = d[3], chips = d[4], s_mult = d[3],
                       s_chips = d[4], level = 1, l_mult = d[5], l_chips = d[6], played = 0,
                       played_this_round = 0}
    end
    return {
        won = false, win_ante = 8, stake = 1, modifiers = {},
        starting_params = {dollars = 4, hand_size = 8, discards = 3, hands = 4, reroll_cost = 5,
                           joker_slots = 5, ante_scaling = 1, consumable_slots = 2,
                           no_faces = false, erratic_suits_and_ranks = false},
        banned_keys = {}, round = 0, probabilities = {normal = 1}, bosses_used = bosses_used,
        starting_deck_size = 52, ecto_minus = 1, skips = 0, edition_rate = 1, joker_rate = 20,
        tarot_rate = 4, planet_rate = 4, spectral_rate = 0, playing_card_rate = 0,
        discount_percent = 0, interest_cap = 25, interest_amount = 1, inflation = 0,
        hands_played = 0, unused_discards = 0, perishable_rounds = 5, rental_rate = 3,
        chips = 0, dollars = 0, bankrupt_at = 0, pool_flags = {}, used_vouchers = {},
        consumeable_usage = {}, last_tarot_planet = nil, tags = {},
        current_round = {
            idol_card = {suit = "Spades", rank = "Ace", id = 14}, mail_card = {rank = "Ace", id = 14},
            ancient_card = {suit = "Spades"}, castle_card = {suit = "Spades"},
            hands_left = 0, hands_played = 0, discards_left = 0, discards_used = 0,
            reroll_cost = 5, reroll_cost_increase = 0, free_rerolls = 0,
            most_played_poker_hand = "High Card", used_packs = {}, voucher = nil,
        },
        round_resets = {hands = 1, discards = 1, reroll_cost = 1, ante = 1, blind_ante = 1,
                        blind_states = {Small = "Select", Big = "Upcoming", Boss = "Upcoming"},
                        blind_choices = {Small = "bl_small", Big = "bl_big"},
                        boss_rerolled = false, blind_tags = {}},
        round_bonus = {next_hands = 0, discards = 0},
        shop = {joker_max = 2},
        hands = hands,
    }
end

function new_areas(game)
    JOKERS = new_area(game.starting_params.joker_slots)
    CONS = new_area(game.starting_params.consumable_slots)
    HAND = new_area(game.starting_params.hand_size)
    DECK = new_area()
    DISCARD = new_area()
    PLAY = new_area()
    PLAYING_CARDS = {}
    PACK_AREA = nil
    SHOP = nil
    TEMP_CREATED = nil
end
