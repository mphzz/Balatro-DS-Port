-- =====================================================================
-- jokers.lua - Card:calculate_joker (port of Balatro's card.lua)
-- =====================================================================
-- Every joker is driven by the same "context" system as the original:
--   context.individual + cardarea=="play"  -> a scoring card is scored
--   context.individual + cardarea=="hand"  -> a held card is evaluated
--   context.repetition                      -> retrigger counts
--   context.joker_main (cardarea=="jokers") -> main joker effect
--   context.before / context.after          -> hand-played hooks
--   context.discard / pre_discard, setting_blind, end_of_round,
--   selling_self / selling_card, open_booster, skipping_booster,
--   reroll_shop, ending_shop, skip_blind, using_consumeable,
--   playing_card_added, remove_playing_cards, cards_destroyed,
--   first_hand_drawn, destroying_card, debuffed_hand, other_joker
-- Returned tables use the original keys: chips, mult, x_mult, dollars
-- (per card) or chip_mod, mult_mod, Xmult_mod (joker main), plus
-- repetitions, message, level_up, remove, saved.
-- =====================================================================

local function has_room() return #CONS.cards < CONS.limit end
local function add_cons(set, forced)
    local c = create_card(set, CONS, nil, nil, nil, nil, forced)
    c:add_to_deck()
    area_add(CONS, c)
    return c
end

-- deferred joker destruction (Balatro used events for this)
PENDING_DESTROY = {}
function schedule_destroy(card, msg)
    if card.getting_sliced then return end
    card.getting_sliced = true
    table.insert(PENDING_DESTROY, card)
    if msg then emit_msg(card, msg, "other") end
end
function flush_destroy()
    for _, c in ipairs(PENDING_DESTROY) do
        if c.ability.name == "Gros Michel" then GAME.pool_flags.gros_michel_extinct = true end
        c:remove()
    end
    PENDING_DESTROY = {}
end

local function poker_has(context, h) return context.poker_hands and next(context.poker_hands[h]) end

function Card:calculate_joker(context)
    if self.debuff then return nil end
    local ab = self.ability
    local name = ab.name

    if ab.set == "Planet" and not self.debuff then
        if context.joker_main then
            if GAME.used_vouchers.v_observatory and ab.consumeable.hand_type == context.scoring_name then
                return {message = "X" .. P.v_observatory.config.extra, Xmult_mod = P.v_observatory.config.extra}
            end
        end
    end
    if ab.set ~= "Joker" then return nil end

    if name == "Blueprint" or name == "Brainstorm" then
        local other = nil
        if name == "Blueprint" then
            for i = 1, #JOKERS.cards do if JOKERS.cards[i] == self then other = JOKERS.cards[i + 1] end end
        else
            other = JOKERS.cards[1]
        end
        if other and other ~= self and other.config_center.blueprint_compat then
            context.blueprint = (context.blueprint and (context.blueprint + 1)) or 1
            context.blueprint_card = context.blueprint_card or self
            if context.blueprint > #JOKERS.cards + 1 then return end
            local ret = other:calculate_joker(context)
            context.blueprint = context.blueprint - 1
            if context.blueprint == 0 then context.blueprint = nil; context.blueprint_card = nil end
            if ret then
                ret.card = context.blueprint_card or self
                return ret
            end
        end
        return
    end

    local me = context.blueprint_card or self

    -- -----------------------------------------------------------------
    if context.open_booster then
        if name == "Hallucination" and has_room() then
            if pseudorandom("halu") < GAME.probabilities.normal / ab.extra then
                add_cons("Tarot"); emit_msg(me, "+Tarot", "tarot")
            end
        end
    elseif context.buying_card then
    elseif context.selling_self then
        if name == "Luchador" then
            if BLIND and BLIND.boss and not BLIND.disabled then
                emit_msg(me, "Boss Disabled", "other"); blind_disable()
            end
        end
        if name == "Diet Cola" then add_tag("tag_double") end
        if name == "Invisible Joker" and ab.invis_rounds >= ab.extra and not context.blueprint then
            local jokers = {}
            for _, j in ipairs(JOKERS.cards) do if j ~= self then table.insert(jokers, j) end end
            if #jokers > 0 then
                if #JOKERS.cards <= JOKERS.limit then
                    local chosen = pick(jokers)
                    local c = copy_card(chosen, nil, chosen.edition and chosen.edition.negative)
                    if c.ability.invis_rounds then c.ability.invis_rounds = 0 end
                    c:add_to_deck(); area_add(JOKERS, c)
                    emit_msg(me, "Duplicated!", "other")
                else
                    emit_msg(me, "No Room!", "other")
                end
            end
        end
    elseif context.selling_card then
        if name == "Campfire" and not context.blueprint then
            ab.x_mult = ab.x_mult + ab.extra
            emit_msg(self, "Upgrade!", "mult")
        end
        return
    elseif context.reroll_shop then
        if name == "Flash Card" and not context.blueprint then
            ab.mult = ab.mult + ab.extra
            emit_msg(self, "+" .. ab.mult .. " Mult", "mult")
        end
    elseif context.ending_shop then
        if name == "Perkeo" then
            if CONS.cards[1] then
                local c = copy_card(pick(CONS.cards))
                c:set_edition({negative = true})
                c.added_to_deck = false
                c:add_to_deck(); area_add(CONS, c)
                emit_msg(me, "Duplicated!", "other")
            end
        end
        return
    elseif context.skip_blind then
        if name == "Throwback" and not context.blueprint then
            emit_msg(self, "X" .. ab.x_mult .. " Mult", "mult")
        end
        return
    elseif context.skipping_booster then
        if name == "Red Card" and not context.blueprint then
            ab.mult = ab.mult + ab.extra
            emit_msg(self, "+" .. ab.extra .. " Mult", "mult")
        end
        return
    elseif context.playing_card_added and not self.getting_sliced then
        if name == "Hologram" and not context.blueprint and context.cards and context.cards[1] then
            ab.x_mult = ab.x_mult + #context.cards * ab.extra
            emit_msg(self, "X" .. ab.x_mult .. " Mult", "mult")
        end
    elseif context.first_hand_drawn then
        if name == "Certificate" then
            local c = create_playing_card(random_front(), P.c_base, true)
            local r = pseudorandom("certsl")
            if r > 0.75 then c:set_seal("Red") elseif r > 0.5 then c:set_seal("Blue")
            elseif r > 0.25 then c:set_seal("Gold") else c:set_seal("Purple") end
            emit_msg(me, "+1 Card", "other")
            playing_card_joker_effects({c})
        end
    elseif context.setting_blind and not self.getting_sliced then
        if name == "Chicot" and not context.blueprint and context.blind.boss then
            blind_disable(); emit_msg(self, "Boss Disabled", "other")
        end
        if name == "Madness" and not context.blueprint and not context.blind.boss then
            ab.x_mult = ab.x_mult + ab.extra
            local d = {}
            for _, j in ipairs(JOKERS.cards) do
                if j ~= self and not j.ability.eternal and not j.getting_sliced then table.insert(d, j) end
            end
            local victim = #d > 0 and pick(d) or nil
            if victim then schedule_destroy(victim) end
            emit_msg(me, "X" .. ab.x_mult .. " Mult", "mult")
        end
        if name == "Burglar" then
            ease_discard(-GAME.current_round.discards_left)
            ease_hands_played(ab.extra)
            emit_msg(me, "+" .. ab.extra .. " Hands", "chips")
        end
        if name == "Riff-raff" and #JOKERS.cards < JOKERS.limit then
            local n = math.min(2, JOKERS.limit - #JOKERS.cards)
            for i = 1, n do
                local c = create_card("Joker", JOKERS, nil, 0)
                c:add_to_deck(); area_add(JOKERS, c)
            end
            emit_msg(me, "+Joker", "other")
        end
        if name == "Cartomancer" and has_room() then
            add_cons("Tarot"); emit_msg(me, "+Tarot", "tarot")
        end
        if name == "Ceremonial Dagger" and not context.blueprint then
            local pos = index_of(JOKERS.cards, self)
            local sliced = pos and JOKERS.cards[pos + 1]
            if sliced and not sliced.ability.eternal and not sliced.getting_sliced then
                ab.mult = ab.mult + sliced.sell_cost * 2
                schedule_destroy(sliced)
                emit_msg(self, "+" .. ab.mult .. " Mult", "mult")
            end
        end
        if name == "Marble Joker" then
            local c = create_playing_card(random_front(), P.m_stone, false)
            emit_msg(me, "+Stone", "other")
            playing_card_joker_effects({c})
        end
        return
    elseif context.destroying_card and not context.blueprint then
        if name == "Sixth Sense" and #context.full_hand == 1 and context.full_hand[1]:get_id() == 6
            and GAME.current_round.hands_played == 0 then
            if has_room() then
                add_cons("Spectral"); emit_msg(me, "+Spectral", "spectral")
            end
            return true
        end
        return nil
    elseif context.cards_destroyed or context.remove_playing_cards then
        local list = context.glass_shattered or context.removed or {}
        if name == "Caino" and not context.blueprint then
            local faces = 0
            for _, v in ipairs(list) do if v:is_face() then faces = faces + 1 end end
            if faces > 0 then
                ab.caino_xmult = ab.caino_xmult + faces * ab.extra
                emit_msg(self, "X" .. ab.caino_xmult .. " Mult", "mult")
            end
            return
        end
        if name == "Glass Joker" and not context.blueprint then
            local g = 0
            for _, v in ipairs(list) do if v.shattered then g = g + 1 end end
            if g > 0 then
                ab.x_mult = ab.x_mult + ab.extra * g
                emit_msg(self, "X" .. ab.x_mult .. " Mult", "mult")
            end
            return
        end
    elseif context.using_consumeable then
        if name == "Glass Joker" and not context.blueprint and context.consumeable.ability.name == "The Hanged Man" then
            local g = 0
            for _, v in ipairs(context.highlighted or {}) do
                if v.ability.name == "Glass Card" then g = g + 1 end
            end
            if g > 0 then ab.x_mult = ab.x_mult + ab.extra * g; emit_msg(self, "X" .. ab.x_mult .. " Mult", "mult") end
            return
        end
        if name == "Fortune Teller" and not context.blueprint and context.consumeable.ability.set == "Tarot" then
            emit_msg(self, "+" .. (GAME.consumeable_usage_total and GAME.consumeable_usage_total.tarot or 0) .. " Mult", "mult")
        end
        if name == "Constellation" and not context.blueprint and context.consumeable.ability.set == "Planet" then
            ab.x_mult = ab.x_mult + ab.extra
            emit_msg(self, "X" .. ab.x_mult .. " Mult", "mult")
        end
        return
    elseif context.debuffed_hand then
        if name == "Matador" then
            if BLIND.triggered then
                ease_dollars(ab.extra)
                return {message = "$" .. ab.extra, dollars = ab.extra}
            end
        end
    elseif context.pre_discard then
        if name == "Burnt Joker" and GAME.current_round.discards_used <= 0 and not context.hook then
            local text = get_poker_hand_info(context.full_hand)
            if text ~= "" and text ~= "NULL" then
                level_up_hand(me, text, nil, 1)
                emit_msg(me, "Level Up!", "other")
            end
        end
    elseif context.discard then
        if name == "Ramen" and not context.blueprint then
            if ab.x_mult - ab.extra <= 1 then
                schedule_destroy(self, "Eaten!")
                return
            end
            ab.x_mult = ab.x_mult - ab.extra
            return {message = "-X" .. ab.extra .. " Mult", card = self}
        end
        if name == "Yorick" and not context.blueprint then
            if ab.yorick_discards <= 1 then
                ab.yorick_discards = ab.extra.discards
                ab.x_mult = ab.x_mult + ab.extra.xmult
                return {message = "X" .. ab.x_mult .. " Mult", card = self}
            end
            ab.yorick_discards = ab.yorick_discards - 1
            return
        end
        if name == "Trading Card" and not context.blueprint and GAME.current_round.discards_used <= 0
            and #context.full_hand == 1 then
            ease_dollars(ab.extra)
            return {message = "$" .. ab.extra, remove = true, card = self}
        end
        if name == "Castle" and not context.other_card.debuff and
            context.other_card:is_suit(GAME.current_round.castle_card.suit) and not context.blueprint then
            ab.extra.chips = ab.extra.chips + ab.extra.chip_mod
            return {message = "Upgrade!", card = self}
        end
        if name == "Mail-In Rebate" and not context.other_card.debuff and
            context.other_card:get_id() == GAME.current_round.mail_card.id then
            ease_dollars(ab.extra)
            return {message = "$" .. ab.extra, card = me}
        end
        if name == "Hit the Road" and not context.other_card.debuff and
            context.other_card:get_id() == 11 and not context.blueprint then
            ab.x_mult = ab.x_mult + ab.extra
            return {message = "X" .. ab.x_mult .. " Mult", card = self}
        end
        if name == "Green Joker" and not context.blueprint and context.other_card == context.full_hand[#context.full_hand] then
            local prev = ab.mult
            ab.mult = math.max(0, ab.mult - ab.extra.discard_sub)
            if ab.mult ~= prev then return {message = "-" .. ab.extra.discard_sub .. " Mult", card = self} end
        end
        if name == "Faceless Joker" and context.other_card == context.full_hand[#context.full_hand] then
            local f = 0
            for _, v in ipairs(context.full_hand) do if v:is_face() then f = f + 1 end end
            if f >= ab.extra.faces then
                ease_dollars(ab.extra.dollars)
                return {message = "$" .. ab.extra.dollars, card = me}
            end
        end
        return
    elseif context.end_of_round then
        if context.individual then
        elseif context.repetition then
            if context.cardarea == "hand" then
                if name == "Mime" and (next(context.card_effects[1]) or #context.card_effects > 1) then
                    return {message = "Again!", repetitions = ab.extra, card = me}
                end
            end
        elseif not context.blueprint then
            if name == "Campfire" and BLIND.boss and ab.x_mult > 1 then
                ab.x_mult = 1
                return {message = "Reset", card = self}
            end
            if name == "Rocket" and BLIND.boss then
                ab.extra.dollars = ab.extra.dollars + ab.extra.increase
                return {message = "Upgrade!", card = self}
            end
            if name == "Turtle Bean" then
                if ab.extra.h_size - ab.extra.h_mod <= 0 then
                    schedule_destroy(self, "Eaten!")
                    return
                end
                ab.extra.h_size = ab.extra.h_size - ab.extra.h_mod
                HAND.limit = HAND.limit - ab.extra.h_mod
                return {message = "-" .. ab.extra.h_mod .. " Hand Size", card = self}
            end
            if name == "Invisible Joker" then
                ab.invis_rounds = ab.invis_rounds + 1
                if ab.invis_rounds == ab.extra then return {message = "Active!", card = self} end
                return {message = ab.invis_rounds .. "/" .. ab.extra, card = self}
            end
            if name == "Popcorn" then
                if ab.mult - ab.extra <= 0 then
                    schedule_destroy(self, "Eaten!")
                    return
                end
                ab.mult = ab.mult - ab.extra
                return {message = "-" .. ab.extra .. " Mult", card = self}
            end
            if name == "To Do List" then
                local hands = {}
                for k, v in pairs(GAME.hands) do
                    if v.visible and k ~= ab.to_do_poker_hand then table.insert(hands, k) end
                end
                table.sort(hands)
                ab.to_do_poker_hand = pick(hands)
                return {message = "Reset", card = self}
            end
            if name == "Egg" then
                ab.extra_value = ab.extra_value + ab.extra
                self:set_cost()
                return {message = "Value Up!", card = self}
            end
            if name == "Gift Card" then
                for _, v in ipairs(JOKERS.cards) do
                    v.ability.extra_value = (v.ability.extra_value or 0) + ab.extra; v:set_cost()
                end
                for _, v in ipairs(CONS.cards) do
                    v.ability.extra_value = (v.ability.extra_value or 0) + ab.extra; v:set_cost()
                end
                return {message = "Value Up!", card = self}
            end
            if name == "Hit the Road" and ab.x_mult > 1 then
                ab.x_mult = 1
                return {message = "Reset", card = self}
            end
            if name == "Gros Michel" or name == "Cavendish" then
                if pseudorandom("banana") < GAME.probabilities.normal / ab.extra.odds then
                    schedule_destroy(self, "Extinct!")
                    if name == "Gros Michel" then GAME.pool_flags.gros_michel_extinct = true end
                    return
                end
                return {message = "Safe!", card = self}
            end
            if name == "Mr. Bones" and context.game_over and GAME.chips / BLIND.chips >= 0.25 then
                schedule_destroy(self)
                return {message = "Saved!", saved = true, card = self}
            end
        end
    elseif context.individual then
        if context.cardarea == "play" then
            local oc = context.other_card
            if name == "Hiker" then
                oc.ability.perma_bonus = (oc.ability.perma_bonus or 0) + ab.extra
                return {extra = {message = "Upgrade!"}, card = me}
            end
            if name == "Lucky Cat" and oc.lucky_trigger and not context.blueprint then
                ab.x_mult = ab.x_mult + ab.extra
                return {extra = {message = "Upgrade!"}, card = self}
            end
            if name == "Wee Joker" and oc:get_id() == 2 and not context.blueprint then
                ab.extra.chips = ab.extra.chips + ab.extra.chip_mod
                return {extra = {message = "Upgrade!"}, card = self}
            end
            if name == "Photograph" then
                local first_face = nil
                for i = 1, #context.scoring_hand do
                    if context.scoring_hand[i]:is_face() then first_face = context.scoring_hand[i]; break end
                end
                if oc == first_face then return {x_mult = ab.extra, card = me} end
            end
            if name == "8 Ball" and has_room() then
                if oc:get_id() == 8 and pseudorandom("8ball") < GAME.probabilities.normal / ab.extra then
                    add_cons("Tarot")
                    return {extra = {message = "+Tarot"}, card = me}
                end
            end
            if name == "The Idol" and oc:get_id() == GAME.current_round.idol_card.id and
                oc:is_suit(GAME.current_round.idol_card.suit) then
                return {x_mult = ab.extra, card = me}
            end
            if name == "Scary Face" and oc:is_face() then return {chips = ab.extra, card = me} end
            if name == "Smiley Face" and oc:is_face() then return {mult = ab.extra, card = me} end
            if name == "Golden Ticket" and oc.ability.name == "Gold Card" then
                return {dollars = ab.extra, card = me}
            end
            if name == "Scholar" and oc:get_id() == 14 then
                return {chips = ab.extra.chips, mult = ab.extra.mult, card = me}
            end
            if name == "Walkie Talkie" and (oc:get_id() == 10 or oc:get_id() == 4) then
                return {chips = ab.extra.chips, mult = ab.extra.mult, card = me}
            end
            if name == "Business Card" and oc:is_face() and pseudorandom("business") < GAME.probabilities.normal / ab.extra then
                return {dollars = 2, card = me}
            end
            if name == "Fibonacci" then
                local id = oc:get_id()
                if id == 2 or id == 3 or id == 5 or id == 8 or id == 14 then return {mult = ab.extra, card = me} end
            end
            if name == "Even Steven" then
                local id = oc:get_id()
                if id <= 10 and id >= 0 and id % 2 == 0 then return {mult = ab.extra, card = me} end
            end
            if name == "Odd Todd" then
                local id = oc:get_id()
                if (id <= 10 and id >= 0 and id % 2 == 1) or id == 14 then return {chips = ab.extra, card = me} end
            end
            if ab.effect == "Suit Mult" and oc:is_suit(ab.extra.suit) then
                return {mult = ab.extra.s_mult, card = me}
            end
            if name == "Rough Gem" and oc:is_suit("Diamonds") then return {dollars = ab.extra, card = me} end
            if name == "Onyx Agate" and oc:is_suit("Clubs") then return {mult = ab.extra, card = me} end
            if name == "Arrowhead" and oc:is_suit("Spades") then return {chips = ab.extra, card = me} end
            if name == "Bloodstone" and oc:is_suit("Hearts") and pseudorandom("bloodstone") < GAME.probabilities.normal / ab.extra.odds then
                return {x_mult = ab.extra.Xmult, card = me}
            end
            if name == "Ancient Joker" and oc:is_suit(GAME.current_round.ancient_card.suit) then
                return {x_mult = ab.extra, card = me}
            end
            if name == "Triboulet" and (oc:get_id() == 12 or oc:get_id() == 13) then
                return {x_mult = ab.extra, card = me}
            end
        end
        if context.cardarea == "hand" then
            local oc = context.other_card
            if name == "Shoot the Moon" and oc:get_id() == 12 then
                if oc.debuff then return {message = "Debuffed", card = me} end
                return {h_mult = 13, card = me}
            end
            if name == "Baron" and oc:get_id() == 13 then
                if oc.debuff then return {message = "Debuffed", card = me} end
                return {x_mult = ab.extra, card = me}
            end
            if name == "Reserved Parking" and oc:is_face() and pseudorandom("parking") < GAME.probabilities.normal / ab.extra.odds then
                if oc.debuff then return {message = "Debuffed", card = me} end
                return {dollars = ab.extra.dollars, card = me}
            end
            if name == "Raised Fist" then
                local temp_mult, temp_id, raised = 15, 15, nil
                for i = 1, #HAND.cards do
                    local c = HAND.cards[i]
                    if temp_id >= c.base.id and c.ability.effect ~= "Stone Card" then
                        temp_mult = c.base.nominal; temp_id = c.base.id; raised = c
                    end
                end
                if raised == oc then
                    if oc.debuff then return {message = "Debuffed", card = me} end
                    return {h_mult = 2 * temp_mult, card = me}
                end
            end
        end
    elseif context.repetition then
        local oc = context.other_card
        if context.cardarea == "play" then
            if name == "Sock and Buskin" and oc:is_face() then
                return {message = "Again!", repetitions = ab.extra, card = me}
            end
            if name == "Hanging Chad" and oc == context.scoring_hand[1] then
                return {message = "Again!", repetitions = ab.extra, card = me}
            end
            if name == "Dusk" and GAME.current_round.hands_left == 0 then
                return {message = "Again!", repetitions = ab.extra, card = me}
            end
            if name == "Seltzer" then
                return {message = "Again!", repetitions = 1, card = me}
            end
            if name == "Hack" then
                local id = oc:get_id()
                if id == 2 or id == 3 or id == 4 or id == 5 then
                    return {message = "Again!", repetitions = ab.extra, card = me}
                end
            end
        end
        if context.cardarea == "hand" then
            if name == "Mime" and (next(context.card_effects[1]) or #context.card_effects > 1) then
                return {message = "Again!", repetitions = ab.extra, card = me}
            end
        end
    elseif context.other_joker then
        if name == "Baseball Card" and context.other_joker.config_center.rarity == 2 and self ~= context.other_joker then
            return {message = "X" .. ab.extra .. " Mult", Xmult_mod = ab.extra}
        end
    elseif context.cardarea == "jokers" then
        if context.before then
            if name == "Spare Trousers" and (poker_has(context, "Two Pair") or poker_has(context, "Full House")) and not context.blueprint then
                ab.mult = ab.mult + ab.extra
                return {message = "Upgrade!", card = self}
            end
            if name == "Space Joker" and pseudorandom("space") < GAME.probabilities.normal / ab.extra then
                return {card = self, level_up = true, message = "Level Up!"}
            end
            if name == "Square Joker" and #context.full_hand == 4 and not context.blueprint then
                ab.extra.chips = ab.extra.chips + ab.extra.chip_mod
                return {message = "Upgrade!", card = self}
            end
            if name == "Runner" and poker_has(context, "Straight") and not context.blueprint then
                ab.extra.chips = ab.extra.chips + ab.extra.chip_mod
                return {message = "Upgrade!", card = self}
            end
            if name == "Midas Mask" and not context.blueprint then
                local faces = 0
                for _, v in ipairs(context.scoring_hand) do
                    if v:is_face() then faces = faces + 1; v:set_ability(P.m_gold, nil) end
                end
                if faces > 0 then return {message = "Gold", card = self} end
            end
            if name == "Vampire" and not context.blueprint then
                local n = 0
                for _, v in ipairs(context.scoring_hand) do
                    if v.config_center ~= P.c_base and not v.debuff and not v.vampired then
                        n = n + 1
                        v.vampired = true
                        v:set_ability(P.c_base, nil)
                        v.vampired = nil
                    end
                end
                if n > 0 then
                    ab.x_mult = ab.x_mult + ab.extra * n
                    return {message = "X" .. ab.x_mult .. " Mult", card = self}
                end
            end
            if name == "To Do List" and context.scoring_name == ab.to_do_poker_hand then
                ease_dollars(ab.extra.dollars)
                return {message = "$" .. ab.extra.dollars, dollars = ab.extra.dollars, card = self}
            end
            if name == "DNA" and GAME.current_round.hands_played == 0 then
                if #context.full_hand == 1 then
                    local c = copy_card(context.full_hand[1])
                    c.added_to_deck = false
                    table.insert(PLAYING_CARDS, c)
                    area_add(HAND, c)
                    playing_card_joker_effects({c})
                    return {message = "Copied!", card = self}
                end
            end
            if name == "Ride the Bus" and not context.blueprint then
                local faces = false
                for i = 1, #context.scoring_hand do
                    if context.scoring_hand[i]:is_face() then faces = true end
                end
                if faces then
                    local last = ab.mult
                    ab.mult = 0
                    if last > 0 then return {card = self, message = "Reset"} end
                else
                    ab.mult = ab.mult + ab.extra
                end
            end
            if name == "Obelisk" and not context.blueprint then
                local reset = true
                local play_more_than = GAME.hands[context.scoring_name].played or 0
                for k, v in pairs(GAME.hands) do
                    if k ~= context.scoring_name and v.played >= play_more_than and v.visible then reset = false end
                end
                if reset then
                    if ab.x_mult > 1 then ab.x_mult = 1; return {card = self, message = "Reset"} end
                else
                    ab.x_mult = ab.x_mult + ab.extra
                end
            end
            if name == "Green Joker" and not context.blueprint then
                ab.mult = ab.mult + ab.extra.hand_add
                return {card = self, message = "+" .. ab.extra.hand_add .. " Mult"}
            end
        elseif context.after then
            if name == "Ice Cream" and not context.blueprint then
                if ab.extra.chips - ab.extra.chip_mod <= 0 then
                    schedule_destroy(self, "Melted!")
                    return
                end
                ab.extra.chips = ab.extra.chips - ab.extra.chip_mod
                return {message = "-" .. ab.extra.chip_mod .. " Chips", card = self}
            end
            if name == "Seltzer" and not context.blueprint then
                if ab.extra - 1 <= 0 then
                    schedule_destroy(self, "Drank!")
                    return
                end
                ab.extra = ab.extra - 1
                return {message = ab.extra .. "", card = self}
            end
        else
            -- ---------------- joker_main ----------------
            if name == "Loyalty Card" then
                ab.loyalty_remaining = (ab.extra.every - 1 - (GAME.hands_played - ab.hands_played_at_create)) % (ab.extra.every + 1)
                if context.blueprint then
                    if ab.loyalty_remaining == ab.extra.every then
                        return {message = "X" .. ab.extra.Xmult .. " Mult", Xmult_mod = ab.extra.Xmult}
                    end
                elseif ab.loyalty_remaining == ab.extra.every then
                    return {message = "X" .. ab.extra.Xmult .. " Mult", Xmult_mod = ab.extra.Xmult}
                end
            end
            if name ~= "Seeing Double" and ab.x_mult > 1 and (ab.type == "" or poker_has(context, ab.type)) then
                return {message = "X" .. ab.x_mult .. " Mult", Xmult_mod = ab.x_mult}
            end
            if ab.t_mult > 0 and poker_has(context, ab.type) then
                return {message = "+" .. ab.t_mult .. " Mult", mult_mod = ab.t_mult}
            end
            if ab.t_chips > 0 and poker_has(context, ab.type) then
                return {message = "+" .. ab.t_chips, chip_mod = ab.t_chips}
            end
            if name == "Half Joker" and #context.full_hand <= ab.extra.size then
                return {message = "+" .. ab.extra.mult .. " Mult", mult_mod = ab.extra.mult}
            end
            if name == "Abstract Joker" then
                local x = 0
                for _, j in ipairs(JOKERS.cards) do if j.ability.set == "Joker" then x = x + 1 end end
                return {message = "+" .. x * ab.extra .. " Mult", mult_mod = x * ab.extra}
            end
            if name == "Acrobat" and GAME.current_round.hands_left == 0 then
                return {message = "X" .. ab.extra .. " Mult", Xmult_mod = ab.extra}
            end
            if name == "Mystic Summit" and GAME.current_round.discards_left == ab.extra.d_remaining then
                return {message = "+" .. ab.extra.mult .. " Mult", mult_mod = ab.extra.mult}
            end
            if name == "Misprint" then
                local m = pseudorandom("misprint", ab.extra.min, ab.extra.max)
                return {message = "+" .. m .. " Mult", mult_mod = m}
            end
            if name == "Banner" and GAME.current_round.discards_left > 0 then
                local v = GAME.current_round.discards_left * ab.extra
                return {message = "+" .. v, chip_mod = v}
            end
            if name == "Stuntman" then
                return {message = "+" .. ab.extra.chip_mod, chip_mod = ab.extra.chip_mod}
            end
            if name == "Matador" then
                if BLIND.triggered then
                    ease_dollars(ab.extra)
                    return {message = "$" .. ab.extra, dollars = ab.extra}
                end
            end
            if name == "Supernova" then
                local v = GAME.hands[context.scoring_name].played
                return {message = "+" .. v .. " Mult", mult_mod = v}
            end
            if name == "Ceremonial Dagger" and ab.mult > 0 then
                return {message = "+" .. ab.mult .. " Mult", mult_mod = ab.mult}
            end
            if name == "Vagabond" and has_room() then
                if GAME.dollars <= ab.extra then
                    add_cons("Tarot")
                    return {message = "+Tarot"}
                end
            end
            if name == "Superposition" and has_room() then
                local aces = 0
                for i = 1, #context.scoring_hand do
                    if context.scoring_hand[i]:get_id() == 14 then aces = aces + 1 end
                end
                if aces >= 1 and poker_has(context, "Straight") then
                    add_cons("Tarot")
                    return {message = "+Tarot"}
                end
            end
            if name == "Seance" and has_room() then
                if poker_has(context, ab.extra.poker_hand) then
                    add_cons("Spectral")
                    return {message = "+Spectral"}
                end
            end
            if name == "Flower Pot" then
                local suits = {Hearts = 0, Diamonds = 0, Spades = 0, Clubs = 0}
                for _, c in ipairs(context.scoring_hand) do
                    if c.ability.name ~= "Wild Card" then
                        if c:is_suit("Hearts", true) and suits.Hearts == 0 then suits.Hearts = 1
                        elseif c:is_suit("Diamonds", true) and suits.Diamonds == 0 then suits.Diamonds = 1
                        elseif c:is_suit("Spades", true) and suits.Spades == 0 then suits.Spades = 1
                        elseif c:is_suit("Clubs", true) and suits.Clubs == 0 then suits.Clubs = 1 end
                    end
                end
                for _, c in ipairs(context.scoring_hand) do
                    if c.ability.name == "Wild Card" then
                        if c:is_suit("Hearts") and suits.Hearts == 0 then suits.Hearts = 1
                        elseif c:is_suit("Diamonds") and suits.Diamonds == 0 then suits.Diamonds = 1
                        elseif c:is_suit("Spades") and suits.Spades == 0 then suits.Spades = 1
                        elseif c:is_suit("Clubs") and suits.Clubs == 0 then suits.Clubs = 1 end
                    end
                end
                if suits.Hearts > 0 and suits.Diamonds > 0 and suits.Spades > 0 and suits.Clubs > 0 then
                    return {message = "X" .. ab.extra .. " Mult", Xmult_mod = ab.extra}
                end
            end
            if name == "Seeing Double" then
                local suits = {Hearts = 0, Diamonds = 0, Spades = 0, Clubs = 0}
                for _, c in ipairs(context.scoring_hand) do
                    if c.ability.name ~= "Wild Card" then
                        for s in pairs(suits) do if c:is_suit(s) then suits[s] = suits[s] + 1 end end
                    end
                end
                for _, c in ipairs(context.scoring_hand) do
                    if c.ability.name == "Wild Card" then
                        if c:is_suit("Clubs") and suits.Clubs == 0 then suits.Clubs = 1
                        elseif c:is_suit("Diamonds") and suits.Diamonds == 0 then suits.Diamonds = 1
                        elseif c:is_suit("Spades") and suits.Spades == 0 then suits.Spades = 1
                        elseif c:is_suit("Hearts") and suits.Hearts == 0 then suits.Hearts = 1 end
                    end
                end
                if (suits.Hearts > 0 or suits.Diamonds > 0 or suits.Spades > 0) and suits.Clubs > 0 then
                    return {message = "X" .. ab.extra .. " Mult", Xmult_mod = ab.extra}
                end
            end
            if name == "Wee Joker" then return {message = "+" .. ab.extra.chips, chip_mod = ab.extra.chips} end
            if name == "Castle" and ab.extra.chips > 0 then return {message = "+" .. ab.extra.chips, chip_mod = ab.extra.chips} end
            if name == "Blue Joker" and #DECK.cards > 0 then
                return {message = "+" .. ab.extra * #DECK.cards, chip_mod = ab.extra * #DECK.cards}
            end
            if name == "Erosion" and (GAME.starting_deck_size - #PLAYING_CARDS) > 0 then
                local v = ab.extra * (GAME.starting_deck_size - #PLAYING_CARDS)
                return {message = "+" .. v .. " Mult", mult_mod = v}
            end
            if name == "Square Joker" then return {message = "+" .. ab.extra.chips, chip_mod = ab.extra.chips} end
            if name == "Runner" then return {message = "+" .. ab.extra.chips, chip_mod = ab.extra.chips} end
            if name == "Ice Cream" then return {message = "+" .. ab.extra.chips, chip_mod = ab.extra.chips} end
            if name == "Stone Joker" then
                local t = count_in_deck(function(c) return c.ability.effect == "Stone Card" end)
                if t > 0 then return {message = "+" .. ab.extra * t, chip_mod = ab.extra * t} end
            end
            if name == "Steel Joker" then
                local t = count_in_deck(function(c) return c.ability.name == "Steel Card" end)
                if t > 0 then
                    local x = 1 + ab.extra * t
                    return {message = "X" .. x .. " Mult", Xmult_mod = x}
                end
            end
            if name == "Bull" and GAME.dollars > 0 then
                local v = ab.extra * math.max(0, GAME.dollars)
                return {message = "+" .. v, chip_mod = v}
            end
            if name == "Driver's License" then
                local t = count_in_deck(function(c) return c.config_center ~= P.c_base end)
                if t >= 16 then return {message = "X" .. ab.extra .. " Mult", Xmult_mod = ab.extra} end
            end
            if name == "Blackboard" then
                local black, all = 0, 0
                for _, v in ipairs(HAND.cards) do
                    all = all + 1
                    if v:is_suit("Clubs", nil, true) or v:is_suit("Spades", nil, true) then black = black + 1 end
                end
                if black == all then return {message = "X" .. ab.extra .. " Mult", Xmult_mod = ab.extra} end
            end
            if name == "Joker Stencil" then
                if (JOKERS.limit - #JOKERS.cards) > 0 then
                    return {message = "X" .. ab.x_mult .. " Mult", Xmult_mod = ab.x_mult}
                end
            end
            if name == "Swashbuckler" and ab.mult > 0 then
                return {message = "+" .. ab.mult .. " Mult", mult_mod = ab.mult}
            end
            if name == "Joker" then return {message = "+" .. ab.mult .. " Mult", mult_mod = ab.mult} end
            if (name == "Spare Trousers" or name == "Ride the Bus" or name == "Flash Card" or
                name == "Popcorn" or name == "Green Joker" or name == "Red Card") and ab.mult > 0 then
                return {message = "+" .. ab.mult .. " Mult", mult_mod = ab.mult}
            end
            if name == "Fortune Teller" and GAME.consumeable_usage_total and GAME.consumeable_usage_total.tarot > 0 then
                local v = GAME.consumeable_usage_total.tarot
                return {message = "+" .. v .. " Mult", mult_mod = v}
            end
            if name == "Gros Michel" then
                return {message = "+" .. ab.extra.mult .. " Mult", mult_mod = ab.extra.mult}
            end
            if name == "Cavendish" then
                return {message = "X" .. ab.extra.Xmult .. " Mult", Xmult_mod = ab.extra.Xmult}
            end
            if name == "Card Sharp" and GAME.hands[context.scoring_name] and GAME.hands[context.scoring_name].played_this_round > 1 then
                return {message = "X" .. ab.extra.Xmult .. " Mult", Xmult_mod = ab.extra.Xmult}
            end
            if name == "Bootstraps" and math.floor(GAME.dollars / ab.extra.dollars) >= 1 then
                local v = ab.extra.mult * math.floor(GAME.dollars / ab.extra.dollars)
                return {message = "+" .. v .. " Mult", mult_mod = v}
            end
            if name == "Caino" and ab.caino_xmult > 1 then
                return {message = "X" .. ab.caino_xmult .. " Mult", Xmult_mod = ab.caino_xmult}
            end
        end
    end
end

-- Values Balatro recomputes every frame in Card:update
function update_joker_values()
    for _, j in ipairs(JOKERS.cards) do
        local ab, n = j.ability, j.ability.name
        if n == "Throwback" then ab.x_mult = 1 + GAME.skips * ab.extra end
        if n == "Joker Stencil" then
            ab.x_mult = JOKERS.limit - #JOKERS.cards
            for _, o in ipairs(JOKERS.cards) do if o.ability.name == "Joker Stencil" then ab.x_mult = ab.x_mult + 1 end end
        end
        if n == "Swashbuckler" then
            local sell = 0
            for _, o in ipairs(JOKERS.cards) do
                if o ~= j and o.ability.set == "Joker" then sell = sell + o.sell_cost end
            end
            ab.mult = sell
        end
    end
    for _, c in ipairs(CONS.cards) do
        if c.ability.name == "Temperance" then
            local m = 0
            for _, o in ipairs(JOKERS.cards) do if o.ability.set == "Joker" then m = m + o.sell_cost end end
            c.ability.money = math.min(m, c.ability.extra)
        end
    end
end
