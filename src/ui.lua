-- =====================================================================
-- ui.lua - screens, input and animation for the DS
-- =====================================================================
-- Top screen   : HUD (left), consumables (top right), info panel,
--                Jokers (bottom right).
-- Bottom screen: cards in hand / shop / packs / blind choice.
-- See README.md for the full control scheme.
-- =====================================================================

UI = {mode = "title", focus = "hand", cursor = 1, item_cursor = 1, row = 1, col = 1,
      hand_cursor = 1, deck_idx = 1, stake = 1, overlay = nil, anim = nil,
      toast = nil, toast_t = 0, quit_confirm = false, logo_bop = -120}

DECK_LIST = {}
for _, b in ipairs(POOLS.Back) do table.insert(DECK_LIST, b.key) end
STAKE_LIST = {"stake_white", "stake_red", "stake_green", "stake_black", "stake_blue",
              "stake_purple", "stake_orange", "stake_gold"}

SEL_Y, HELD_Y = 62, 152
JOKER_Y, CONS_Y = 156, 4
EV_INTERVAL = 260

clock = Timer.new()
clock:start()
function now() return clock:getTime() end

-- ---------------------------------------------------------------------
-- popups / pulses / toast
-- ---------------------------------------------------------------------
POPUPS = {}
-- Weak keys: a pulse entry must never keep a sold/destroyed card (and through
-- it old card areas and whole finished runs) alive. Entries also expire on
-- their own in case that card is never drawn again. (This was a memory leak
-- that grew the longer the game ran and eventually crashed the DS.)
PULSES = setmetatable({}, {__mode = "k"})
function popup(scr, x, y, text, col, dur)
    text = tostring(text):gsub("(%d+%.%d%d)%d+", "%1")
    -- Popups that start at the same time and place used to print on top of
    -- each other (e.g. two tags + a joker message -> unreadable jumble).
    -- Push a new popup down until it doesn't overlap one still rising.
    local w, t = #text * CHAR_W, now()
    for _ = 1, 8 do
        local hit = false
        for _, p in ipairs(POPUPS) do
            local age = t - p.t0
            local py = p.y - math.floor(16 * age / p.dur)
            if p.scr == scr and age < p.dur and math.abs(py - y) < 11
               and x < p.x + #p.text * CHAR_W + 2 and p.x < x + w + 2 then
                hit = true; break
            end
        end
        if not hit then break end
        y = y + 11
    end
    if y > 178 then y = 178 end
    table.insert(POPUPS, {scr = scr, x = x, y = y, text = text, col = col or COL.white,
                          t0 = t, dur = dur or 700})
    if #POPUPS > 14 then table.remove(POPUPS, 1) end
end
function pulse(obj)
    local t = now()
    for k, t0 in pairs(PULSES) do
        if t - t0 > 220 then PULSES[k] = nil end
    end
    PULSES[obj] = t
end
function pulse_lift(obj)
    local t0 = PULSES[obj]
    if not t0 then return 0 end
    local t = now() - t0
    if t > 220 then PULSES[obj] = nil; return 0 end
    local p = t / 220
    return math.floor(6 * (p < 0.4 and p / 0.4 or (1 - (p - 0.4) / 0.6)))
end
function toast(msg) UI.toast = msg; UI.toast_t = now() end

local KIND_COL = function(kind)
    if kind == "chips" then return COL.chips end
    if kind == "mult" or kind == "xmult" then return COL.mult end
    if kind == "money" then return COL.money end
    if kind == "tarot" then return COL.tarot end
    if kind == "planet" then return COL.planet end
    if kind == "spectral" then return COL.spectral end
    return COL.orange
end

-- ---------------------------------------------------------------------
-- positions of things on screen (used for popups)
-- ---------------------------------------------------------------------
function held_cards()
    local t = {}
    local hl = {}
    for _, c in ipairs(HAND.highlighted) do hl[c] = true end
    for _, c in ipairs(HAND.cards) do if not hl[c] then table.insert(t, c) end end
    return t
end

