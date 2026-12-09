-- =====================================================================
-- menus.lua - Run Info (hands / blinds / vouchers / deck / options),
-- deck viewer, Collection, Options and the title menu
-- =====================================================================

local function np(k) return Keys.newPress[k] end
local function wrapi(v, n)
    if n <= 0 then return 1 end
    if v > n then return 1 end
    if v < 1 then return n end
    return v
end

SPEEDS = {1, 2, 4}
function game_speed() return PROFILE.speed or 1 end

-- =====================================================================
-- Title menu
-- =====================================================================
UI.title_idx = 1
function title_items()
    local t = {}
    if UI.has_save == nil then UI.has_save = has_saved_run() end
    if UI.has_save then table.insert(t, {"Continue", "continue"}) end
    table.insert(t, {"New Run", "new"})
    table.insert(t, {"Challenges", "challenges"})
    table.insert(t, {"Collection", "collection"})
    table.insert(t, {"Options & Stats", "options"})
    return t
end

function input_title()
    local items = title_items()
    if np("Up") then UI.title_idx = UI.title_idx - 1 end
    if np("Down") then UI.title_idx = UI.title_idx + 1 end
    UI.title_idx = wrapi(UI.title_idx, #items)
    if np("A") then
        local act = items[UI.title_idx][2]
        if act == "continue" then
            if load_run() then
                UI.mode = STATE; UI.focus = (STATE == "shop") and "shop" or "hand"
                UI.row, UI.col, UI.cursor = 1, 1, 1
                UI.last_sig = save_signature()
                POPUPS = {}
            else
                UI.has_save = false
                toast("Save file could not be loaded")
            end
        elseif act == "new" then
            UI.mode = "deck_select"
        elseif act == "challenges" then
            UI.mode = "challenges"
        elseif act == "collection" then
            open_collection()
        elseif act == "options" then
            UI.mode = "options"; UI.opt_idx = 1
        end
    end
end

function draw_title()
    if menubg then Image.mirrorV(menubg, true) end
    if menubg then screen.blit(SCREEN_DOWN, 0, -1, menubg) end
    if menubg then Image.mirrorV(menubg, false) end
    if menubg then screen.blit(SCREEN_UP, 0, 0, menubg) end
    if logo then screen.blit(SCREEN_UP, 39, 44 - (UI.logo_bop / 30), logo) end
    UI.logo_bop = UI.logo_bop + 1
    if UI.logo_bop > 119 then UI.logo_bop = -120 end
    alpha(50); fill(SCREEN_UP, 0, 192, 256, 178, COL.black); alpha(100)
    local items = title_items()
    local h = #items * 16 + 8
    local y0 = 96 - math.floor(h / 2)
    alpha(50); fill(SCREEN_DOWN, 0, y0 - 2, 256, y0 + h + 2, COL.black); alpha(100)
    fill(SCREEN_DOWN, 0, y0, 256, y0 + h, Color.new256(111, 111, 111))
    for i, it in ipairs(items) do
        local y = y0 + 6 + (i - 1) * 16
        local sel = (i == UI.title_idx)
        if sel then fill(SCREEN_DOWN, 60, y - 3, 196, y + 10, COL.mult) end
        txt_c(SCREEN_DOWN, 0, 256, y, it[1], COL.white)
    end
    txt(SCREEN_DOWN, 4, 178, "UP/DOWN + A        START: quit", COL.grey)
    txt(SCREEN_UP, 2, 182, "GAME BY LOCALTHUNK - DS PORT BY MPHZ", COL.white)
    if UI.toast and now() - UI.toast_t < 1500 then txt(SCREEN_DOWN, 4, 4, UI.toast, COL.orange) end
end

-- =====================================================================
-- Options & stats (from title) / options tab (in run)
-- =====================================================================
function card_style_label()
    return PROFILE.cards == "classic" and "Classic" or "Easy read"
end

-- row 1 = game speed, row 2 = card style
function input_options_common(row)
    if row == 2 then
        if np("Left") or np("Right") or np("A") then toggle_card_style() end
        return
    end
    if np("Left") or np("Right") then
        local i = index_of(SPEEDS, game_speed()) or 1
        i = wrapi(i + (np("Right") and 1 or -1), #SPEEDS)
        PROFILE.speed = SPEEDS[i]
        save_profile()
    end
end

function input_options()
    if np("Up") then UI.opt_idx = wrapi(UI.opt_idx - 1, 2) end
    if np("Down") then UI.opt_idx = wrapi(UI.opt_idx + 1, 2) end
    input_options_common(UI.opt_idx)
    if np("X") then art_test_start() end
    if np("B") or np("Start") then UI.mode = "title" end
end

-- ---------------------------------------------------------------------
-- Art test (Options, X): a diagnostic for dark-box cards on real hardware.
-- Round 1 loads 24 joker pictures and shows them. Each A press frees that
-- round's pictures and loads the next 24 in the freed memory. If cards turn
-- dark only from round 2 on, freeing pictures is what breaks them; if they
-- are dark in round 1, loading itself is the problem.
-- ---------------------------------------------------------------------
ARTTEST = nil
local function art_test_names(round)
    local out, i = {}, 0
    for _, k in ipairs(POOLS and POOLS.Joker or {}) do
        local key = type(k) == "table" and k.key or k
        i = i + 1
        if i > (round - 1) * 24 and #out < 24 then table.insert(out, key) end
    end
    return out
end

local function art_test_load(round)
    local T = ARTTEST
    for _, img in ipairs(T.imgs) do Image.destroy(img) end
    T.imgs = {}
    T.round = round
    T.before = {System.CurrentVramFree and System.CurrentVramFree() or -1,
                System.CurrentPalFree and System.CurrentPalFree() or -1}
    for _, key in ipairs(art_test_names(round)) do
        local pf = System.CurrentPalFree and System.CurrentPalFree()
        local vf = System.CurrentVramFree and System.CurrentVramFree()
        if (pf and pf < PAL_RESERVE) or (vf and vf < VRAM_RESERVE) then break end
        local ok, img = pcall(Image.load, "sprites/gen/" .. key .. ".png", VRAM)
        if ok and img then table.insert(T.imgs, img) end
    end
    T.after = {System.CurrentVramFree and System.CurrentVramFree() or -1,
               System.CurrentPalFree and System.CurrentPalFree() or -1}
    mem_log(string.format("art test round %d: %d loaded, vram %d -> %d, pal %d -> %d",
        round, #T.imgs, T.before[1], T.after[1], T.before[2], T.after[2]), true)
end

function art_test_start()
    ARTTEST = {imgs = {}, round = 0}
    UI.mode = "arttest"
    between_frames_do(function() art_test_load(1) end)
end

function input_art_test()
    local T = ARTTEST
    if np("A") and T.round < 6 then
        local r = T.round + 1
        between_frames_do(function() art_test_load(r) end)
    end
    if np("B") then
        between_frames_do(function()
            for _, img in ipairs(T.imgs) do Image.destroy(img) end
            T.imgs = {}
        end)
        UI.mode = "options"
    end
end

function draw_art_test()
    local T = ARTTEST
    fill(SCREEN_UP, 0, 0, 256, 192, COL.dark)
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.felt)
    txt(SCREEN_UP, 8, 8, "ART TEST - round " .. T.round .. " of 6", COL.money)
    txt(SCREEN_UP, 8, 24, "Round 1: 24 pictures loaded.", COL.white)
    txt(SCREEN_UP, 8, 34, "Each A: free them, load 24 more.", COL.white)
    txt(SCREEN_UP, 8, 50, "Note which rounds show dark boxes", COL.orange)
    txt(SCREEN_UP, 8, 60, "and send a photo of each.", COL.orange)
    if T.before then
        txt(SCREEN_UP, 8, 84, string.format("VRAM free %d -> %d", T.before[1], T.after[1]), COL.white)
        txt(SCREEN_UP, 8, 94, string.format("Pal free  %d -> %d", T.before[2], T.after[2]), COL.white)
        txt(SCREEN_UP, 8, 104, "loaded " .. #T.imgs .. " / 24", COL.white)
    end
    txt(SCREEN_UP, 8, 172, "A: next round   B: back", COL.chips)
    for i, img in ipairs(T.imgs) do
        local x, y = 6 + ((i - 1) % 8) * 31, 8 + math.floor((i - 1) / 8) * 36
        screen.blit(SCREEN_DOWN, x, y, img)
    end
end

local function draw_stats(scr, x, y)
    local s = PROFILE.stats
    local rows = {
        {"Runs", s.runs}, {"Wins", s.wins}, {"Losses", s.losses},
        {"Best hand", short_num(s.best_hand)}, {"Highest ante", s.best_ante},
        {"Most money", "$" .. s.most_money}, {"Most rounds", s.best_round},
    }
    for i, r in ipairs(rows) do
        txt(scr, x, y + (i - 1) * 11, r[1], COL.white)
        txt(scr, x + 100, y + (i - 1) * 11, tostring(r[2]), COL.money)
    end
end

function draw_options()
    if menubg then screen.blit(SCREEN_UP, 0, 0, menubg) end
    alpha(70); fill(SCREEN_UP, 20, 20, 236, 172, COL.black); alpha(100)
    txt_c(SCREEN_UP, 0, 256, 26, "STATS", COL.money)
    draw_stats(SCREEN_UP, 40, 44)
    local y = 130
    txt(SCREEN_UP, 30, y, "Best stake won per deck:", COL.green)
    local won = {}
    for _, key in ipairs(DECK_LIST) do
        local st = PROFILE.decks[key]
        if st then table.insert(won, P[key].name:gsub(" Deck", "") .. ":" .. st) end
    end
    txt_wrap(SCREEN_UP, 30, y + 11, #won > 0 and table.concat(won, " ") or "none yet", 33, COL.white, 3)
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.felt)
    draw_panel(SCREEN_DOWN, 8, 8, 248, 184, COL.chips)
    txt_c(SCREEN_DOWN, 8, 248, 18, "OPTIONS", COL.money)
    local s1, s2 = UI.opt_idx == 1, UI.opt_idx == 2
    if s1 then fill(SCREEN_DOWN, 16, 46, 240, 72, COL.dark) end
    txt(SCREEN_DOWN, 24, 50, "Game speed:", s1 and COL.white or COL.grey)
    txt(SCREEN_DOWN, 120, 50, "< " .. game_speed() .. "x >", COL.orange)
    txt(SCREEN_DOWN, 24, 62, "(scoring animation speed)", COL.grey)
    if s2 then fill(SCREEN_DOWN, 16, 80, 240, 106, COL.dark) end
    txt(SCREEN_DOWN, 24, 84, "Card style:", s2 and COL.white or COL.grey)
    txt(SCREEN_DOWN, 120, 84, "< " .. card_style_label() .. " >", COL.orange)
    txt(SCREEN_DOWN, 24, 96, "(how playing cards are drawn)", COL.grey)
    draw_card_samples(SCREEN_DOWN, 76, 116)
    txt(SCREEN_DOWN, 24, 168, "UP/DOWN: pick  LEFT/RIGHT: change", COL.chips)
    txt(SCREEN_DOWN, 24, 178, "X: art test (diagnostic)", COL.grey)
end

-- =====================================================================
-- Run Info overlay (START during a run)
-- =====================================================================
RUN_TABS_BASE = {"Hands", "Blinds", "Vouchers", "Deck", "Options"}
RUN_TABS = RUN_TABS_BASE
UI.info_tab = 1
UI.deck_row, UI.deck_col = 1, 1
UI.deck_remaining = false
UI.vouch_idx = 1
UI.opt_idx = 1

function open_run_info(tab)
    if GAME and GAME.challenge then
        RUN_TABS = {"Hands", "Blinds", "Vouchers", "Deck", "Rules", "Options"}
    else
        RUN_TABS = RUN_TABS_BASE
    end
    if UI.info_tab > #RUN_TABS then UI.info_tab = 1 end
    UI.overlay = "info"
    if tab then UI.info_tab = tab end
    UI.quit_confirm = false
end

-- deck grouped by suit, each sorted high -> low
function deck_rows()
    local src = PLAYING_CARDS
    if UI.deck_remaining then src = DECK.cards end
    local rows = {}
    for i, s in ipairs(SUIT_LIST) do rows[i] = {} end
    local idx = {Spades = 1, Hearts = 2, Clubs = 3, Diamonds = 4}
    for _, c in ipairs(src) do table.insert(rows[idx[c.base.suit]], c) end
    for i = 1, 4 do
        table.sort(rows[i], function(a, b)
            local sa, sb = (a.ability.effect == "Stone Card") and 1 or 0, (b.ability.effect == "Stone Card") and 1 or 0
            if sa ~= sb then return sa < sb end
            if a.base.id ~= b.base.id then return a.base.id > b.base.id end
            return a.sort_id < b.sort_id
        end)
    end
    return rows
end

local function used_vouchers_list()
    local t = {}
    for _, v in ipairs(POOLS.Voucher) do
        if GAME.used_vouchers[v.key] then
            UI.vcache = UI.vcache or {}
            if not UI.vcache[v.key] then UI.vcache[v.key] = Card.new(v) end
            table.insert(t, UI.vcache[v.key])
        end
    end
    return t
end

function input_overlay()
    if np("L") then UI.info_tab = wrapi(UI.info_tab - 1, #RUN_TABS); UI.quit_confirm = false end
    if np("R") then UI.info_tab = wrapi(UI.info_tab + 1, #RUN_TABS); UI.quit_confirm = false end
    if np("B") or np("Start") then UI.overlay = nil; UI.quit_confirm = false; return end
    local tab = RUN_TABS[UI.info_tab]
    if tab == "Deck" then
        local rows = deck_rows()
        if np("Up") then UI.deck_row = wrapi(UI.deck_row - 1, 4) end
        if np("Down") then UI.deck_row = wrapi(UI.deck_row + 1, 4) end
        if np("Left") then UI.deck_col = UI.deck_col - 1 end
        if np("Right") then UI.deck_col = UI.deck_col + 1 end
        local n = #rows[UI.deck_row]
        UI.deck_col = (n == 0) and 1 or wrapi(UI.deck_col, n)
        if np("Y") then UI.deck_remaining = not UI.deck_remaining end
    elseif tab == "Vouchers" then
        local n = #used_vouchers_list()
        if np("Left") then UI.vouch_idx = UI.vouch_idx - 1 end
        if np("Right") then UI.vouch_idx = UI.vouch_idx + 1 end
        if np("Up") then UI.vouch_idx = UI.vouch_idx - 8 end
        if np("Down") then UI.vouch_idx = UI.vouch_idx + 8 end
        UI.vouch_idx = math.max(1, math.min(math.max(1, n), UI.vouch_idx))
    elseif tab == "Options" then
        if np("Up") then UI.opt_idx = wrapi(UI.opt_idx - 1, 3) end
        if np("Down") then UI.opt_idx = wrapi(UI.opt_idx + 1, 3) end
        if UI.opt_idx <= 2 then input_options_common(UI.opt_idx) end
        if UI.opt_idx == 3 and np("A") then
            if UI.quit_confirm then
                UI.overlay = nil; UI.quit_confirm = false
                if GAME and STATE ~= "game_over" then
                    GAME.round_resets = GAME.round_resets
                    profile_run_ended(false)
                end
                delete_saved_run(); UI.has_save = false
                UI.mode = "title"; STATE = "menu"
            else
                UI.quit_confirm = true
            end
        end
    end
end

-- ---------------- drawing helpers ----------------
local function draw_tabs()
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.darker)
    local x = 2
    local short = #RUN_TABS > 5
    for i, t in ipairs(RUN_TABS) do
        if short then t = ({Hands = "Hand", Blinds = "Blind", Vouchers = "Vouch", Deck = "Deck", Rules = "Rules", Options = "Opt"})[t] end
        local w = #t * CHAR_W + 6
        local sel = (i == UI.info_tab)
        fill(SCREEN_DOWN, x, 1, x + w, 12, sel and COL.mult or COL.dark)
        txt(SCREEN_DOWN, x + 3, 3, t, sel and COL.white or COL.grey)
        x = x + w + 2
    end
    txt(SCREEN_DOWN, 4, 182, "L/R: tab   B/START: close", COL.grey)
end

local function top_panel()
    alpha(85); fill(SCREEN_UP, 82, 34, 254, 146, COL.darker); alpha(100)
end

local function draw_hands_tab()
    txt(SCREEN_DOWN, 4, 16, "Hand          Lv  Chips x Mult  #", COL.money)
    local y = 27
    for _, h in ipairs(HAND_ORDER) do
        local d = GAME.hands[h]
        if d.visible then
            local nm = (HAND_SHORT_NAME[h] or h):sub(1, 13)
            local lvcol = d.level > 1 and COL.orange or COL.white
            txt(SCREEN_DOWN, 4, y, nm, COL.white)
            txt(SCREEN_DOWN, 88, y, tostring(d.level), lvcol)
            txt(SCREEN_DOWN, 112, y, short_num(d.chips), COL.chips)
            txt(SCREEN_DOWN, 152, y, "x" .. short_num(d.mult), COL.mult)
            txt(SCREEN_DOWN, 214, y, tostring(d.played), COL.grey)
            y = y + 12
        end
    end
    top_panel()
    txt(SCREEN_UP, 86, 37, GAME.challenge_name or P[GAME.back_key].name, COL.money)
    txt(SCREEN_UP, 86, 47, P_STAKES[STAKE_LIST[GAME.stake]].name, COL.orange)
    txt(SCREEN_UP, 86, 60, "Most played:", COL.grey)
    local best, bp = nil, 0
    for _, h in ipairs(HAND_ORDER) do if GAME.hands[h].played > bp then best = h; bp = GAME.hands[h].played end end
    txt(SCREEN_UP, 86, 70, best and (best .. " (" .. bp .. ")") or "-", COL.white)
    txt(SCREEN_UP, 86, 84, "Hands played: " .. GAME.hands_played, COL.white)
    txt(SCREEN_UP, 86, 94, "Blinds skipped: " .. (GAME.skips or 0), COL.white)
    txt(SCREEN_UP, 86, 104, "Interest cap: $" .. math.floor(GAME.interest_cap / 5) * GAME.interest_amount, COL.white)
end

local function draw_blinds_tab()
    local rr = GAME.round_resets
    txt(SCREEN_DOWN, 4, 16, "Ante " .. rr.ante .. " blinds", COL.money)
    -- after a boss is beaten the next ante isn't rolled until leaving the shop
    local keys = {"bl_small", "bl_big", rr.blind_choices.Boss}
    local names = {"Small", "Big", "Boss"}
    for i = 1, 3 do
        local on = (GAME.blind_on_deck == names[i]) and not GAME.need_reset_blinds
        local tag = (i < 3) and rr.blind_tags[names[i]] or nil
        draw_blind_panel(1 + 85 * (i - 1), on and 30 or 40, keys[i], rr.blind_states[names[i]], on, tag,
            GAME.orbital_choices and GAME.orbital_choices[names[i]])
    end
    -- top: details of the boss, tags owned
    top_panel()
    local boss = rr.blind_choices.Boss
    txt(SCREEN_UP, 86, 37, "Boss: " .. P_BLINDS[boss].name, COL.mult)
    local y = 48 + LINE_H * txt_wrap(SCREEN_UP, 86, 48, blind_desc(boss), 27, COL.white, 3)
    txt(SCREEN_UP, 86, y + 2, "Up next: " .. (GAME.need_reset_blinds and "Ante " .. (rr.ante) .. " Small"
        or (GAME.blind_on_deck .. " Blind")), COL.orange)
    y = y + 14
    if #GAME.tags > 0 then
        txt(SCREEN_UP, 86, y, "Your tags:", COL.green); y = y + 10
        for _, t in ipairs(GAME.tags) do
            if y > 136 then break end
            txt(SCREEN_UP, 86, y, t.name, COL.white); y = y + LINE_H
        end
    end
end

local function draw_vouchers_tab()
    local list = used_vouchers_list()
    txt(SCREEN_DOWN, 4, 16, "Redeemed vouchers: " .. #list, COL.money)
    if #list == 0 then txt(SCREEN_DOWN, 4, 40, "None yet. Buy them in the shop.", COL.grey) end
    for i, c in ipairs(list) do
        local col = (i - 1) % 8
        local row = math.floor((i - 1) / 8)
        local x, y = 10 + col * 30, 30 + row * 36
        local sel = (i == UI.vouch_idx)
        draw_item(SCREEN_DOWN, x, y - (sel and 4 or 0), c)
        if sel then rect(SCREEN_DOWN, x - 2, y - 6, x + JK_W + 1, y + JK_H - 2, COL.white) end
    end
    top_panel()
    local c = list[UI.vouch_idx]
    if c then
        local name, text = describe_card(c)
        txt(SCREEN_UP, 86, 37, name, COL.money)
        txt_wrap(SCREEN_UP, 86, 50, text, 27, COL.white, 9)
    end
end

local DECK_Y = {18, 56, 94, 132}
local function draw_deck_tab()
    local rows = deck_rows()
    for r = 1, 4 do
        local cards = rows[r]
        local y = DECK_Y[r]
        txt(SCREEN_DOWN, 1, y + 12, SUIT_LETTER[SUIT_LIST[r]]:upper(), COL.white)
        local pos = row_positions(#cards, 9, 254, PC_W, 20)
        for i, c in ipairs(cards) do
            local sel = (r == UI.deck_row and i == UI.deck_col)
            local fb = c.facing_back
            c.facing_back = nil
            draw_playing_card(SCREEN_DOWN, pos[i], y - (sel and 5 or 0), c)
            c.facing_back = fb
            if sel then rect(SCREEN_DOWN, pos[i] - 1, y - 6, pos[i] + PC_W, y + PC_H - 4, COL.white) end
        end
    end
    local total, remaining = #PLAYING_CARDS, #DECK.cards
    txt(SCREEN_DOWN, 4, 170, (UI.deck_remaining and "Remaining in deck " or "Full deck ") ..
        (UI.deck_remaining and remaining or total) .. "   Y: " .. (UI.deck_remaining and "full deck" or "remaining"), COL.money)
    -- top: summary + selected card
    top_panel()
    local src = UI.deck_remaining and DECK.cards or PLAYING_CARDS
    local ranks, suits = {}, {Spades = 0, Hearts = 0, Clubs = 0, Diamonds = 0}
    local aces, faces, nums, stones, enh = 0, 0, 0, 0, 0
    for _, c in ipairs(src) do
        suits[c.base.suit] = suits[c.base.suit] + 1
        if c.ability.effect == "Stone Card" then stones = stones + 1
        else
            ranks[c.base.id] = (ranks[c.base.id] or 0) + 1
            if c.base.id == 14 then aces = aces + 1 elseif c.base.id >= 11 then faces = faces + 1 else nums = nums + 1 end
        end
        if c.config_center ~= P.c_base then enh = enh + 1 end
    end
    txt(SCREEN_UP, 86, 37, "Aces " .. aces .. "  Faces " .. faces .. "  Nums " .. nums, COL.white)
    txt(SCREEN_UP, 86, 47, "S" .. suits.Spades .. " H" .. suits.Hearts .. " C" .. suits.Clubs .. " D" .. suits.Diamonds ..
        (stones > 0 and ("  Stone " .. stones) or ""), COL.white)
    local line = ""
    for id = 14, 2, -1 do
        line = line .. VALUE_SHORT[ID_VALUE[id]] .. ":" .. (ranks[id] or 0) .. " "
        if id == 9 then txt(SCREEN_UP, 86, 57, line, COL.grey); line = "" end
    end
    txt(SCREEN_UP, 86, 67, line, COL.grey)
    local c = rows[UI.deck_row][UI.deck_col]
    if c then
        local name, text = describe_card(c)
        txt(SCREEN_UP, 86, 81, name, COL.money)
        local status = index_of(DECK.cards, c) and "In draw pile" or
            (index_of(HAND.cards, c) and "In hand" or (index_of(DISCARD.cards, c) and "Played/discarded" or ""))
        txt(SCREEN_UP, 86, 91, status, COL.grey)
        txt_wrap(SCREEN_UP, 86, 102, text, 27, COL.white, 4)
    end
end

-- a few sample cards so the style choice is visible right away
function draw_card_samples(scr, x, y)
    for i, s in ipairs({{"Hearts", 7}, {"Spades", 10}, {"Diamonds", 12}, {"Clubs", 14}}) do
        local c = {base = {suit = s[1], id = s[2]}, ability = {}, key = "c_base"}
        draw_playing_card(scr, x + (i - 1) * 27, y, c)
    end
end

local function draw_options_tab()
    txt(SCREEN_DOWN, 4, 16, "Options", COL.money)
    local sel1, sel2, sel3 = UI.opt_idx == 1, UI.opt_idx == 2, UI.opt_idx == 3
    if sel1 then fill(SCREEN_DOWN, 10, 34, 246, 46, COL.dark) end
    txt(SCREEN_DOWN, 16, 36, "Game speed:  < " .. game_speed() .. "x >", sel1 and COL.white or COL.grey)
    if sel2 then fill(SCREEN_DOWN, 10, 50, 246, 62, COL.dark) end
    txt(SCREEN_DOWN, 16, 52, "Card style:  < " .. card_style_label() .. " >", sel2 and COL.white or COL.grey)
    if sel3 then fill(SCREEN_DOWN, 10, 66, 246, 78, COL.dark) end
    txt(SCREEN_DOWN, 16, 68, UI.quit_confirm and "Press A again to ABANDON run" or "Abandon run (A)", sel3 and COL.mult or COL.grey)
    draw_card_samples(SCREEN_DOWN, 76, 86)
    txt(SCREEN_DOWN, 16, 124, "The run is saved automatically at", COL.grey)
    txt(SCREEN_DOWN, 16, 134, "the blind select and in the shop.", COL.grey)
    txt(SCREEN_DOWN, 16, 144, "Quit any time and choose Continue.", COL.grey)
    top_panel()
    txt(SCREEN_UP, 86, 37, "Stats", COL.money)
    draw_stats(SCREEN_UP, 86, 50)
end

function draw_run_info()
    draw_tabs()
    local tab = RUN_TABS[UI.info_tab]
    if tab == "Hands" then draw_hands_tab()
    elseif tab == "Blinds" then draw_blinds_tab()
    elseif tab == "Vouchers" then draw_vouchers_tab()
    elseif tab == "Deck" then draw_deck_tab()
    elseif tab == "Options" then draw_options_tab()
    elseif tab == "Rules" then draw_rules_tab() end
end

function draw_rules_tab()
    local ch = get_challenge(GAME.challenge)
    txt(SCREEN_DOWN, 4, 16, "Challenge: " .. (GAME.challenge_name or ""), COL.money)
    if not ch then return end
    local lines = wrap_text(challenge_detail_text(ch), 41)
    for i, l in ipairs(lines) do
        if i > 14 then break end
        txt(SCREEN_DOWN, 4, 28 + (i - 1) * LINE_H, l, COL.white)
    end
end

-- =====================================================================
-- Collection (from the title screen)
-- =====================================================================
COLL_TABS = {
    {"Jokers", "Joker"}, {"Tarots", "Tarot"}, {"Planets", "Planet"}, {"Spectral", "Spectral"},
    {"Vouchers", "Voucher"}, {"Packs", "Booster"}, {"Decks", "Back"}, {"Tags", "Tag"}, {"Blinds", "Blind"},
    {"Cards", "Enhanced"},
}
UI.coll_tab, UI.coll_idx, UI.coll_page = 1, 1, 1
-- 18 per page: with the DS's cap on live pictures, a page must fit the cache
local COLS, ROWS = 6, 3
local PER_PAGE = COLS * ROWS

local function coll_list()
    local set = COLL_TABS[UI.coll_tab][2]
    UI.coll_cache = UI.coll_cache or {}
    if UI.coll_cache[set] then return UI.coll_cache[set] end
    local t = {}
    if set == "Tag" then
        for _, v in ipairs(POOLS.Tag) do table.insert(t, {tag = v}) end
    elseif set == "Blind" then
        local bl = {}
        for k, v in pairs(P_BLINDS) do table.insert(bl, v) end
        table.sort(bl, function(a, b) return (a.order or 0) < (b.order or 0) end)
        for _, v in ipairs(bl) do table.insert(t, {blind = v}) end
    elseif set == "Back" then
        for _, v in ipairs(POOLS.Back) do table.insert(t, {deck = v}) end
    elseif set == "Enhanced" then
        for _, v in ipairs(POOLS.Enhanced) do
            table.insert(t, {card = Card.new(v, {suit = "Spades", value = "Ace"})})
        end
        for _, e in ipairs({"foil", "holo", "polychrome", "negative"}) do
            local c = Card.new(P.c_base, {suit = "Hearts", value = "King"})
            c:set_edition({[e] = true})
            table.insert(t, {card = c})
        end
        for _, s in ipairs({"Gold", "Red", "Blue", "Purple"}) do
            local c = Card.new(P.c_base, {suit = "Clubs", value = "7"})
            c:set_seal(s)
            table.insert(t, {card = c})
        end
    else
        for _, v in ipairs(POOLS[set]) do table.insert(t, {card = Card.new(v)}) end
    end
    UI.coll_cache[set] = t
    return t
end

function open_collection()
    -- a throwaway game state so cards can be built and described
    GAME = init_game_object()
    new_areas(GAME)
    BLIND = nil
    STATE = "menu"
    UI.coll_cache = nil
    UI.mode = "collection"
end

function input_collection()
    if np("L") then UI.coll_tab = wrapi(UI.coll_tab - 1, #COLL_TABS); UI.coll_idx = 1 end
    if np("R") then UI.coll_tab = wrapi(UI.coll_tab + 1, #COLL_TABS); UI.coll_idx = 1 end
    local n = #coll_list()
    if np("Left") then UI.coll_idx = UI.coll_idx - 1 end
    if np("Right") then UI.coll_idx = UI.coll_idx + 1 end
    if np("Up") then UI.coll_idx = UI.coll_idx - COLS end
    if np("Down") then UI.coll_idx = UI.coll_idx + COLS end
    if UI.coll_idx < 1 then UI.coll_idx = n end
    if UI.coll_idx > n then UI.coll_idx = 1 end
    if np("B") or np("Start") then
        UI.mode = "title"; GAME = nil; UI.has_save = nil
        UI.coll_cache = nil          -- ~300 card objects: don't keep them around
        collectgarbage("collect")
    end
end

local function draw_coll_entry(x, y, e, sel)
    local yy = y - (sel and 4 or 0)
    if e.card then
        draw_item(SCREEN_DOWN, x, yy, e.card)
    elseif e.deck then
        draw_card_back(SCREEN_DOWN, x, yy, JK_W - 1, JK_H - 1, nil, e.deck.key)
        local st = PROFILE.decks[e.deck.key]
        if st then fill(SCREEN_DOWN, x + 13, yy + 2, x + 16, yy + 5, COL.money) end
    elseif e.tag then
        fill(SCREEN_DOWN, x + 1, yy + 6, x + JK_W - 1, yy + 22, COL.green)
        txt(SCREEN_DOWN, x + 1, yy + 10, e.tag.name:sub(1, 3):upper(), COL.white)
    elseif e.blind then
        local col = BLIND_COLORS[e.blind.key] or COL.chips
        fill(SCREEN_DOWN, x, yy + 4, x + JK_W - 1, yy + 23, col)
        local l1 = abbr(e.blind.name)
        txt(SCREEN_DOWN, x + 1, yy + 10, l1, COL.white)
    end
    if sel then rect(SCREEN_DOWN, x - 2, yy - 2, x + JK_W + 1, yy + JK_H + 1, COL.white) end
end

function draw_collection()
    if menubg then screen.blit(SCREEN_UP, 0, 0, menubg) end
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.darker)
    local tab = COLL_TABS[UI.coll_tab]
    txt(SCREEN_DOWN, 4, 3, "< " .. tab[1] .. " >", COL.money)
    local list = coll_list()
    local page = math.floor((UI.coll_idx - 1) / PER_PAGE)
    local pages = math.max(1, math.ceil(#list / PER_PAGE))
    txt(SCREEN_DOWN, 150, 3, "Page " .. (page + 1) .. "/" .. pages .. "  " .. #list, COL.grey)
    for i = page * PER_PAGE + 1, math.min(#list, (page + 1) * PER_PAGE) do
        local k = i - page * PER_PAGE - 1
        local x = 14 + (k % COLS) * 40
        local y = 22 + math.floor(k / COLS) * 50
        draw_coll_entry(x, y, list[i], i == UI.coll_idx)
    end
    txt(SCREEN_DOWN, 4, 180, "L/R: category  D-pad: browse  B: back", COL.grey)
    -- description on top
    alpha(80); fill(SCREEN_UP, 16, 30, 240, 176, COL.black); alpha(100)
    local e = list[UI.coll_idx]
    if not e then return end
    local name, text, kind = "", "", ""
    if e.card then
        name, text = describe_card(e.card)
        kind = card_kind_label(e.card)
        if e.card.config_center.cost and e.card.ability.set ~= "Enhanced" and e.card.ability.set ~= "Default" then
            kind = kind .. "   Cost $" .. e.card.config_center.cost
        end
    elseif e.deck then
        name, text, kind = e.deck.name, describe_deck(e.deck.key), "Deck"
        local st = PROFILE.decks[e.deck.key]
        if st then text = text .. "\nWon on: " .. P_STAKES[STAKE_LIST[st]].name end
    elseif e.tag then
        name, text = e.tag.name, tag_text({key = e.tag.key, ability = {}})
        kind = "Tag" .. (e.tag.min_ante and ("  (ante " .. e.tag.min_ante .. "+)") or "")
    elseif e.blind then
        name = e.blind.name
        text = (e.blind.text and e.blind.text ~= "" and e.blind.text or "No special rules")
        text = text:gsub("#1#", "[most played hand]")
        kind = e.blind.boss and (e.blind.boss.showdown and "Showdown Boss (ante 8, 16...)" or
            ("Boss Blind (ante " .. e.blind.boss.min .. "+)")) or "Blind"
        text = text .. "\nScore: x" .. e.blind.mult .. " base   Reward: $" .. e.blind.dollars
    end
    txt(SCREEN_UP, 22, 36, name, COL.money)
    txt(SCREEN_UP, 22, 46, kind, COL.grey)
    txt_wrap(SCREEN_UP, 22, 60, text, 35, COL.white, 12)
end

-- =====================================================================
-- Challenges
-- =====================================================================
UI.ch_idx = 1

local function name_of(id)
    if P[id] then return P[id].name end
    if P_TAGS[id] then return P_TAGS[id].name end
    if P_BLINDS[id] then return P_BLINDS[id].name end
    return id
end

-- human readable rule lines for a challenge
function challenge_rule_lines(ch)
    local lines = {}
    for _, v in ipairs(ch.rules.custom or {}) do
        local t = CH_TEXT["ch_c_" .. v.id]
        if t then table.insert(lines, (t:gsub("#1#", tostring(v.value or "")))) end
    end
    for _, v in ipairs(ch.rules.modifiers or {}) do
        local t = CH_TEXT["ch_m_" .. v.id]
        if t then table.insert(lines, (t:gsub("#1#", tostring(v.value)))) end
    end
    return lines
end

function challenge_detail_text(ch)
    local parts = {}
    local rules = challenge_rule_lines(ch)
    table.insert(parts, "Rules: " .. (#rules > 0 and table.concat(rules, ". ") or "none"))
    local j = {}
    for _, v in ipairs(ch.jokers or {}) do
        local n = name_of(v.id)
        if v.edition then n = n .. " (" .. v.edition .. ")" end
        if v.eternal then n = n .. " [Eternal]" end
        table.insert(j, n)
    end
    if #j > 0 then table.insert(parts, "Jokers: " .. table.concat(j, ", ")) end
    local c = {}
    for _, v in ipairs(ch.consumeables or {}) do table.insert(c, name_of(v.id)) end
    if #c > 0 then table.insert(parts, "Items: " .. table.concat(c, ", ")) end
    local vs = {}
    for _, v in ipairs(ch.vouchers or {}) do table.insert(vs, name_of(v.id)) end
    if #vs > 0 then table.insert(parts, "Vouchers: " .. table.concat(vs, ", ")) end
    local de = ch.deck or {}
    if de.cards then
        local enh, seals, ranks = {}, {}, {}
        for _, pc in ipairs(de.cards) do
            if pc.e then enh[pc.e] = (enh[pc.e] or 0) + 1 end
            if pc.g then seals[pc.g] = (seals[pc.g] or 0) + 1 end
            ranks[pc.r] = true
        end
        local extra = {}
        for k, n in pairs(enh) do table.insert(extra, n .. " " .. P[k].name:gsub(" Card", "")) end
        for k, n in pairs(seals) do table.insert(extra, n .. " " .. k .. " Seal") end
        local missing = {}
        for _, r in ipairs({"A", "K", "Q", "J", "T", "9", "8", "7", "6", "5", "4", "3", "2"}) do
            if not ranks[r] then table.insert(missing, r == "T" and "10" or r) end
        end
        if #missing > 0 then table.insert(extra, "no " .. table.concat(missing, "/")) end
        table.insert(parts, "Deck: " .. #de.cards .. " cards" .. (#extra > 0 and (" (" .. table.concat(extra, ", ") .. ")") or ""))
    else
        table.insert(parts, "Deck: standard 52 cards")
    end
    local r = ch.restrictions or {}
    local b, seen = {}, {}
    for _, v in ipairs(r.banned_cards or {}) do
        local n = name_of(v.id)
        if v.ids then n = n:gsub(" %d$", ""):gsub("Normal ", "") .. "s" end
        if not seen[n] then seen[n] = true; table.insert(b, n) end
    end
    for _, v in ipairs(r.banned_tags or {}) do table.insert(b, name_of(v.id)) end
    for _, v in ipairs(r.banned_other or {}) do table.insert(b, name_of(v.id)) end
    if #b > 0 then table.insert(parts, "Banned: " .. table.concat(b, ", ")) end
    return table.concat(parts, "\n")
end

function input_challenges()
    local n = #CHALLENGES
    if np("Up") then UI.ch_idx = wrapi(UI.ch_idx - 1, n); UI.ch_scroll = 0 end
    if np("Down") then UI.ch_idx = wrapi(UI.ch_idx + 1, n); UI.ch_scroll = 0 end
    if np("Left") then UI.ch_idx = math.max(1, UI.ch_idx - 10); UI.ch_scroll = 0 end
    if np("Right") then UI.ch_idx = math.min(n, UI.ch_idx + 10); UI.ch_scroll = 0 end
    if np("R") then UI.ch_scroll = (UI.ch_scroll or 0) + 4 end
    if np("L") then UI.ch_scroll = math.max(0, (UI.ch_scroll or 0) - 4) end
    if np("B") then UI.mode = "title" end
    if np("A") then
        math.randomseed(random_timer:getTime() + ((os and os.time) and os.time() or 0))
        start_run(nil, 1, CHALLENGES[UI.ch_idx])
        PROFILE.stats.runs = PROFILE.stats.runs + 1
        save_profile()
        UI.run_end_done, UI.win_done, UI.last_sig = false, false, nil
        UI.mode = STATE
        UI.focus = "hand"
        UI.cursor = 1
        POPUPS = {}
    end
end

function draw_challenges()
    -- top: details of the highlighted challenge
    if menubg then screen.blit(SCREEN_UP, 0, 0, menubg) end
    alpha(85); fill(SCREEN_UP, 6, 6, 250, 186, COL.black); alpha(100)
    local ch = CHALLENGES[UI.ch_idx]
    local done = PROFILE.challenges and PROFILE.challenges[ch.id]
    txt(SCREEN_UP, 12, 10, ch.name, COL.money)
    if done then txt(SCREEN_UP, 186, 10, "COMPLETE", COL.green) end
    local lines = wrap_text(challenge_detail_text(ch), 39)
    local start = math.min(UI.ch_scroll or 0, math.max(0, #lines - 18))
    for i = 1, 18 do
        local l = lines[start + i]
        if not l then break end
        local col = COL.white
        if l:match("^Rules:") or l:match("^Jokers:") or l:match("^Items:") or l:match("^Vouchers:") or
            l:match("^Deck:") or l:match("^Banned:") then col = COL.orange end
        txt(SCREEN_UP, 12, 22 + (i - 1) * LINE_H, l, col)
    end
    if #lines > 18 then txt(SCREEN_UP, 150, 178, "L/R: scroll", COL.grey) end
    -- bottom: the list
    fill(SCREEN_DOWN, 0, 0, 256, 192, COL.felt)
    draw_panel(SCREEN_DOWN, 4, 4, 252, 188, COL.mult)
    local n = #CHALLENGES
    local won = 0
    for _, c in ipairs(CHALLENGES) do if PROFILE.challenges and PROFILE.challenges[c.id] then won = won + 1 end end
    txt(SCREEN_DOWN, 12, 8, "CHALLENGES  " .. won .. "/" .. n .. " complete", COL.money)
    for i = 1, n do
        local c = CHALLENGES[i]
        local col_i = (i <= 10) and 0 or 1
        local row = (i - 1) % 10
        local x = 12 + col_i * 120
        local y = 22 + row * 14
        if i == UI.ch_idx then fill(SCREEN_DOWN, x - 3, y - 2, x + 114, y + 10, COL.mult) end
        local mark = (PROFILE.challenges and PROFILE.challenges[c.id]) and "*" or " "
        txt(SCREEN_DOWN, x, y, (mark .. c.name):sub(1, 18), COL.white)
    end
    txt(SCREEN_DOWN, 12, 166, "A: start  B: back  * = completed", COL.chips)
    txt(SCREEN_DOWN, 12, 176, "Challenges are played on White Stake", COL.grey)
end
