-- =====================================================================
-- consumables.lua - Card:use_consumeable / can_use_consumeable
-- (port of Balatro's card.lua). HAND.highlighted are the selected cards.
-- =====================================================================

local function cons_add(set, forced, legendary, rarity)
    local c
    if set == "Joker" then
        c = create_card("Joker", JOKERS, legendary, rarity, nil, nil, forced)
        c:add_to_deck(); area_add(JOKERS, c)
    else
        c = create_card(set, CONS, nil, nil, nil, nil, forced)
        c:add_to_deck(); area_add(CONS, c)
    end
    return c
end

local function destroy_playing_cards(list)
    for _, c in ipairs(list) do
        if c.ability.name == "Glass Card" then c.shattered = true end
        c.destroyed = true
    end
    for _, j in ipairs(shallow_copy(JOKERS.cards)) do
        j:calculate_joker({remove_playing_cards = true, removed = list})
    end
    for _, c in ipairs(list) do c:remove() end
    flush_destroy()
end

local function editionless_jokers()
    local t = {}
    for _, v in ipairs(JOKERS.cards) do
        if v.ability.set == "Joker" and not v.edition then table.insert(t, v) end
    end
    return t
end

function Card:use_consumeable(area, copier)
    set_consumeable_usage(self)
    if self.debuff then return nil end
    local ab = self.ability
    local cc = ab.consumeable
    local name = ab.name
    local hl = shallow_copy(HAND.highlighted)

    if cc.mod_conv or cc.suit_conv then
        if name == "Death" then
            local rightmost = hl[#hl]
            for i = 1, #hl do
                if hl[i] ~= rightmost then
                    local keep_area = hl[i].area
                    copy_card(rightmost, hl[i])
                    hl[i].area = keep_area
                end
            end
        elseif name == "Strength" then
            for _, card in ipairs(hl) do
                local id = card.base.id == 14 and 2 or math.min(card.base.id + 1, 14)
                card:set_base({suit = card.base.suit, value = ID_VALUE[id]})
            end
        elseif cc.suit_conv then
            for _, card in ipairs(hl) do card:change_suit(cc.suit_conv) end
        else
            for _, card in ipairs(hl) do card:set_ability(P[cc.mod_conv]) end
        end
        HAND.highlighted = {}
    end

    if name == "Black Hole" then
        for k in pairs(GAME.hands) do level_up_hand(self, k, true) end
    end
    if name == "Talisman" or name == "Deja Vu" or name == "Trance" or name == "Medium" then
        hl[1]:set_seal(ab.extra)
        HAND.highlighted = {}
    end
    if name == "Aura" then
        hl[1]:set_edition(poll_edition("aura", nil, true, true))
        HAND.highlighted = {}
    end
    if name == "Cryptid" then
        local new = {}
        for i = 1, ab.extra do
            local c = copy_card(hl[1])
            c.added_to_deck = false
            table.insert(PLAYING_CARDS, c)
            area_add(HAND, c)
            table.insert(new, c)
        end
        playing_card_joker_effects(new)
        HAND.highlighted = {}
    end
    if name == "Sigil" or name == "Ouija" then
        if name == "Sigil" then
            local s = SUIT_LIST[math.random(4)]
            for _, card in ipairs(HAND.cards) do card:set_base({suit = s, value = card.base.value}) end
        else
            local v = VALUE_LIST[math.random(13)]
            for _, card in ipairs(HAND.cards) do card:set_base({suit = card.base.suit, value = v}) end
            HAND.limit = HAND.limit - 1
        end
        for _, card in ipairs(HAND.cards) do if BLIND then blind_debuff_card(card) end end
    end
    if cc.hand_type then
        level_up_hand(copier or self, cc.hand_type)
    end
    if cc.remove_card then
        local destroyed = {}
        if name == "The Hanged Man" then
            for i = #hl, 1, -1 do table.insert(destroyed, hl[i]) end
        elseif name == "Familiar" or name == "Grim" or name == "Incantation" then
            table.insert(destroyed, pick(HAND.cards))
            local new = {}
            for i = 1, ab.extra do
                local rank, suit
                if name == "Familiar" then rank = pick({"Jack", "Queen", "King"})
                elseif name == "Grim" then rank = "Ace"
                else rank = pick({"2", "3", "4", "5", "6", "7", "8", "9", "10"}) end
                suit = SUIT_LIST[math.random(4)]
                local pool = {}
                for _, v in ipairs(POOLS.Enhanced) do if v.key ~= "m_stone" then table.insert(pool, v) end end
                local c = create_playing_card({suit = suit, value = rank}, pick(pool), true)
                table.insert(new, c)
            end
            playing_card_joker_effects(new)
        end
        HAND.highlighted = {}
        destroy_playing_cards(destroyed)
    elseif name == "Immolate" then
        local temp = shallow_copy(HAND.cards)
        shuffle(temp)
        local destroyed = {}
        for i = 1, ab.extra.destroy do if temp[i] then table.insert(destroyed, temp[i]) end end
        ease_dollars(ab.extra.dollars)
        HAND.highlighted = {}
        destroy_playing_cards(destroyed)
    end
    if name == "The Fool" then
        if CONS.limit > #CONS.cards and GAME.last_tarot_planet then
            cons_add("Tarot_Planet", GAME.last_tarot_planet)
        end
    end
    if name == "The Hermit" then
        ease_dollars(math.max(0, math.min(GAME.dollars, ab.extra)))
    end
    if name == "Temperance" then
        update_joker_values()
        ease_dollars(ab.money or 0)
    end
    if name == "The Emperor" or name == "The High Priestess" then
        local n = math.min(cc.tarots or cc.planets, CONS.limit - #CONS.cards)
        for i = 1, n do
            cons_add(name == "The Emperor" and "Tarot" or "Planet")
        end
    end
    if name == "Judgement" or name == "The Soul" then
        cons_add("Joker", nil, name == "The Soul")
    end
    if name == "Ankh" then
        local deletable = {}
        for _, v in ipairs(JOKERS.cards) do if not v.ability.eternal then table.insert(deletable, v) end end
        local chosen = pick(JOKERS.cards)
        for _, v in ipairs(deletable) do if v ~= chosen then v:remove() end end
        local c = copy_card(chosen, nil, chosen.edition and chosen.edition.negative)
        c.added_to_deck = false
        c:add_to_deck()
        if c.edition and c.edition.negative then c:set_edition(nil) end
        area_add(JOKERS, c)
    end
    if name == "Wraith" then
        cons_add("Joker", nil, nil, 0.99)
        if GAME.dollars ~= 0 then ease_dollars(-GAME.dollars) end
    end
    if name == "The Wheel of Fortune" or name == "Ectoplasm" or name == "Hex" then
        local pool = editionless_jokers()
        if name == "Ectoplasm" or name == "Hex" or pseudorandom("wheel") < GAME.probabilities.normal / ab.extra then
            local card = pick(pool)
            if card then
                local ed
                if name == "Ectoplasm" then ed = {negative = true}
                elseif name == "Hex" then ed = {polychrome = true}
                else ed = poll_edition("wheel_of_fortune", nil, true, true) end
                card:set_edition(ed)
                if name == "Hex" then
                    for _, v in ipairs(shallow_copy(JOKERS.cards)) do
                        if v ~= card and not v.ability.eternal then v:remove() end
                    end
                end
                if name == "Ectoplasm" then
                    GAME.ecto_minus = GAME.ecto_minus or 1
                    HAND.limit = HAND.limit - GAME.ecto_minus
                    GAME.ecto_minus = GAME.ecto_minus + 1
                end
            end
        else
            emit_msg(self, "Nope!", "other")
        end
    end
end

-- in_round: true while a blind is being played or a Tarot/Spectral
-- pack has dealt cards to the hand.
function Card:can_use_consumeable(hand_available)
    local ab = self.ability
    local cc = ab.consumeable
    local name = ab.name
    local in_this_area = self.area == CONS
    if name == "The Hermit" or cc.hand_type or name == "Temperance" or name == "Black Hole" then return true end
    if name == "The Wheel of Fortune" then
        for _, v in ipairs(JOKERS.cards) do if v.ability.set == "Joker" and not v.edition then return true end end
    end
    if name == "Ankh" then
        for _, v in ipairs(JOKERS.cards) do
            if v.ability.set == "Joker" and JOKERS.limit > 1 then return true end
        end
    end
    if name == "Aura" then
        if hand_available and #HAND.highlighted == 1 and not HAND.highlighted[1].edition then return true end
    end
    if name == "Ectoplasm" or name == "Hex" then
        for _, v in ipairs(JOKERS.cards) do if v.ability.set == "Joker" and not v.edition then return true end end
    end
    if name == "The Emperor" or name == "The High Priestess" then
        if #CONS.cards < CONS.limit or in_this_area then return true end
    end
    if name == "The Fool" then
        if (#CONS.cards < CONS.limit or in_this_area) and GAME.last_tarot_planet and GAME.last_tarot_planet ~= "c_fool" then
            return true
        end
    end
    if name == "Judgement" or name == "The Soul" or name == "Wraith" then
        if #JOKERS.cards < JOKERS.limit then return true end
        return false
    end
    if hand_available then
        if cc.max_highlighted then
            local mod_num = math.min(5, cc.max_highlighted)
            if mod_num >= #HAND.highlighted and #HAND.highlighted >= (cc.min_highlighted or 1) then return true end
        end
        if (name == "Familiar" or name == "Grim" or name == "Incantation" or name == "Immolate" or
            name == "Sigil" or name == "Ouija") and #HAND.cards > 1 then
            return true
        end
    end
    return false
end

-- Ankh needs a free slot check before use (check_use)
function Card:check_use()
    if self.ability.name == "Ankh" and #JOKERS.cards >= JOKERS.limit then return true end
end