function joker_positions() return row_positions(#JOKERS.cards, 84, 252, JK_W, 24) end
function cons_positions() return row_positions(#CONS.cards, 164, 252, JK_W, 23) end

function find_pos(card)
    if not card then return nil end
    if UI.anim then
        local p = row_positions(#UI.anim.played, 8, 248, PC_W, 28)
        local i = index_of(UI.anim.played, card)
        if i then return SCREEN_DOWN, p[i], SEL_Y - 12 end
        p = row_positions(#UI.anim.held, 8, 248, PC_W, 28)
        i = index_of(UI.anim.held, card)
        if i then return SCREEN_DOWN, p[i], HELD_Y - 12 end
    end
    local i = index_of(JOKERS.cards, card)
    if i then return SCREEN_UP, joker_positions()[i], JOKER_Y - 12 end
    i = index_of(CONS.cards, card)
    if i then return SCREEN_UP, cons_positions()[i], CONS_Y + 30 end
    local held = held_cards()
    i = index_of(held, card)
    if i then return SCREEN_DOWN, row_positions(#held, 8, 248, PC_W, 28)[i], HELD_Y - 12 end
    i = index_of(HAND.highlighted, card)
    if i then return SCREEN_DOWN, row_positions(#HAND.highlighted, 8, 248, PC_W, 28)[i], SEL_Y - 12 end
    return nil
end

-- turn queued logic events into popups right away (outside scoring)
function flush_events()
    for _, ev in ipairs(EVENTS) do
        if ev.t == "msg" or ev.t == "score" then
            local scr, x, y = find_pos(ev.card)
            if not scr then scr, x, y = SCREEN_UP, 120, 100 end
            popup(scr, x, y, ev.text, KIND_COL(ev.kind), 900)
            if ev.card then pulse(ev.card) end
        end
    end
    EVENTS = {}
end

UI_on_level_up = function(hand, amount)
    if UI.anim then return end
    toast(hand .. (amount >= 0 and " level up!" or " level down"))
end

-- ---------------------------------------------------------------------
-- scoring animation
-- ---------------------------------------------------------------------
function start_play()
    local played = shallow_copy(HAND.highlighted)
    local held = held_cards()
    local before = GAME.chips
    local hud = {ante = GAME.round_resets.ante, round = GAME.round, hands = GAME.current_round.hands_left - 1,
                 discards = GAME.current_round.discards_left, dollars = GAME.dollars,
                 blind = shallow_copy(BLIND), deck = #DECK.cards, total = #PLAYING_CARDS}
    play_hand()
    UI.anim = {events = EVENTS, idx = 0, next_t = now() + 150, played = played, held = held,
               chips = 0, mult = 0, hand_name = "", round_score = before, done_t = nil, hud = hud}
    EVENTS = {}
    UI.mode = "scoring"
end

function update_anim()
    local a = UI.anim
    local fast = Keys.held.A or Keys.held.B
    if a.done_t then
        if now() >= a.done_t then
            profile_track()
            UI.anim = nil
            UI.mode = STATE
            UI.cursor = 1
        end
        return
    end
    if now() < a.next_t then return end
    a.idx = a.idx + 1
    local ev = a.events[a.idx]
    if not ev then
        a.done_t = now() + (fast and 100 or 450)
        a.round_score = GAME.chips
        a.hud.dollars = GAME.dollars
        return
    end
    local wait = EV_INTERVAL
    if ev.t == "hand" then
        a.hand_name = ev.name; a.level = ev.level; a.chips = ev.chips; a.mult = ev.mult
        for _, c in ipairs(ev.scoring or {}) do a.scoring = a.scoring or {}; a.scoring[c] = true end
        wait = 350
    elseif ev.t == "base" then
        a.chips, a.mult = ev.chips, ev.mult
        wait = 120
    elseif ev.t == "score" or ev.t == "msg" then
        if ev.dollars then a.hud.dollars = ev.dollars end
        if ev.chips then a.chips = ev.chips end
        if ev.mult then a.mult = ev.mult end
        local scr, x, y = find_pos(ev.card)
        if not scr then scr, x, y = SCREEN_DOWN, 110, 100 end
        popup(scr, x, y, ev.text, KIND_COL(ev.kind), 650)
        if ev.card then pulse(ev.card) end
        if ev.text == "Again!" then wait = 200 end
    elseif ev.t == "final" then
        if ev.dollars then a.hud.dollars = ev.dollars end
        a.chips, a.mult = ev.chips, ev.mult
        a.round_score = ev.round_score
        local col = COL.white
        if ev.score >= 5000 then col = COL.mult elseif ev.score >= 1000 then col = COL.orange
        elseif ev.score >= 300 then col = COL.money end
        popup(SCREEN_UP, 120, 80, "+" .. short_num(ev.score), col, 1200)
        UI.flash_t = now(); UI.flash_col = col
        wait = 700
    end
    a.next_t = now() + (fast and 60 or math.floor(wait / game_speed()))
end

-- ---------------------------------------------------------------------
-- input helpers
-- ---------------------------------------------------------------------
local function np(k) return Keys.newPress[k] end

local function items_list()
    local t = {}
    for _, c in ipairs(JOKERS.cards) do table.insert(t, c) end
    for _, c in ipairs(CONS.cards) do table.insert(t, c) end
    return t
end

local function clamp_cursor(v, n)
    if n <= 0 then return 1 end
    if v > n then return 1 end
    if v < 1 then return n end
    return v
end

function input_items()
    local list = items_list()
    if #list == 0 then UI.focus = UI.prev_focus or "hand"; return end
    if np("Left") then UI.item_cursor = UI.item_cursor - 1 end
    if np("Right") then UI.item_cursor = UI.item_cursor + 1 end
    UI.item_cursor = clamp_cursor(UI.item_cursor, #list)
    local c = list[UI.item_cursor]
    if (np("L") or np("R")) and c.ability.set == "Joker" then
        local i = index_of(JOKERS.cards, c)
        local j = i + (np("L") and -1 or 1)
        if i and j >= 1 and j <= #JOKERS.cards and not c.ability.pinned and not JOKERS.cards[j].ability.pinned then
            JOKERS.cards[i], JOKERS.cards[j] = JOKERS.cards[j], JOKERS.cards[i]
            UI.item_cursor = UI.item_cursor + (j - i)
        end
    end
    if np("A") and c.ability.consumeable then
        if can_use_consumable(c) then
            use_consumable(c)
            flush_events()
            UI.item_cursor = clamp_cursor(UI.item_cursor, #items_list())
            if STATE ~= UI.mode and UI.mode ~= "scoring" then UI.mode = STATE end
        else
            toast("Can't use that now")
        end
    end
    if np("Y") then
        if can_sell(c) then
            sell_card(c); flush_events()
            UI.item_cursor = clamp_cursor(UI.item_cursor, #items_list())
        else
            toast("Can't sell")
        end
    end
    if np("X") or np("B") or np("Select") then UI.focus = UI.prev_focus or "hand" end
end

local function enter_items()
    if #items_list() == 0 then toast("No Jokers or consumables"); return end
    UI.prev_focus = UI.focus
    UI.focus = "items"
    UI.item_cursor = clamp_cursor(UI.item_cursor, #items_list())
end

-- ---------------------------------------------------------------------
-- per-mode input
-- ---------------------------------------------------------------------

function input_deck_select()
    if np("Left") then UI.deck_idx = UI.deck_idx - 1 end
    if np("Right") then UI.deck_idx = UI.deck_idx + 1 end
    UI.deck_idx = clamp_cursor(UI.deck_idx, #DECK_LIST)
    if np("Up") then UI.stake = math.min(8, UI.stake + 1) end
    if np("Down") then UI.stake = math.max(1, UI.stake - 1) end
    if np("B") then UI.mode = "title" end
    if np("A") then
        math.randomseed(random_timer:getTime() + ((os and os.time) and os.time() or 0))
        start_run(DECK_LIST[UI.deck_idx], UI.stake)
        PROFILE.stats.runs = PROFILE.stats.runs + 1
        save_profile()
        UI.run_end_done, UI.win_done, UI.last_sig = false, false, nil
        UI.mode = STATE
        UI.focus = "hand"
        UI.cursor = 1
        POPUPS = {}
    end
end

function input_blind_select()
    if np("A") then
        select_blind(); flush_events()
        UI.mode = STATE; UI.focus = "hand"; UI.cursor = 1
        return
    end
    if np("Y") then
        if GAME.blind_on_deck ~= "Boss" then
            skip_blind(); flush_events()
            UI.mode = STATE
            if STATE == "pack" then UI.row = 1; UI.col = 1 end
        else
            toast("Can't skip the Boss Blind")
        end
    end
    if np("X") then
        if can_reroll_boss() then reroll_boss(); toast("Boss rerolled") else toast("Need Director's Cut / Retcon") end
    end
    if np("Select") then enter_items() end
end

function input_playing()
    local held = held_cards()
    if np("Left") then UI.cursor = UI.cursor - 1 end
    if np("Right") then UI.cursor = UI.cursor + 1 end
    UI.cursor = clamp_cursor(UI.cursor, #held)
    if np("Up") and #held > 0 then
        if #HAND.highlighted < 5 then
            local c = held[UI.cursor]
            table.insert(HAND.highlighted, c)
            pulse(c)
            UI.cursor = clamp_cursor(UI.cursor, #held - 1)
        else
            toast("Max 5 cards")
        end
    end
    if np("Down") then
        local keep = {}
        for _, c in ipairs(HAND.highlighted) do if c.ability.forced_selection then table.insert(keep, c) end end
        HAND.highlighted = keep
    end
    if np("B") and #HAND.highlighted > 0 then
        local c = HAND.highlighted[#HAND.highlighted]
        if not c.ability.forced_selection then table.remove(HAND.highlighted) end
    end
    if np("L") then SORT_MODE = "rank"; sort_hand() end
    if np("R") then SORT_MODE = "suit"; sort_hand() end
    if np("A") then
        if can_play() then start_play() return else toast("Select 1-5 cards") end
    end
    if np("Y") then
        if can_discard() then
            discard_hand(); flush_events(); UI.cursor = 1
            if STATE ~= "playing" then UI.mode = STATE end
        else
            toast(GAME.current_round.discards_left > 0 and "Select cards to discard" or "No discards left")
        end
    end
    if np("X") or np("Select") then enter_items() end
    -- stylus: tap a card in hand to select, tap a selected card to unselect
    if Stylus and Stylus.newPress then
        local sx, sy = Stylus.X, Stylus.Y
        if sy >= HELD_Y - 14 and sy <= HELD_Y + PC_H then
            local pos = row_positions(#held, 8, 248, PC_W, 28)
            for i = #held, 1, -1 do
                if sx >= pos[i] and sx < pos[i] + PC_W then
                    if #HAND.highlighted < 5 then table.insert(HAND.highlighted, held[i]); pulse(held[i]) end
                    break
                end
            end
        elseif sy >= SEL_Y and sy <= SEL_Y + PC_H then
            local pos = row_positions(#HAND.highlighted, 8, 248, PC_W, 28)
            for i = #HAND.highlighted, 1, -1 do
                if sx >= pos[i] and sx < pos[i] + PC_W then
                    if not HAND.highlighted[i].ability.forced_selection then table.remove(HAND.highlighted, i) end
                    break
                end
            end
        end
    end
end

function input_round_eval()
    if np("A") then
        cash_out(); flush_events()
        UI.mode = STATE; UI.row = 1; UI.col = 1; UI.focus = "shop"
    end
end

local function shop_rows()
    local r1 = SHOP.jokers.cards
    local r2 = {}
    for _, c in ipairs(SHOP.vouchers.cards) do table.insert(r2, c) end
    for _, c in ipairs(SHOP.boosters.cards) do table.insert(r2, c) end
    return {r1, r2}
end

function shop_focused()
    local rows = shop_rows()
    local r = rows[UI.row]
    return r and r[UI.col]
end

function input_shop()
    local rows = shop_rows()
    if np("Up") or np("Down") then UI.row = (UI.row == 1) and 2 or 1 end
    if #rows[UI.row] == 0 then UI.row = (UI.row == 1) and 2 or 1 end
    local r = rows[UI.row]
    if np("Left") then UI.col = UI.col - 1 end
    if np("Right") then UI.col = UI.col + 1 end
    UI.col = clamp_cursor(UI.col, #r)
    local c = r[UI.col]
    -- A buys (it's the button you reach for); X leaves for the next blind
    if np("A") and c then
        local ok, why
        if c.ability.set == "Voucher" then ok, why = redeem_voucher(c)
        elseif c.ability.set == "Booster" then
            if can_afford(c.cost) then open_pack(c, "shop"); ok = true
                UI.mode = "pack"; UI.row = 1; UI.col = 1; UI.hand_cursor = 1
            else ok, why = false, "Not enough money" end
        else ok, why = buy_card(c) end
        if not ok then toast(why or "Can't buy") end
        flush_events()
        return
    end
    if np("B") and c and c.ability.consumeable then
        if not can_afford(c.cost) then toast("Not enough money")
        elseif c:can_use_consumeable(false) then buy_card(c, true); flush_events()
        else toast("Can't use that now") end
    end
    if np("Y") then
        if not reroll_shop() then toast("Not enough money") end
        flush_events()
    end
    if np("X") then
        leave_shop(); flush_events()
        UI.mode = STATE; UI.focus = "hand"
    end
    if np("Select") then enter_items() end
end

function input_pack()
    local rows = {PACK_AREA.cards, PACK.deals_hand and HAND.cards or {}}
    if np("Up") or np("Down") then
        if PACK.deals_hand then UI.row = (UI.row == 1) and 2 or 1 end
    end
    if not PACK.deals_hand then UI.row = 1 end
    local r = rows[UI.row]
    if np("Left") then UI.col = UI.col - 1 end
    if np("Right") then UI.col = UI.col + 1 end
    UI.col = clamp_cursor(UI.col, #r)
    local c = r[UI.col]
    if np("A") and c then
        if UI.row == 1 then
            if can_choose_pack_card(c) then
                choose_pack_card(c); flush_events()
                UI.col = 1
                if STATE ~= "pack" then UI.mode = STATE; UI.focus = (STATE == "shop") and "shop" or "hand" end
            else
                toast(c.ability.set == "Joker" and "No Joker space" or "Select cards first")
            end
        else
            local i = index_of(HAND.highlighted, c)
            if i then table.remove(HAND.highlighted, i)
            elseif #HAND.highlighted < 5 then table.insert(HAND.highlighted, c) end
        end
        return
    end
    if np("B") then
        skip_pack(); flush_events()
        UI.mode = STATE; UI.focus = (STATE == "shop") and "shop" or "hand"; UI.row = 1; UI.col = 1
        return
    end
    if np("Select") then enter_items() end
end

function input_end()
    if UI.mode == "won" then
        if np("A") then STATE = "round_eval"; UI.mode = STATE end
        if np("B") then UI.mode = "title" end
    elseif np("A") then
        UI.mode = "title"
    end
end


function ui_input()
    if UI.overlay then input_overlay(); return end
    local m = UI.mode
    if m == "scoring" then update_anim(); return end
    if m == "collection" then input_collection(); return end
    if m == "challenges" then input_challenges(); return end
    if m == "options" then input_options(); return end
    if m == "arttest" then input_art_test(); return end
    if m ~= "title" and m ~= "deck_select" and np("Start") then open_run_info(); return end
    if UI.focus == "items" and m ~= "title" and m ~= "deck_select" and m ~= "game_over" and m ~= "won" then
        input_items(); return
    end
    if m == "title" then input_title()
    elseif m == "deck_select" then input_deck_select()
    elseif m == "blind_select" then input_blind_select()
    elseif m == "playing" then input_playing()
    elseif m == "round_eval" then input_round_eval()
    elseif m == "shop" then input_shop()
    elseif m == "pack" then input_pack()
    elseif m == "game_over" or m == "won" then input_end() end
    -- logic may have moved on (e.g. a Tag pack, round ending)
    if UI.mode ~= "scoring" and UI.mode ~= "title" and UI.mode ~= "deck_select" and STATE ~= "menu" then
        UI.mode = STATE
    end
    ui_after_input()
end

-- autosave + profile bookkeeping, run once per frame after input
function ui_after_input()
    if not GAME or STATE == "menu" then return end
    if UI.mode == "game_over" and not UI.run_end_done then
        UI.run_end_done = true
        profile_run_ended(false)
        delete_saved_run(); UI.has_save = false
        return
    end
    if UI.mode == "won" and not UI.win_done then
        UI.win_done = true
        profile_run_ended(true)
    end
    if can_save_now() then
        local sig = save_signature()
        if sig ~= UI.last_sig then
            UI.last_sig = sig
            if save_run() then UI.has_save = true end
        end
    end
end

-- =====================================================================
-- drawing
-- =====================================================================
local function draw_background()
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.felt)
    fill(SCREEN_UP, 0, 0, 256, 192, COL.felt)
    local b = BLIND
    if b and b.boss and b.color and (UI.mode == "playing" or UI.mode == "scoring") then
        local t = math.min(30, math.floor((now() - (UI.boss_t or 0)) / 25))
        alpha(t)
        fill(SCREEN_DOWN, 0, 0, 256, 192, b.color)
        fill(SCREEN_UP, 0, 0, 256, 192, b.color)
        alpha(100)
    end
    if UI.flash_t and now() - UI.flash_t < 300 then
        alpha(math.floor(40 * (1 - (now() - UI.flash_t) / 300)))
        fill(SCREEN_DOWN, 0, 0, 256, 192, UI.flash_col or COL.white)
        alpha(100)
    end
end

-- ---------------------------------------------------------------------
-- Score flames (functions/button_callbacks.lua G.FUNCS.flame_handler):
-- once the hand's chips x mult reaches the blind's target, the chip and
-- mult boxes catch fire. Size = max(0, log5(score) - 2), eased with the
-- same spring as the PC game, and the flicker speeds up as it grows.
-- ---------------------------------------------------------------------
FLAMES = {intensity = 0, real = 0, vel = 0, timer = 0, last = nil}
local FLAME_BOXES   -- built on first use (colours need init_colors)

function flame_target(chips, mult, required)
    local earned = (chips or 0) * (mult or 0)
    if required and required > 0 and earned >= required and earned > 0 then
        return math.max(0, math.log(earned) / math.log(5) - 2)
    end
    return 0
end

function flame_step(target, dt)
    local F = FLAMES
    F.intensity = target
    local exptime = math.exp(-0.4 * dt)
    F.timer = F.timer + dt * (1 + F.intensity * 0.2)
    if F.vel < 0 then F.vel = F.vel * (1 - 10 * dt) end
    F.vel = (1 - exptime) * (F.intensity - F.real) * dt * 25 + exptime * F.vel
    F.real = math.max(0, F.real + F.vel)
end

-- Row colours per flame level, from flame.fs: the bubble colour, brightening
-- toward the lick colour in the top part of the sprite (uv.y < 0.12).
local function flame_row_colours(c1, c2, level)
    local rows = {}
    local S = FLAME_SIZE
    for r = 0, S - 1 do
        local uvy = (r + 0.5) / S - 0.5
        local col = {c1[1] / 255, c1[2] / 255, c1[3] / 255}
        if uvy < 0.12 then
            local d = 0.12 - uvy
            for i = 1, 3 do
                local v = col[i] * (1 - 0.5 * d) + 2.5 * d * (c2[i] / 255)
                v = v + v * (-2 + 0.5 * math.min(10, level) * 0.6) * d
                col[i] = math.max(0, math.min(1, v))
            end
        end
        rows[r] = Color.new256(math.floor(col[1] * 255), math.floor(col[2] * 255), math.floor(col[3] * 255))
    end
    return rows
end

-- Draw one pre-rendered frame (tools/art/flames.py) with its bottom on the
-- bubble's bottom edge, centred on the bubble, like Balatro's 'bmi' anchor.
local function draw_flame_frame(cx, bottom, frame, rows, mirror)
    local S = FLAME_SIZE
    local x0, y0 = cx - S / 2, bottom - S + 1
    local i, r = 1, 0
    local byte = string.byte
    while r < S do
        local n = byte(frame, i); i = i + 1
        for _ = 1, n do
            local xs, len = byte(frame, i), byte(frame, i + 1); i = i + 2
            if mirror then xs = S - xs - len end
            fill(SCREEN_UP, x0 + xs, y0 + r, x0 + xs + len, y0 + r + 1, rows[r])
        end
        r = r + 1
    end
end

local function draw_score_flames(chips, mult, required)
    local t_ms = now()
    local dt = FLAMES.last and (t_ms - FLAMES.last) / 1000 or 0
    FLAMES.last = t_ms
    if dt > 0.1 then dt = 0.1 end
    local target = 0
    local in_play = UI.mode == "playing" or UI.mode == "scoring"
    if in_play then target = flame_target(chips, mult, required) end
    flame_step(target, dt)
    if not in_play then FLAMES.real, FLAMES.vel = 0, 0; return end  -- no leftover fire in the shop etc.
    if not FLAME_BOXES then
        local yellow = {253, 162, 0}
        local function lick_rgb(c)
            local o = {}
            for i = 1, 3 do
                local v = ((c[i] / 255) * 0.5 + (yellow[i] / 255) * 0.5 + 0.1) ^ 2
                o[i] = math.floor(math.min(math.max(v, 0.1), 1) * 255)
            end
            return o
        end
        local chips, mult = {99, 155, 255}, {241, 59, 59}
        FLAME_BOXES = {
            {cx = 19, base = chips, lick = lick_rgb(chips), offset = 0, mirror = false, rows = {}},
            {cx = 61, base = mult, lick = lick_rgb(mult), offset = FLAME_FRAMES and math.floor(#FLAME_FRAMES[1] / 2) or 0, mirror = true, rows = {}},
        }
    end
    if not FLAME_FRAMES then return end
    -- nearest pre-rendered level at or below the current intensity
    local li = 1
    for i, lv in ipairs(FLAME_LEVELS) do if FLAMES.real >= lv * 0.8 then li = i end end
    if FLAMES.real < FLAME_LEVELS[1] * 0.5 then return end
    local frames = FLAME_FRAMES[li]
    local fi = math.floor(FLAMES.timer * FLAME_FPS)
    for _, b in ipairs(FLAME_BOXES) do
        b.rows[li] = b.rows[li] or flame_row_colours(b.base, b.lick, FLAME_LEVELS[li])
        draw_flame_frame(b.cx, 123, frames[(fi + b.offset) % #frames + 1], b.rows[li], b.mirror)
    end
end

local function draw_hud()
    local off = 48
    fill(SCREEN_UP, 0, 0, 80, 192, Color.new256(52, 52, 52))
    screen.blit(SCREEN_UP, 0, 0, hud)   -- pre-composited panel (pack_ui.py)
    local a = UI.anim
    local H = a and a.hud
    local B = (H and H.blind) or BLIND
    if UI.mode == "playing" or UI.mode == "scoring" or UI.mode == "game_over" then
        if B then
            alpha(50); ui_blit(SCREEN_UP, 2, 21, "box"); alpha(100)
            ui_cell(SCREEN_UP, 4, 23, 5)
            txt(SCREEN_UP, 4, 32, short_num(B.chips), COL.mult)
            txt(SCREEN_UP, 4, 56, "Reward:", COL.white)
            txt(SCREEN_UP, 45, 56, number_to_payout(B.dollars), COL.money)
            Image.setTint(ui_atlas, B.color or COL.chips)
            ui_blit(SCREEN_UP, 2, 2, "blind")
            Image.setTint(ui_atlas, COL.white)
            local nm = B.name
            if B.disabled then nm = nm .. "*" end
            txt(SCREEN_UP, 5, 7, nm, COL.white)
        end
    elseif UI.mode == "blind_select" then
        ui_cell(SCREEN_UP, 14, 29 + (math.floor(now() / 250) % 2), 9)
    elseif UI.mode == "shop" or UI.mode == "pack" then
        shop_cell(SCREEN_UP, 2, 6, math.floor(now() / 250) % 2)
    end
    local rs = a and a.round_score or GAME.chips
    UI.disp_score = math.lerp(UI.disp_score or 0, rs, 0.2)
    txt(SCREEN_UP, 34, 28 + off, short_num(UI.disp_score), COL.white)
    local hname, chips, mult, lvl
    if a then
        hname, chips, mult, lvl = a.hand_name, a.chips, a.mult, a.level
    elseif UI.mode == "playing" and #HAND.highlighted > 0 then
        local text, disp = cached_hand_type()
        if GAME.hands[text] then
            hname = disp; chips = GAME.hands[text].chips; mult = GAME.hands[text].mult; lvl = GAME.hands[text].level
        end
    end
    draw_score_flames(chips, mult, B and B.chips)
    hname = hname or ""
    if lvl and hname ~= "" then hname = (HAND_SHORT_NAME[hname] or hname) .. " " .. lvl end
    txt(SCREEN_UP, 4, 50 + off, hname, COL.white)
    txt(SCREEN_UP, 6, 66 + off, short_num(chips or 0), COL.white)
    txt(SCREEN_UP, 48, 66 + off, short_num(mult or 0), COL.white)
    txt(SCREEN_UP, 8, 92 + off, tostring(H and H.hands or GAME.current_round.hands_left), COL.chips)
    txt(SCREEN_UP, 46, 92 + off, tostring(H and H.discards or GAME.current_round.discards_left), COL.mult)
    txt(SCREEN_UP, 16, 109 + off, tostring(H and H.dollars or GAME.dollars), COL.money)
    txt(SCREEN_UP, 8, 131 + off, (H and H.ante or GAME.round_resets.ante) .. "/" .. GAME.win_ante, COL.orange)
    txt(SCREEN_UP, 46, 131 + off, tostring(H and H.round or GAME.round), COL.orange)
end

local hand_cache_key, hand_cache_text, hand_cache_disp = nil, "", ""
function cached_hand_type()
    local k = ""
    for _, c in ipairs(HAND.highlighted) do k = k .. c.sort_id .. (c.key or "") .. c.base.value .. c.base.suit .. "," end
    k = k .. #JOKERS.cards
    if k ~= hand_cache_key then
        hand_cache_key = k
        hand_cache_text, hand_cache_disp = get_hand_type(HAND.highlighted)
    end
    return hand_cache_text, hand_cache_disp
end

HAND_SHORT_NAME = {["Three of a Kind"] = "3oaK", ["Four of a Kind"] = "4oaK", ["Five of a Kind"] = "5oaK",
                   ["Straight Flush"] = "Str.Flush", ["Royal Flush"] = "Royal Fl.", ["Flush House"] = "Fl.House",
                   ["Full House"] = "Full House", ["High Card"] = "High Card", ["Flush Five"] = "Flush Five"}

local function draw_items_top()
    local jp = joker_positions()
    for i, c in ipairs(JOKERS.cards) do
        local lift = pulse_lift(c)
        local sel = (UI.focus == "items" and items_list()[UI.item_cursor] == c)
        if sel then lift = lift + 8 end
        draw_item_shadow(SCREEN_UP, jp[i], JOKER_Y)
        draw_item(SCREEN_UP, jp[i], JOKER_Y - lift, c)
    end
    txt(SCREEN_UP, 230, 147, #JOKERS.cards .. "/" .. JOKERS.limit, COL.white)
    local cp = cons_positions()
    for i, c in ipairs(CONS.cards) do
        local lift = pulse_lift(c)
        local sel = (UI.focus == "items" and items_list()[UI.item_cursor] == c)
        if sel then lift = lift - 6 end
        draw_item_shadow(SCREEN_UP, cp[i], CONS_Y)
        draw_item(SCREEN_UP, cp[i], CONS_Y - lift, c)
    end
    txt(SCREEN_UP, 140, 4, #CONS.cards .. "/" .. CONS.limit, COL.white)
end

local function info_card_or_text()
    if UI.focus == "items" then return items_list()[UI.item_cursor] end
    local m = UI.mode
    if m == "shop" then return shop_focused() end
    if m == "pack" then
        if UI.row == 1 then return PACK_AREA and PACK_AREA.cards[UI.col] end
        return HAND.cards[UI.col]
    end
    if m == "playing" then
        local c = held_cards()[UI.cursor]
        if c and (c.config_center ~= P.c_base or c.edition or c.seal or c.debuff) then return c end
    end
    return nil
end

local function draw_info_panel()
    local x0, y0, x1, y1 = 84, 36, 252, 144
    alpha(35); fill(SCREEN_UP, x0, y0, x1, y1, COL.black); alpha(100)
    local c = info_card_or_text()
    local W = 27
    if c then
        if c ~= UI.desc_card or now() - (UI.desc_t or 0) > 400 then
            UI.desc_card = c; UI.desc_t = now()
            UI.desc_name, UI.desc_text = describe_card(c)
            UI.desc_lines = wrap_text(UI.desc_text, W)
        end
        local name = UI.desc_name
        txt(SCREEN_UP, x0 + 3, y0 + 3, name, COL.money)
        txt(SCREEN_UP, x0 + 3, y0 + 12, card_kind_label(c), COL.grey)
        for i, l in ipairs(UI.desc_lines) do
            if i > 9 then break end
            txt(SCREEN_UP, x0 + 3, y0 + 23 + (i - 1) * LINE_H, l, COL.white)
        end
        local foot = ""
        if c.area == JOKERS or c.area == CONS then
            foot = can_sell(c) and ("Sell $" .. c.sell_cost) or "Can't sell"
            if c.ability.consumeable then foot = foot .. "  A:Use Y:Sell" else foot = foot .. "  Y:Sell L/R:Move" end
        elseif c.cost and (UI.mode == "shop") then
            foot = "Cost $" .. c.cost
        end
        if foot ~= "" then txt(SCREEN_UP, x0 + 3, y1 - 10, foot, COL.money) end
        return
    end
    -- default: blind / tags info
    local y = y0 + 3
    if UI.mode == "blind_select" then
        local key = blind_key_on_deck()
        txt(SCREEN_UP, x0 + 3, y, P_BLINDS[key].name, COL.money); y = y + 10
        y = y + LINE_H * txt_wrap(SCREEN_UP, x0 + 3, y, blind_desc(key) ~= "" and blind_desc(key) or "No special rules", W, COL.white, 4)
    elseif BLIND or UI.anim then
        local B = (UI.anim and UI.anim.hud.blind) or BLIND
        txt(SCREEN_UP, x0 + 3, y, B.name .. (B.disabled and " (disabled)" or ""), COL.money); y = y + 10
        if B.boss then
            y = y + LINE_H * txt_wrap(SCREEN_UP, x0 + 3, y, blind_desc(B.key), W, COL.white, 4)
        end
        local dk = UI.anim and UI.anim.hud.deck or #DECK.cards
        local tot = UI.anim and UI.anim.hud.total or #PLAYING_CARDS
        txt(SCREEN_UP, x0 + 3, y, "Deck " .. dk .. "/" .. tot, COL.grey); y = y + 10
    end
    if #GAME.tags > 0 then
        txt(SCREEN_UP, x0 + 3, y + 2, "Tags:", COL.green); y = y + 11
        for i, t in ipairs(GAME.tags) do
            if y > y1 - 10 then break end
            txt(SCREEN_UP, x0 + 3, y, t.name, COL.white); y = y + LINE_H
        end
    end
    if UI.toast and now() - UI.toast_t < 1500 then
        txt(SCREEN_UP, x0 + 3, y1 - 10, UI.toast, COL.orange)
    end
end

local function draw_popups()
    local keep = {}
    for _, p in ipairs(POPUPS) do
        local t = now() - p.t0
        if t < p.dur then
            local pr = t / p.dur
            local a = 100
            if pr > 0.4 then a = math.floor(99 * (1 - (pr - 0.4) / 0.6)) end
            alpha(math.max(1, math.min(99, a)))
            local yy = p.y - math.floor(16 * pr)
            -- dark backing so the text stays readable over panels and cards
            fill(p.scr, p.x - 2, yy - 1, p.x + #p.text * CHAR_W + 1, yy + 9, COL.black)
            txt(p.scr, p.x, yy, p.text, p.col)
            alpha(100)
            table.insert(keep, p)
        end
    end
    POPUPS = keep
end

local function draw_row(cards, y, cursor_i, highlight_set, scoring_set)
    local pos = row_positions(#cards, 8, 248, PC_W, 28)
    for i, c in ipairs(cards) do
        local lift = pulse_lift(c)
        if cursor_i == i then lift = lift + 12 end
        if highlight_set and highlight_set[c] then lift = lift + 12 end
        if scoring_set and scoring_set[c] then lift = lift + 4 end
        draw_card_shadow(SCREEN_DOWN, pos[i], y)
        draw_playing_card(SCREEN_DOWN, pos[i], y - lift, c)
        if cursor_i == i then
            fill(SCREEN_DOWN, pos[i] + 9, y - lift - 6, pos[i] + 14, y - lift - 3, COL.white)
        end
    end
end

local function draw_prompts(play_ok, discard_ok)
    if not play_ok then alpha(50) end
    ui_cell(SCREEN_DOWN, 16, 118, 0)
    alpha(100)
    if not discard_ok then alpha(50) end
    ui_cell(SCREEN_DOWN, 144, 118, 3)
    alpha(100)
    ui_cell(SCREEN_DOWN, 16, 4, 2)
    ui_cell(SCREEN_DOWN, 149, 4, 1)
end

-- the draw pile, a little thicker the more cards are left (like Balatro)
function draw_deck_pile(x, y)
    local n = #DECK.cards
    if n == 0 then return end
    local layers = (n > 30 and 3) or (n > 10 and 2) or 1
    for i = layers - 1, 0, -1 do
        draw_card_back(SCREEN_DOWN, x - i, y + i, PC_W - 1, PC_H - 1)
    end
end

local function draw_playing_bottom()
    alpha(20); fill(SCREEN_DOWN, 0, 140, 256, 192, COL.black); alpha(100)
    if UI.anim then
        draw_row(UI.anim.played, SEL_Y, nil, nil, UI.anim.scoring)
        draw_row(UI.anim.held, HELD_Y, nil)
        draw_prompts(false, false)
        draw_deck_pile(228, 84)
        return
    end
    draw_row(HAND.highlighted, SEL_Y, nil)
    draw_row(held_cards(), HELD_Y, UI.focus == "hand" and UI.cursor or nil)
    draw_prompts(can_play(), can_discard())
    if UI.focus ~= "items" then txt(SCREEN_DOWN, 6, 24, "L/R:sort X:items START:deck/info", COL.grey) end
    draw_deck_pile(228, 84)
    txt(SCREEN_DOWN, 194, 104, #DECK.cards .. "/" .. #PLAYING_CARDS, COL.white)
end

function draw_blind_panel(x, y, key, state, raised, tagkey, orbital)
    local col = BLIND_COLORS[key] or COL.chips
    alpha(raised and 100 or 60)
    fill(SCREEN_DOWN, x, y, x + 84, 192, col)
    alpha(100)
    fill(SCREEN_DOWN, x + 1, y + 2, x + 83, 192, COL.dark)
    Image.setTint(ui_atlas, col)
    ui_blit(SCREEN_DOWN, x + 4, y + 3, "blind")
    Image.setTint(ui_atlas, COL.white)
    txt(SCREEN_DOWN, x + 6, y + 8, P_BLINDS[key].name, COL.white)
    alpha(50); ui_blit(SCREEN_DOWN, x + 4, y + 25, "box"); alpha(100)
    ui_cell(SCREEN_DOWN, x + 5, y + 27, 5)
    txt(SCREEN_DOWN, x + 4, y + 36, short_num(blind_chips_for(key)), COL.mult)
    txt(SCREEN_DOWN, x + 4, y + 47, "Reward:", COL.white)
    txt(SCREEN_DOWN, x + 46, y + 47, number_to_payout(blind_reward_for(key)), COL.money)
    local ty = y + 64
    if state == "Defeated" or state == "Skipped" then
        txt_c(SCREEN_DOWN, x, x + 84, ty, state, COL.grey)
    elseif tagkey then
        txt(SCREEN_DOWN, x + 4, ty, "Skip for:", COL.grey)
        local tname = P_TAGS[tagkey].name:gsub(" Tag", "")
        txt(SCREEN_DOWN, x + 4, ty + 10, tname, COL.green)
        if tagkey == "tag_orbital" and orbital then txt(SCREEN_DOWN, x + 4, ty + 20, orbital:sub(1, 13), COL.white) end
    else
        txt_wrap(SCREEN_DOWN, x + 4, ty, blind_desc(key), 13, COL.white, 5)
    end
end

local function draw_blind_select_bottom()
    alpha(20); fill(SCREEN_DOWN, 0, 0, 256, 20, COL.black); alpha(100)
    ui_cell(SCREEN_DOWN, 80, 5, 8)
    local rr = GAME.round_resets
    local keys = {"bl_small", "bl_big", rr.blind_choices.Boss}
    local names = {"Small", "Big", "Boss"}
    for i = 1, 3 do
        local on = (GAME.blind_on_deck == names[i])
        local tag = (i < 3) and rr.blind_tags[names[i]] or nil
        draw_blind_panel(1 + 85 * (i - 1), on and 56 or 68, keys[i], rr.blind_states[names[i]], on, tag,
            GAME.orbital_choices and GAME.orbital_choices[names[i]])
    end
    if GAME.used_vouchers.v_directors_cut or GAME.used_vouchers.v_retcon then
        txt(SCREEN_DOWN, 4, 24, "X: Reroll Boss ($10)", can_reroll_boss() and COL.white or COL.grey)
    end
    txt(SCREEN_DOWN, 4, 34, "SELECT:Jokers  START:Run info", COL.grey)
end

local function draw_round_eval_bottom()
    draw_panel(SCREEN_DOWN, 31, 63, 228, 192, Color.new256(32, 32, 34))
    Image.setTint(ui_atlas, COL.orange)
    ui_blit(SCREEN_DOWN, 94, 72, "blind")
    Image.setTint(ui_atlas, COL.white)

    shop_cell(SCREEN_DOWN, 98, 76, 2)
    local co = GAME.cash_out or {rows = {}, total = 0}
    txt(SCREEN_DOWN, 148, 77, "$" .. co.total, COL.white)
    local y = 104
    for _, r in ipairs(co.rows) do
        txt(SCREEN_DOWN, 40, y, r[1]:sub(1, 22), COL.white)
        txt(SCREEN_DOWN, 180, y, "$" .. r[2], COL.money)
        y = y + 11
        if y > 176 then break end
    end
    txt(SCREEN_DOWN, 70, 180, "A: Cash Out", COL.chips)
end

local function draw_shop_bottom()
    draw_panel(SCREEN_DOWN, 20, 40, 236, 192, COL.mult)
    local rows = shop_rows()
    local ys = {62, 114}
    for ri = 1, 2 do
        local r = rows[ri]
        local pos = row_positions(#r, 28, 228, JK_W, 40)
        for i, c in ipairs(r) do
            local sel = (UI.focus == "shop" or UI.focus == "hand") and UI.row == ri and UI.col == i
            local lift = sel and 6 or 0
            draw_item_shadow(SCREEN_DOWN, pos[i], ys[ri])
            draw_item(SCREEN_DOWN, pos[i], ys[ri] - lift, c)
            txt(SCREEN_DOWN, pos[i] + 1, ys[ri] + 30, "$" .. c.cost, can_afford(c.cost) and COL.money or COL.grey)
            if sel then rect(SCREEN_DOWN, pos[i] - 2, ys[ri] - lift - 2, pos[i] + JK_W + 1, ys[ri] - lift + JK_H + 1, COL.white) end
        end
    end
    txt(SCREEN_DOWN, 28, 45, "A:Buy  B:Buy & Use", COL.white)
    Image.setTint(ui_atlas, COL.mult)
    ui_blit(SCREEN_DOWN, 26, 172, "blind")
    Image.setTint(ui_atlas, COL.white)
    txt(SCREEN_DOWN, 32, 177, "X: Next Round", COL.white)
    Image.setTint(ui_atlas, COL.green)
    ui_blit(SCREEN_DOWN, 140, 172, "blind")
    Image.setTint(ui_atlas, COL.white)
    txt(SCREEN_DOWN, 146, 177, "Y: Reroll $" .. reroll_cost(), COL.white)
    txt(SCREEN_DOWN, 4, 4, "SELECT: sell/use items  START: info", COL.grey)
    local nk = GAME.need_reset_blinds and nil or blind_key_on_deck()
    txt(SCREEN_DOWN, 4, 14, nk and ("Next: " .. P_BLINDS[nk].name .. " (" .. short_num(blind_chips_for(nk)) .. ")")
        or ("Next: Ante " .. GAME.round_resets.ante .. " Small Blind"), COL.orange)
end

local function draw_pack_bottom()
    draw_panel(SCREEN_DOWN, 8, 18, 248, 112, COL.tarot)
    txt(SCREEN_DOWN, 14, 22, PACK.name, COL.money)
    txt(SCREEN_DOWN, 14, 32, "Choose " .. PACK.choices .. "   B: Skip", COL.white)
    local r = PACK_AREA.cards
    local pos = row_positions(#r, 14, 242, JK_W, 36)
    for i, c in ipairs(r) do
        local sel = UI.row == 1 and UI.col == i and UI.focus ~= "items"
        local lift = sel and 6 or 0
        draw_item_shadow(SCREEN_DOWN, pos[i], 60)
        if c.base and c.ability.set ~= "Joker" and not c.ability.consumeable then
            draw_playing_card(SCREEN_DOWN, pos[i] - 2, 56 - lift, c)
        else
            draw_item(SCREEN_DOWN, pos[i], 60 - lift, c)
        end
        if sel then rect(SCREEN_DOWN, pos[i] - 3, 56 - lift, pos[i] + JK_W + 2, 60 - lift + JK_H + 3, COL.white) end
    end
    if PACK.deals_hand then
        local hl = {}
        for _, c in ipairs(HAND.highlighted) do hl[c] = true end
        draw_row(HAND.cards, HELD_Y, (UI.row == 2 and UI.focus ~= "items") and UI.col or nil, hl)
        txt(SCREEN_DOWN, 8, 118, "UP/DOWN: switch row  A: pick", COL.grey)
    end
end

local function draw_end_bottom(win)
    alpha(40)
    fill(SCREEN_DOWN, 0, 0, 256, 192, win and Color.new256(0, 255, 0) or Color.new256(255, 0, 0))
    fill(SCREEN_UP, 80, 0, 256, 192, win and Color.new256(0, 255, 0) or Color.new256(255, 0, 0))
    alpha(100)
    draw_panel(SCREEN_DOWN, 31, 63, 228, 192, COL.white)
    draw_item(SCREEN_DOWN, 64, 112, {key = "j_joker", ability = {set = "Joker", name = "Joker"},
        config_center = {rarity = 1}})
    if win then
        txt(SCREEN_DOWN, 106, 76, "YOU WIN!", COL.white)
        txt(SCREEN_DOWN, 88, 118, "Good thing I didnt", COL.white)
        txt(SCREEN_DOWN, 88, 128, "bet against you!", COL.white)
        txt(SCREEN_DOWN, 46, 160, "A: Endless mode", COL.chips)
        txt(SCREEN_DOWN, 46, 172, "B: Return to menu", COL.white)
    else
        txt(SCREEN_DOWN, 96, 76, "YOU LOSE...", COL.white)
        txt(SCREEN_DOWN, 88, 118, "We folded like a", COL.white)
        txt(SCREEN_DOWN, 88, 128, "cheap suit!", COL.white)
        txt(SCREEN_DOWN, 46, 150, "Ante " .. GAME.round_resets.ante .. "  Round " .. GAME.round, COL.money)
        txt(SCREEN_DOWN, 54, 172, "PRESS A TO RETURN TO MENU", COL.white)
    end
end



local function draw_deck_select()
    if menubg then screen.blit(SCREEN_UP, 0, 0, menubg) end
    if logo then screen.blit(SCREEN_UP, 39, 44, logo) end
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.felt)
    draw_panel(SCREEN_DOWN, 8, 8, 248, 184, COL.chips)
    local key = DECK_LIST[UI.deck_idx]
    local d = P[key]
    txt_c(SCREEN_DOWN, 8, 248, 16, "< " .. d.name .. " >", COL.money)
    txt_wrap(SCREEN_DOWN, 18, 32, describe_deck(key), 36, COL.white, 5)
    draw_card_back(SCREEN_DOWN, 116, 82, 23, 31, nil, key)
    local won = PROFILE.decks[key]
    if won then txt(SCREEN_DOWN, 146, 92, "Won: " .. P_STAKES[STAKE_LIST[won]].name:gsub(" Stake", ""), COL.money) end
    local st = P_STAKES[STAKE_LIST[UI.stake]]
    txt_c(SCREEN_DOWN, 8, 248, 122, "Stake: " .. st.name .. " (UP/DOWN)", COL.orange)
    txt_wrap(SCREEN_DOWN, 18, 134, st.text:gsub(" Applies all previous Stakes", ""), 36, COL.white, 3)
    txt(SCREEN_DOWN, 18, 168, "A: Start run      B: Back", COL.chips)
end

function describe_deck(key)
    local center = P[key]
    local cfg = center.config
    local vars = {}
    if key == "b_red" then vars = {cfg.discards}
    elseif key == "b_blue" then vars = {cfg.hands}
    elseif key == "b_yellow" then vars = {cfg.dollars}
    elseif key == "b_green" then vars = {cfg.extra_hand_bonus, cfg.extra_discard_bonus}
    elseif key == "b_black" then vars = {cfg.joker_slot, -cfg.hands}
    elseif key == "b_magic" then vars = {"Crystal Ball", "The Fool"}
    elseif key == "b_nebula" then vars = {"Telescope", -1}
    elseif key == "b_zodiac" then vars = {"Tarot Merchant", "Planet Merchant", "Overstock"}
    elseif key == "b_painted" then vars = {cfg.hand_size, cfg.joker_slot}
    elseif key == "b_anaglyph" then vars = {"Double Tag"}
    elseif key == "b_plasma" then vars = {cfg.ante_scaling} end
    return fill_vars(center.text, vars)
end

function ui_draw()
    local m = UI.mode
    if m == "title" or m == "deck_select" or m == "collection" or m == "challenges" or m == "options" or m == "arttest" then
        ensure_menu_art()
    else
        free_menu_art()
    end
    if m == "title" then draw_title(); draw_popups(); return end
    if m == "deck_select" then draw_deck_select(); return end
    if m == "collection" then draw_collection(); return end
    if m == "challenges" then draw_challenges(); return end
    if m == "options" then draw_options(); return end
    if m == "arttest" then draw_art_test(); return end
    if BLIND and BLIND ~= UI.last_blind then UI.last_blind = BLIND; UI.boss_t = now() end
    draw_background()
    draw_hud()
    draw_items_top()
    if UI.overlay == "info" then
        draw_run_info()
        draw_popups()
        return
    end
    draw_info_panel()
    if m == "playing" or m == "scoring" then draw_playing_bottom()
    elseif m == "blind_select" then draw_blind_select_bottom()
    elseif m == "round_eval" then draw_round_eval_bottom()
    elseif m == "shop" then draw_shop_bottom()
    elseif m == "pack" then draw_pack_bottom()
    elseif m == "game_over" then draw_end_bottom(false)
    elseif m == "won" then draw_end_bottom(true) end
    if UI.focus == "items" then
        alpha(70); fill(SCREEN_DOWN, 0, 22, 256, 33, COL.black); alpha(100)
        txt(SCREEN_DOWN, 6, 24, "[JOKERS/ITEMS] B: back  (see top)", COL.money)
    end
    draw_popups()
end
