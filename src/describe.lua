-- =====================================================================
-- describe.lua - fills the "#1#" placeholders in the game's own text
-- (port of the loc_vars tables in card.lua / common_events.lua)
-- =====================================================================

local function prob() return tostring(GAME and GAME.probabilities.normal or 1) end
local SUIT_SING = {Hearts = "Heart", Diamonds = "Diamond", Spades = "Spade", Clubs = "Club"}

local function joker_vars(c)
    local ab = c.ability
    local n = ab.name
    local cr = GAME and GAME.current_round
    if n == "Joker" then return {ab.mult} end
    if n == "Jolly Joker" or n == "Zany Joker" or n == "Mad Joker" or n == "Crazy Joker" or n == "Droll Joker" then
        return {ab.t_mult, ab.type} end
    if n == "Sly Joker" or n == "Wily Joker" or n == "Clever Joker" or n == "Devious Joker" or n == "Crafty Joker" then
        return {ab.t_chips, ab.type} end
    if n == "Half Joker" then return {ab.extra.mult, ab.extra.size} end
    if n == "Fortune Teller" then return {ab.extra, GAME.consumeable_usage_total and GAME.consumeable_usage_total.tarot or 0} end
    if n == "Steel Joker" then
        local t = count_in_deck(function(x) return x.ability.name == "Steel Card" end)
        return {ab.extra, 1 + ab.extra * t} end
    if n == "Chaos the Clown" then return {ab.extra} end
    if n == "Space Joker" then return {prob(), ab.extra} end
    if n == "Stone Joker" then
        local t = count_in_deck(function(x) return x.ability.effect == "Stone Card" end)
        return {ab.extra, ab.extra * t} end
    if n == "Drunkard" then return {ab.d_size} end
    if n == "Green Joker" then return {ab.extra.hand_add, ab.extra.discard_sub, ab.mult} end
    if n == "Credit Card" then return {ab.extra} end
    if ab.effect == "Suit Mult" then return {ab.extra.s_mult, SUIT_SING[ab.extra.suit]} end
    if n == "Blue Joker" then return {ab.extra, ab.extra * (DECK and #DECK.cards or 52)} end
    if n == "Hack" then return {ab.extra + 1} end
    if n == "Faceless Joker" then return {ab.extra.dollars, ab.extra.faces} end
    if n == "Juggler" then return {ab.h_size} end
    if n == "Golden Joker" then return {ab.extra} end
    if n == "Joker Stencil" then return {ab.x_mult} end
    if n == "Ceremonial Dagger" then return {ab.mult} end
    if n == "Banner" then return {ab.extra} end
    if n == "Misprint" then return {} end
    if n == "Mystic Summit" then return {ab.extra.mult, ab.extra.d_remaining} end
    if n == "Loyalty Card" then
        local rem = ab.loyalty_remaining or ab.extra.every
        return {ab.extra.Xmult, ab.extra.every + 1, rem == 0 and "Active!" or (rem .. " remaining")} end
    if n == "8 Ball" then return {prob(), ab.extra} end
    if n == "Dusk" then return {ab.extra + 1} end
    if n == "Fibonacci" or n == "Scary Face" or n == "Even Steven" or n == "Odd Todd" then return {ab.extra} end
    if n == "Abstract Joker" then return {ab.extra, (JOKERS and #JOKERS.cards or 0) * ab.extra} end
    if n == "Delayed Gratification" then return {ab.extra} end
    if n == "Gros Michel" then return {ab.extra.mult, prob(), ab.extra.odds} end
    if n == "Scholar" then return {ab.extra.mult, ab.extra.chips} end
    if n == "Business Card" then return {prob(), ab.extra} end
    if n == "Spare Trousers" then return {ab.extra, "Two Pair", ab.mult} end
    if n == "Superposition" then return {ab.extra} end
    if n == "Ride the Bus" then return {ab.extra, ab.mult} end
    if n == "Egg" or n == "Burglar" then return {ab.extra} end
    if n == "Blackboard" then return {ab.extra, "Spades", "Clubs"} end
    if n == "Runner" or n == "Ice Cream" or n == "Square Joker" or n == "Wee Joker" then
        return {ab.extra.chips, ab.extra.chip_mod} end
    if n == "DNA" then return {ab.extra} end
    if n == "Constellation" or n == "Throwback" or n == "Glass Joker" or n == "Hit the Road" or
        n == "Madness" or n == "Vampire" or n == "Hologram" or n == "Obelisk" or n == "Lucky Cat" or
        n == "Campfire" or n == "Red Card" or n == "Flash Card" then
        if n == "Red Card" or n == "Flash Card" then return {ab.extra, ab.mult} end
        return {ab.extra, ab.x_mult} end
    if n == "Hiker" then return {ab.extra} end
    if n == "To Do List" then return {ab.extra.dollars, ab.to_do_poker_hand or "High Card"} end
    if n == "Astronomer" then return {ab.extra} end
    if n == "Golden Ticket" or n == "Acrobat" or n == "Certificate" or n == "Hanging Chad" or
        n == "Rough Gem" or n == "Arrowhead" or n == "Onyx Agate" or n == "Flower Pot" or
        n == "Seeing Double" or n == "Matador" or n == "Baseball Card" or n == "Trading Card" or
        n == "Seltzer" or n == "Smiley Face" or n == "Photograph" or n == "Gift Card" or
        n == "Vagabond" or n == "Baron" or n == "Riff-raff" or n == "Shoot the Moon" or
        n == "Triboulet" or n == "Perkeo" or n == "To the Moon" or n == "Card Sharp" then
        if n == "Card Sharp" then return {ab.extra.Xmult} end
        return {ab.extra} end
    if n == "Sock and Buskin" then return {ab.extra + 1} end
    if n == "Swashbuckler" then return {ab.mult} end
    if n == "Troubadour" then return {ab.extra.h_size, -ab.extra.h_plays} end
    if n == "Bloodstone" then return {prob(), ab.extra.odds, ab.extra.Xmult} end
    if n == "Merry Andy" then return {ab.d_size, ab.h_size} end
    if n == "The Duo" or n == "The Trio" or n == "The Family" or n == "The Order" or n == "The Tribe" then
        return {ab.x_mult, ab.type} end
    if n == "Cavendish" then return {ab.extra.Xmult, prob(), ab.extra.odds} end
    if n == "Seance" then return {ab.extra.poker_hand} end
    if n == "Cloud 9" then
        local t = count_in_deck(function(x) return x:get_id() == 9 end)
        return {ab.extra, ab.extra * t} end
    if n == "Rocket" then return {ab.extra.dollars, ab.extra.increase} end
    if n == "Turtle Bean" then return {ab.extra.h_size, ab.extra.h_mod} end
    if n == "Erosion" then
        return {ab.extra, math.max(0, ab.extra * (GAME.starting_deck_size - #PLAYING_CARDS)), GAME.starting_deck_size} end
    if n == "Reserved Parking" then return {ab.extra.dollars, prob(), ab.extra.odds} end
    if n == "Mail-In Rebate" then return {ab.extra, cr and cr.mail_card.rank or "Ace"} end
    if n == "Hallucination" then return {prob(), ab.extra} end
    if n == "Bull" then return {ab.extra, ab.extra * math.max(0, GAME.dollars)} end
    if n == "Popcorn" then return {ab.mult, ab.extra} end
    if n == "Ramen" then return {ab.x_mult, ab.extra} end
    if n == "Walkie Talkie" then return {ab.extra.chips, ab.extra.mult} end
    if n == "Castle" then return {ab.extra.chip_mod, cr and SUIT_SING[cr.castle_card.suit] or "Spade", ab.extra.chips} end
    if n == "Stuntman" then return {ab.extra.chip_mod, ab.extra.h_size} end
    if n == "Invisible Joker" then return {ab.extra, ab.invis_rounds} end
    if n == "Satellite" then
        local u = 0
        for k, v in pairs(GAME.consumeable_usage) do if v.set == "Planet" then u = u + 1 end end
        return {ab.extra, u * ab.extra} end
    if n == "Driver's License" then
        return {ab.extra, count_in_deck(function(x) return x.config_center ~= P.c_base end)} end
    if n == "Bootstraps" then return {ab.extra.mult, ab.extra.dollars, ab.extra.mult * math.floor(GAME.dollars / ab.extra.dollars)} end
    if n == "Caino" then return {ab.extra, ab.caino_xmult} end
    if n == "Yorick" then return {ab.extra.xmult, ab.extra.discards, ab.yorick_discards, ab.x_mult} end
    if n == "The Idol" then
        return {ab.extra, cr and cr.idol_card.rank or "Ace", cr and cr.idol_card.suit or "Spades"} end
    if n == "Ancient Joker" then return {ab.extra, cr and SUIT_SING[cr.ancient_card.suit] or "Spade"} end
    if n == "Supernova" then return {} end
    if n == "Diet Cola" then return {"Double Tag"} end
    return {}
end

local function center_vars(center, card)
    local cfg = center.config or {}
    local set, n = center.set, center.name
    if set == "Planet" then
        local h = GAME.hands[cfg.hand_type]
        return {h.level, cfg.hand_type, h.l_mult, h.l_chips}
    end
    if set == "Tarot" or set == "Spectral" then
        if cfg.mod_conv and P[cfg.mod_conv] then return {cfg.max_highlighted, P[cfg.mod_conv].name} end
        if cfg.suit_conv then return {cfg.max_highlighted, cfg.suit_conv} end
        if n == "The Hermit" then return {cfg.extra} end
        if n == "The Wheel of Fortune" then return {prob(), cfg.extra} end
        if n == "Strength" or n == "The Hanged Man" or n == "Death" then return {cfg.max_highlighted} end
        if n == "Temperance" then
            local m = 0
            if JOKERS then for _, j in ipairs(JOKERS.cards) do m = m + j.sell_cost end end
            return {cfg.extra, math.min(m, cfg.extra)}
        end
        if n == "The High Priestess" then return {cfg.planets} end
        if n == "The Emperor" then return {cfg.tarots} end
        if n == "Familiar" or n == "Grim" or n == "Incantation" or n == "Cryptid" then return {cfg.extra} end
        if n == "Immolate" then return {cfg.extra.destroy, cfg.extra.dollars} end
        if n == "Ectoplasm" then return {GAME.ecto_minus or 1} end
        return {}
    end
    if set == "Voucher" then
        if cfg.extra_disp then return {cfg.extra_disp} end
        if n == "Seed Money" or n == "Money Tree" then return {cfg.extra / 5} end
        return {cfg.extra}
    end
    if set == "Booster" then return {cfg.choose, cfg.extra} end
    if set == "Back" then
        local k = center.key
        if k == "b_red" then return {cfg.discards} end
        if k == "b_blue" then return {cfg.hands} end
        if k == "b_yellow" then return {cfg.dollars} end
        if k == "b_green" then return {cfg.extra_hand_bonus, cfg.extra_discard_bonus} end
        if k == "b_black" then return {cfg.joker_slot, -cfg.hands} end
        if k == "b_magic" then return {"Crystal Ball", "The Fool"} end
        if k == "b_nebula" then return {"Telescope", -1} end
        if k == "b_zodiac" then return {"Tarot Merchant", "Planet Merchant", "Overstock"} end
        if k == "b_painted" then return {cfg.hand_size, cfg.joker_slot} end
        if k == "b_anaglyph" then return {"Double Tag"} end
        if k == "b_plasma" then return {cfg.ante_scaling} end
        return {}
    end
    if set == "Edition" or set == "Enhanced" then
        if center.key == "m_lucky" then return {prob(), cfg.mult, 5, cfg.p_dollars, 15} end
        if center.key == "m_glass" then return {cfg.Xmult, prob(), cfg.extra} end
        if center.key == "m_steel" then return {cfg.h_x_mult} end
        if center.key == "m_stone" then return {cfg.bonus} end
        if center.key == "m_gold" then return {cfg.h_dollars} end
        if center.key == "m_mult" then return {cfg.mult} end
        if center.key == "m_bonus" then return {cfg.bonus} end
        return {cfg.extra}
    end
    return {}
end

function fill_vars(text, vars)
    text = text or ""
    return (text:gsub("#(%d+)#", function(i)
        local v = vars[tonumber(i)]
        if v == nil then return "?" end
        if type(v) == "number" then
            if v == math.floor(v) then return tostring(v) end
            local f = string.format("%.2f", v):gsub("0+$", "")
            return f
        end
        return tostring(v)
    end))
end

function tag_text(tag)
    local p = P_TAGS[tag.key]
    local n, cfg = p.name, p.config
    local vars = {}
    if n == "Investment Tag" then vars = {cfg.dollars}
    elseif n == "Handy Tag" then vars = {cfg.dollars_per_hand, cfg.dollars_per_hand * (GAME.hands_played or 0)}
    elseif n == "Garbage Tag" then vars = {cfg.dollars_per_discard, cfg.dollars_per_discard * (GAME.unused_discards or 0)}
    elseif n == "Juggle Tag" then vars = {cfg.h_size}
    elseif n == "Top-up Tag" then vars = {cfg.spawn_jokers}
    elseif n == "Skip Tag" then vars = {cfg.skip_bonus, cfg.skip_bonus * ((GAME.skips or 0) + 1)}
    elseif n == "Orbital Tag" then vars = {(tag.ability and tag.ability.orbital_hand) or "[poker hand]", cfg.levels}
    elseif n == "Economy Tag" then vars = {cfg.max} end
    return fill_vars(p.text, vars)
end

-- name, text for any Card object
function describe_card(c)
    if c.base and (c.ability.set == "Default" or c.ability.set == "Enhanced") then
        local lines = {}
        if c.ability.effect ~= "Stone Card" then
            table.insert(lines, "+" .. (c.base.nominal + c.ability.bonus + (c.ability.perma_bonus or 0)) .. " chips")
        end
        if c.config_center.set == "Enhanced" then
            table.insert(lines, c.config_center.name .. ": " .. fill_vars(c.config_center.text, center_vars(c.config_center)))
        end
        if c.edition then
            local e = P["e_" .. c.edition.type]
            local t = c.edition.negative and "+1 hand size" or fill_vars(e.text, center_vars(e))
            table.insert(lines, e.name .. ":" .. t)
        end
        if c.seal then
            local st = {Gold = "$3 when scored", Red = "Retrigger card", Blue = "Planet if held at round end",
                        Purple = "Tarot when discarded"}
            table.insert(lines, c.seal .. " Seal: " .. st[c.seal])
        end
        if c.debuff then table.insert(lines, "DEBUFFED: scores nothing") end
        local nm = (c.ability.effect == "Stone Card") and "Stone Card" or (c.base.value .. " of " .. c.base.suit)
        return nm, table.concat(lines, "\n")
    end
    local center = c.config_center
    local vars
    if center.set == "Joker" then vars = joker_vars(c) else vars = center_vars(center, c) end
    local text = fill_vars(center.text, vars)
    if center.key == "j_misprint" then text = "+0-23 Mult (random)" end
    if center.key == "j_supernova" then text = "Adds the number of times poker hand has been played this run to Mult" end
    local extra = {}
    if c.edition then
        local e = P["e_" .. c.edition.type]
        local t = fill_vars(e.text, center_vars(e))
        if c.edition.negative and c.ability.consumeable then t = "+1 consumable slot" end
        table.insert(extra, e.name .. ":" .. t)
    end
    if c.ability.eternal then table.insert(extra, "Eternal: can't be sold/destroyed") end
    if c.ability.pinned then table.insert(extra, "Pinned: stays leftmost") end
    if c.ability.perishable then table.insert(extra, "Perishable: " .. (c.ability.perish_tally or 5) .. " rounds left") end
    if c.ability.rental then table.insert(extra, "Rental: -$3 per round") end
    if c.debuff then table.insert(extra, "DISABLED") end
    if #extra > 0 then text = text .. "\n" .. table.concat(extra, "\n") end
    return center.name, text
end

local RARITY_NAME = {"Common", "Uncommon", "Rare", "Legendary"}
function card_kind_label(c)
    local s = c.ability.set
    if s == "Joker" then return RARITY_NAME[c.config_center.rarity] or "Joker" end
    if s == "Default" or s == "Enhanced" then return "Playing Card" end
    return s
end
