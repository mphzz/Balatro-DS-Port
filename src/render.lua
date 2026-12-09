-- =====================================================================
-- render.lua - drawing helpers for cards, jokers, consumables, text
-- =====================================================================
-- Uses the original port's sprites where they exist (playing cards,
-- the 15 original Joker sprites, HUD); everything else (135 jokers,
-- consumables, vouchers, packs) is drawn at runtime as a coloured card
-- with a short label, so no extra VRAM is needed.
-- =====================================================================

CHAR_W = 6
LINE_H = 9
PC_W, PC_H = 24, 32       -- playing card size
JK_W, JK_H = 19, 28       -- joker/consumable size

COL = {}
function init_colors()
    COL.white = Color.new(31, 31, 31)
    COL.grey = Color.new(20, 20, 20)
    COL.dark = Color.new256(49, 49, 51)
    COL.darker = Color.new256(39, 39, 46)
    COL.black = Color.new(0, 0, 0)
    COL.chips = Color.new256(99, 155, 255)
    COL.mult = Color.new256(241, 59, 59)
    COL.money = Color.new256(241, 184, 91)
    COL.orange = Color.new256(245, 136, 42)
    COL.green = Color.new256(85, 224, 139)
    COL.felt = Color.new256(57, 116, 92)
    COL.shadow = Color.new256(34, 72, 57)
    COL.tarot = Color.new256(167, 130, 209)
    COL.planet = Color.new256(19, 175, 206)
    COL.spectral = Color.new256(69, 132, 250)
    COL.voucher = Color.new256(203, 114, 74)
    COL.rarity = {Color.new256(0, 157, 255), Color.new256(78, 178, 99), Color.new256(254, 95, 85),
                  Color.new256(178, 106, 187)}
    COL.enh = {m_bonus = Color.new256(99, 155, 255), m_mult = Color.new256(241, 59, 59),
               m_wild = Color.new256(200, 80, 220), m_glass = Color.new256(180, 240, 255),
               m_steel = Color.new256(140, 150, 170), m_stone = Color.new256(120, 120, 120),
               m_gold = Color.new256(240, 200, 60), m_lucky = Color.new256(80, 210, 90)}
    COL.seal = {Gold = Color.new256(240, 200, 60), Red = Color.new256(230, 50, 50),
                Blue = Color.new256(60, 120, 250), Purple = Color.new256(170, 80, 220)}
    COL.ed = {foil = Color.new256(120, 170, 255), holo = Color.new256(255, 90, 140),
              polychrome = Color.new256(170, 255, 120), negative = Color.new256(40, 10, 60)}
    COL.pack = {Arcana = COL.tarot, Celestial = COL.planet, Spectral = COL.spectral,
                Standard = Color.new256(150, 150, 150), Buffoon = Color.new256(230, 80, 80)}
    COL.back = Color.new256(190, 50, 50)
    COL.back2 = Color.new256(240, 240, 240)
end

-- ---------------------------------------------------------------------
-- Per-card sprites (sprites/gen/<key>.png), loaded on demand and kept in
-- a small cache so only the cards on screen use VRAM.
-- ---------------------------------------------------------------------
SPRITE_CACHE = {}
SPRITE_CACHE_N = 0
-- The DS (uLibrary under MicroLua) stops drawing pictures correctly once
-- roughly 32 are live at once, whatever memory is free: newer ones come out
-- as dark boxes. Fixed images are now 3 sheets (+2 on menus), so the cache
-- keeps the total at 27 or less.
SPRITE_CACHE_MAX = 22
SPRITE_MISSING = {}       -- names that failed to load, so we don't retry every frame
local sprite_tick = 0

local function evict_oldest()
    local old, oldt = nil, math.huge
    for k, v in pairs(SPRITE_CACHE) do
        if v.t < oldt and not v.keep then old, oldt = k, v.t end
    end
    if not old then return false end
    Image.destroy(SPRITE_CACHE[old].img)
    SPRITE_CACHE[old] = nil
    SPRITE_CACHE_N = SPRITE_CACHE_N - 1
    return true
end

function free_sprite_cache(force)
    if KEEP_ART and not force then return end
    for k, v in pairs(SPRITE_CACHE) do Image.destroy(v.img) end
    SPRITE_CACHE, SPRITE_CACHE_N = {}, 0
    collectgarbage("collect")
end

local function try_load(path)
    local ok, img = pcall(Image.load, path, VRAM)
    if ok and img then return img end
    return nil
end

-- VRAM left free for the rest of the game (popups, card faces, menus)
VRAM_RESERVE = 24 * 1024
-- set at boot by vram_self_test(): does Image.destroy really give VRAM back?
DESTROY_FREES_VRAM = true

local function vram_free()
    if System and System.CurrentVramFree then
        local ok, v = pcall(System.CurrentVramFree)
        if ok and type(v) == "number" then return v end
    end
    return nil
end

local function pal_free()
    if System and System.CurrentPalFree then
        local ok, v = pcall(System.CurrentPalFree)
        if ok and type(v) == "number" then return v end
    end
    return nil
end

-- Palette memory is separate from VRAM: if it runs out, images still "load"
-- but draw as black boxes. Keep some free, like the VRAM reserve.
PAL_RESERVE = 2048
DESTROY_FREES_PAL = true
PAL_PER_IMAGE = 0

function vram_self_test()
    local f0, p0 = vram_free(), pal_free()
    local ok, img = pcall(Image.load, "sprites/gen/j_joker.png", VRAM)
    if not (ok and img) then return end
    local f1, p1 = vram_free(), pal_free()
    Image.destroy(img)
    local f2, p2 = vram_free(), pal_free()
    if f0 and f1 and f2 and f1 < f0 then DESTROY_FREES_VRAM = (f2 >= f0 - 64) end
    if p0 and p1 and p2 and p1 < p0 then
        PAL_PER_IMAGE = p0 - p1
        DESTROY_FREES_PAL = (p2 >= p0 - 4)
    end
    mem_log(string.format("self-test: vram %s/%s/%s pal %s/%s/%s -> destroy %s VRAM, %s palette (%d bytes per image)",
        tostring(f0), tostring(f1), tostring(f2), tostring(p0), tostring(p1), tostring(p2),
        DESTROY_FREES_VRAM and "frees" or "does NOT free",
        DESTROY_FREES_PAL and "frees" or "does NOT free", PAL_PER_IMAGE), true)
end

-- Pictures are never loaded while a frame is being drawn. Drawing code only
-- asks for them (get_sprite returns nil the first time, and the item shows
-- its plain design for that one frame); the loads happen between frames, in
-- sprites_between_frames(), the same situation as the game's boot loading.
-- Loading textures in the middle of a frame is the prime suspect for cards
-- turning into black boxes on real hardware while memory was plentiful.
SPRITE_PENDING, SPRITE_PENDING_SET = {}, {}
LOADS_PER_FRAME = 6

function get_sprite(name)
    sprite_tick = sprite_tick + 1
    local e = SPRITE_CACHE[name]
    if e then e.t = sprite_tick; return e.img end
    if SPRITE_MISSING[name] and sprite_tick - SPRITE_MISSING[name] < 600 then return nil end
    if not SPRITE_PENDING_SET[name] then
        SPRITE_PENDING_SET[name] = true
        table.insert(SPRITE_PENDING, name)
    end
    return nil
end

local function load_sprite_now(name)
    if SPRITE_CACHE[name] then return end
    local free, pfree = vram_free(), pal_free()
    local can_evict = DESTROY_FREES_VRAM and DESTROY_FREES_PAL and not KEEP_ART
    local function low()
        return (free and free < VRAM_RESERVE) or (pfree and pfree < PAL_RESERVE)
    end
    if can_evict then
        -- keep a reserve: evict least-recently-used sprites while memory is low
        if SPRITE_CACHE_N >= SPRITE_CACHE_MAX then evict_oldest() end
        while low() and evict_oldest() do free, pfree = vram_free(), pal_free() end
    elseif SPRITE_CACHE_N >= SPRITE_CACHE_MAX then
        -- can't free here, and more live pictures would pass the DS's cap:
        -- this item keeps its plain labelled design
        SPRITE_MISSING[name] = sprite_tick
        return
    end
    if low() then
        -- no room (and freeing wouldn't make any on this system): skip the art
        -- so the item draws its plain labelled design, never a black box
        SPRITE_MISSING[name] = sprite_tick
        mem_log("skipped " .. name .. " (memory low)")
        return
    end
    local path = "sprites/gen/" .. name .. ".png"
    local img = try_load(path)
    if not img and can_evict then
        -- VRAM full or fragmented: free half the cache and try once more
        for _ = 1, math.floor(SPRITE_CACHE_N / 2) do evict_oldest() end
        collectgarbage("collect")
        img = try_load(path)
    end
    if not img then
        SPRITE_MISSING[name] = sprite_tick
        mem_log("could not load " .. name)
        return
    end
    SPRITE_MISSING[name] = nil
    SPRITE_CACHE[name] = {img = img, t = sprite_tick}
    SPRITE_CACHE_N = SPRITE_CACHE_N + 1
end

-- Everything that creates or frees textures runs here, between frames.
BETWEEN_QUEUE = {}
function between_frames_do(fn) table.insert(BETWEEN_QUEUE, fn) end
-- Set to true to never free pictures during a session (diagnostic switch).
-- Testing on hardware showed dark cards are dark as soon as they load, so
-- freeing isn't the cause; the normal least-recently-used cache stays on.
KEEP_ART = false
MENU_ART_WANTED = false
CARD_FACES_REQUEST = nil
function sprites_between_frames()
    -- menu art follows the screen we're on
    MENU_ART_WAIT = math.max(0, (MENU_ART_WAIT or 0) - 1)
    if MENU_ART_WANTED and menubg == nil and MENU_ART_WAIT == 0 then load_menu_art_now()
    elseif not MENU_ART_WANTED and menubg ~= nil then free_menu_art_now() end
    -- a card-style switch asked for from the Options screen
    if CARD_FACES_REQUEST then
        local req = CARD_FACES_REQUEST
        CARD_FACES_REQUEST = nil
        req()
    end
    if #BETWEEN_QUEUE > 0 or #SPRITE_PENDING > 0 then
        -- Decoding a PNG needs a little free RAM (zlib + a pixel buffer). If
        -- it can't get it, the DS hands back a blank picture: a dark box. So
        -- clear out Lua's garbage first, giving the decoder as much as possible.
        collectgarbage("collect")
    end
    while #BETWEEN_QUEUE > 0 do
        local fn = table.remove(BETWEEN_QUEUE, 1)
        fn()
    end
    local n = 0
    while #SPRITE_PENDING > 0 and n < LOADS_PER_FRAME do
        local name = table.remove(SPRITE_PENDING, 1)
        SPRITE_PENDING_SET[name] = nil
        load_sprite_now(name)
        n = n + 1
    end
end

-- edition overlays stay loaded (tiny)
local FX_ALPHA = {foil = 55, holo = 45, polychrome = 40}
function edition_fx(scr, x, y, ed, playing)
    if not ed or ed.negative then return end
    local name = "fx_" .. ed.type .. (playing and "_pc" or "")
    local img = get_sprite(name)
    if SPRITE_CACHE[name] then SPRITE_CACHE[name].keep = true end
    if img then
        alpha(FX_ALPHA[ed.type] or 50)
        screen.blit(scr, x, y, img)
        alpha(100)
    end
end

function sprite_name(c)
    local k = c.key
    if c.ability.set == "Booster" then k = k:gsub("_%d$", "") end
    if SPRITES and SPRITES[k] then return k end
    return nil
end

-- sprite frames of the 15 original jokers (jokers.png order)
JOKER_SPRITE = {j_joker = 0, j_gluttenous_joker = 1, j_wrathful_joker = 2, j_lusty_joker = 3,
                j_greedy_joker = 4, j_jolly = 5, j_zany = 6, j_mad = 7, j_crazy = 8, j_droll = 9,
                j_sly = 10, j_clever = 11, j_half = 12, j_stencil = 13, j_banner = 14}

local ABBR_SKIP = {The = true, Joker = true, Card = true, Pack = true, of = true, a = true}
local abbr_cache = {}
function abbr(name)
    if abbr_cache[name] then return abbr_cache[name][1], abbr_cache[name][2] end
    local words = {}
    for w in name:gmatch("[%w]+") do table.insert(words, w) end
    local kept = {}
    for _, w in ipairs(words) do if not ABBR_SKIP[w] then table.insert(kept, w) end end
    if #kept == 0 then kept = words end
    local l1 = (kept[1] or "?"):sub(1, 3):upper()
    local l2 = kept[2] and kept[2]:sub(1, 3):upper() or (kept[1] or ""):sub(4, 6):upper()
    abbr_cache[name] = {l1, l2}
    return l1, l2
end

function txt(scr, x, y, s, col)
    screen.print(scr, math.floor(x), math.floor(y), s, col or COL.white)
end

-- centred text in [x0, x1]
function txt_c(scr, x0, x1, y, s, col)
    local w = #s * CHAR_W
    txt(scr, x0 + math.floor(((x1 - x0) - w) / 2), y, s, col)
end

function txt_wrap(scr, x, y, s, width_chars, col, max_lines)
    local lines = wrap_text(s, width_chars)
    for i, l in ipairs(lines) do
        if max_lines and i > max_lines then break end
        txt(scr, x, y + (i - 1) * LINE_H, l, col)
    end
    return #lines
end

function fill(scr, x0, y0, x1, y1, col) screen.drawFillRect(scr, x0, y0, x1, y1, col) end
function rect(scr, x0, y0, x1, y1, col) screen.drawRect(scr, x0, y0, x1, y1, col) end
function alpha(a) screen.setAlpha(a) end

function short_num(n)
    n = math.floor(n or 0)
    if n < 1000000 then return tostring(n) end
    if n < 1000000000 then return string.format("%.1fM", n / 1000000) end
    return string.format("%.1e", n)
end

-- ---------------------------------------------------------------------
-- Playing cards
-- ---------------------------------------------------------------------
-- The back art of the deck being played (or `key`, e.g. on deck select).
-- Big (24x32) for playing-card size, small (19x28) for joker size.
function current_back_key()
    return (GAME and GAME.back_key) or "b_red"
end

function draw_card_back(scr, x, y, w, h, col, key)
    key = key or current_back_key()
    local big = w >= PC_W - 1
    local img = get_sprite("back_" .. key .. (big and "" or "_s"))
    if img then
        screen.blit(scr, x, y, img)
        return
    end
    fill(scr, x, y, x + w, y + h, COL.back2)
    fill(scr, x + 2, y + 2, x + w - 2, y + h - 2, col or COL.back)
    rect(scr, x + 4, y + 4, x + w - 4, y + h - 4, COL.back2)
end

function draw_edition_overlay(scr, x, y, w, h, ed)
    if not ed then return end
    if ed.polychrome then
        alpha(35)
        fill(scr, x + 1, y + 1, x + w - 1, y + math.floor(h / 3), Color.new256(255, 120, 120))
        fill(scr, x + 1, y + math.floor(h / 3), x + w - 1, y + math.floor(2 * h / 3), Color.new256(120, 255, 140))
        fill(scr, x + 1, y + math.floor(2 * h / 3), x + w - 1, y + h - 1, Color.new256(120, 140, 255))
        alpha(100)
    else
        alpha(ed.negative and 50 or 30)
        fill(scr, x + 1, y + 1, x + w - 1, y + h - 1, COL.ed[ed.type])
        alpha(100)
    end
end

-- Playing card face style: "easy" (big rank, one large suit) or "classic"
-- (the original port's pip cards). Only the chosen set is in VRAM.
function card_face_suffix()
    return (PROFILE and PROFILE.cards == "classic") and "" or "_easy"
end

-- Load the chosen face set: one sheet, ranks across, suits h,d,s,c down.
-- The new sheet is loaded before the old one is freed, so if memory is short
-- the current set simply stays on screen.
SUIT_ROW = {h = 0, d = 1, s = 2, c = 3}
function load_card_faces()
    local name = (card_face_suffix() == "_easy") and "faces_easy" or "faces_classic"
    local path = "sprites/cards/playing_cards/" .. name .. ".png"
    if card_face_sheet then
        -- a style switch: only if there's clearly room for a second sheet
        local pf, vf = pal_free(), vram_free()
        if (pf and pf < PAL_RESERVE + 1024) or (vf and vf < 72 * 1024) then return false end
    end
    local ok, img = pcall(Image.load, path, VRAM)
    if not (ok and img) and card_face_sheet == nil then
        free_sprite_cache(true)                  -- boot: make room and retry
        ok, img = pcall(Image.load, path, VRAM)
    end
    if not (ok and img) then
        if card_face_sheet == nil then error("not enough VRAM for the playing cards") end
        return false
    end
    if card_face_sheet then Image.destroy(card_face_sheet) end
    card_face_sheet = img
    card_face_name = name
    return true
end

function toggle_card_style()
    if CARD_FACES_REQUEST then return end
    CARD_FACES_REQUEST = function()
        local old = PROFILE.cards
        PROFILE.cards = (old == "classic") and "easy" or "classic"
        if load_card_faces() then
            save_profile()
        else
            PROFILE.cards = old
            if toast then toast("Not enough memory to switch card style") end
        end
    end
end

function draw_playing_card(scr, x, y, c)
    x, y = math.floor(x), math.floor(y)
    if c.facing_back then
        draw_card_back(scr, x, y, PC_W - 1, PC_H - 1)
        return
    end
    if c.ability.effect == "Stone Card" then
        fill(scr, x, y, x + PC_W - 1, y + PC_H - 1, COL.white)
        fill(scr, x + 1, y + 1, x + PC_W - 2, y + PC_H - 2, COL.enh.m_stone)
        fill(scr, x + 6, y + 8, x + 9, y + 11, COL.grey)
        fill(scr, x + 14, y + 18, x + 17, y + 21, COL.grey)
    else
        local sheet = card_face_sheet
        if c.edition and c.edition.negative then
            sheet = get_sprite((card_face_name or "faces_easy") .. "_n") or sheet
        end
        local frame = card_face_frame[ID_RANKCHAR[c.base.id]]
        local row = SUIT_ROW[SUIT_LETTER[c.base.suit]] or 0
        screen.blit(scr, x, y, sheet, frame * PC_W, row * PC_H, PC_W, PC_H)
        local e = COL.enh[c.key]
        if e then
            rect(scr, x, y, x + PC_W - 1, y + PC_H - 1, e)
            rect(scr, x + 1, y + 1, x + PC_W - 2, y + PC_H - 2, e)
        end
    end
    if c.ability.effect == "Stone Card" then
        draw_edition_overlay(scr, x, y, PC_W - 1, PC_H - 1, c.edition)
    else
        edition_fx(scr, x, y, c.edition, true)
    end
    if c.seal then fill(scr, x + PC_W - 7, y + 3, x + PC_W - 4, y + 6, COL.seal[c.seal]) end
    if (c.ability.perma_bonus or 0) > 0 then fill(scr, x + 3, y + PC_H - 6, x + 5, y + PC_H - 4, COL.chips) end
    if c.debuff then
        alpha(45); fill(scr, x, y, x + PC_W - 1, y + PC_H - 1, COL.black); alpha(100)
        screen.drawLine(scr, x + 2, y + 2, x + PC_W - 3, y + PC_H - 3, COL.mult)
    end
end

-- solid shadows: the DS only has a limited number of alpha layers per frame
function draw_card_shadow(scr, x, y)
    fill(scr, x + 2, y + 3, x + PC_W + 1, y + PC_H + 2, COL.shadow)
end

-- ---------------------------------------------------------------------
-- Jokers, consumables, vouchers, packs (19x28)
-- ---------------------------------------------------------------------
local function base_card(scr, x, y, col)
    ui_blit(scr, x, y, "card")
    fill(scr, x + 2, y + 2, x + JK_W - 3, y + JK_H - 3, col)
end

local function label_card(scr, x, y, name, col, tcol)
    local l1, l2 = abbr(name)
    txt(scr, x + 1, y + 5, l1, tcol or COL.white)
    txt(scr, x + 1, y + 15, l2, tcol or COL.white)
end

function draw_item(scr, x, y, c)
    x, y = math.floor(x), math.floor(y)
    if c.base and (c.ability.set == "Default" or c.ability.set == "Enhanced") then
        draw_playing_card(scr, x - 2, y - 2, c)
        return
    end
    if c.facing_back then
        draw_card_back(scr, x, y, JK_W - 1, JK_H - 1, Color.new256(60, 90, 200))
        return
    end
    local set = c.ability.set
    local spr = sprite_name(c)
    if spr then
        local name = spr
        if c.edition and c.edition.negative and SPRITES_NEG[spr] then name = spr .. "_n" end
        local img = get_sprite(name)
        if img then screen.blit(scr, x, y, img) end
        edition_fx(scr, x, y, c.edition, false)
        if c.edition and c.edition.negative and not SPRITES_NEG[spr] then
            draw_edition_overlay(scr, x, y, JK_W - 1, JK_H - 1, c.edition)
        end
        draw_stickers(scr, x, y, c)
        return
    end
    if set == "Joker" then
        base_card(scr, x, y, COL.rarity[c.config_center.rarity] or COL.rarity[1])
        label_card(scr, x, y, c.ability.name)
    elseif set == "Tarot" or set == "Planet" or set == "Spectral" then
        base_card(scr, x, y, COL[set:lower()])
        label_card(scr, x, y, c.ability.name)
    elseif set == "Voucher" then
        fill(scr, x, y + 3, x + JK_W - 1, y + JK_H - 4, COL.white)
        fill(scr, x + 1, y + 4, x + JK_W - 2, y + JK_H - 5, COL.voucher)
        label_card(scr, x, y, c.ability.name)
    elseif set == "Booster" then
        local kind = c.config_center.kind or "Buffoon"
        fill(scr, x, y, x + JK_W - 1, y + JK_H - 1, COL.white)
        fill(scr, x + 1, y + 1, x + JK_W - 2, y + JK_H - 2, COL.pack[kind] or COL.grey)
        local size = c.ability.name:find("Mega") and "M" or (c.ability.name:find("Jumbo") and "J" or "N")
        txt(scr, x + 1, y + 5, kind:sub(1, 3):upper(), COL.white)
        txt(scr, x + 7, y + 15, size, COL.white)
    end
    draw_edition_overlay(scr, x, y, JK_W - 1, JK_H - 1, c.edition)
    draw_stickers(scr, x, y, c)
end

-- Eternal / Perishable / Rental badges (top of the card) + debuff mark
function draw_stickers(scr, x, y, c)
    local function badge(bx, col)
        fill(scr, bx, y, bx + 4, y + 4, COL.black)
        fill(scr, bx + 1, y + 1, bx + 3, y + 3, col)
    end
    if c.ability.eternal then badge(x, COL.money) end
    if c.ability.perishable then badge(x + 7, COL.chips) end
    if c.ability.rental then badge(x + JK_W - 5, COL.mult) end
    if c.ability.pinned then fill(scr, x + 8, y + JK_H - 2, x + 10, y + JK_H - 1, COL.white) end
    if c.debuff then
        alpha(45); fill(scr, x, y, x + JK_W - 1, y + JK_H - 1, COL.black); alpha(100)
        screen.drawLine(scr, x + 2, y + 2, x + JK_W - 3, y + JK_H - 3, COL.mult)
    end
end

function draw_item_shadow(scr, x, y)
    fill(scr, x + 2, y + 2, x + JK_W + 1, y + JK_H + 1, COL.shadow)
end

-- x positions for a row of n items of width w centred in [x0, x1]
function row_positions(n, x0, x1, w, max_sp)
    local pos = {}
    if n == 0 then return pos end
    local avail = x1 - x0
    local sp = max_sp or (w + 5)
    if n > 1 then sp = math.min(sp, (avail - w) / (n - 1)) end
    local total = (n - 1) * sp + w
    local start = x0 + (avail - total) / 2
    for i = 1, n do pos[i] = math.floor(start + (i - 1) * sp) end
    return pos
end

-- panel with the original port's dark frame
function draw_panel(scr, x0, y0, x1, y1, border)
    fill(scr, x0, y0, x1, y1, border or COL.dark)
    fill(scr, x0 + 3, y0 + 1, x1 - 3, y1, COL.dark)
    fill(scr, x0 + 1, y0 + 3, x1 - 1, y1, COL.dark)
    fill(scr, x0 + 5, y0 + 3, x1 - 5, y1 - 2, COL.darker)
end

-- =====================================================================
-- Memory diagnostics. Hold L + R and press SELECT to show/hide the numbers;
-- any image that fails to load is written to memlog.txt with the same
-- numbers, so a problem on real hardware can be reported exactly.
-- =====================================================================
MEMDIAG = {show = false, fails = 0, logged = 0}

-- Largest block of RAM Lua can still get, found by trying (in 16KB steps).
-- Only measured while the memory overlay is on, about once a second.
MEMDIAG.ram, MEMDIAG.ram_t = -1, -1000
function ram_probe()
    collectgarbage("collect")
    local lo, hi = 0, 2048            -- KB
    while hi - lo > 16 do
        local mid = math.floor((lo + hi) / 2)
        local ok = pcall(string.rep, "x", mid * 1024)
        if ok then lo = mid else hi = mid end
        collectgarbage("collect")
    end
    return lo
end

function mem_numbers()
    local vram = (System and System.CurrentVramFree) and System.CurrentVramFree() or -1
    local pal = (System and System.CurrentPalFree) and System.CurrentPalFree() or -1
    return math.floor(collectgarbage("count")), vram, pal
end

function mem_log(what, info)
    if not info then MEMDIAG.fails = MEMDIAG.fails + 1 end
    if MEMDIAG.logged >= 50 then return end        -- don't fill the card
    MEMDIAG.logged = MEMDIAG.logged + 1
    local lua_kb, vram, pal = mem_numbers()
    local f = io.open("memlog.txt", MEMDIAG.logged == 1 and "w" or "a")  -- fresh log each boot
    if f then
        f:write(string.format("%s | lua %dKB vramfree %d palfree %d cache %d ramblock %dK\n",
            what, lua_kb, vram, pal, SPRITE_CACHE_N or 0, ram_probe()))
        f:close()
    end
end

function mem_overlay_input()
    if Keys.held.L and Keys.held.R and Keys.newPress.Select then
        MEMDIAG.show = not MEMDIAG.show
        return true
    end
    return false
end

function mem_overlay_draw()
    if not MEMDIAG.show then return end
    local lua_kb, vram, pal = mem_numbers()
    local t = now()
    if t - MEMDIAG.ram_t > 1000 then MEMDIAG.ram, MEMDIAG.ram_t = ram_probe(), t end
    fill(SCREEN_UP, 0, 172, 256, 182, COL.black)
    txt(SCREEN_UP, 2, 173, string.format("free RAM block ~%dK", MEMDIAG.ram), COL.white)
    fill(SCREEN_UP, 0, 182, 256, 192, COL.black)
    txt(SCREEN_UP, 2, 183, string.format("V%d P%d img%d f%d %s%s L%dK",
        vram, pal, (SPRITE_CACHE_N or 0) + 3 + (menubg and 2 or 0), MEMDIAG.fails,
        DESTROY_FREES_VRAM and "D" or "ND", DESTROY_FREES_PAL and "P" or "NP", lua_kb), COL.white)
end

-- Menu-only art (title swirl + logo, ~96KB of VRAM). Loaded when a menu is
-- shown and freed while a run is on screen, so runs have that VRAM for cards.
function ensure_menu_art() MENU_ART_WANTED = true end
function free_menu_art() MENU_ART_WANTED = false end

function load_menu_art_now()
    local ok1, bg = pcall(Image.load, "sprites/ui/mainmenubg.png", VRAM)
    local ok2, lg = pcall(Image.load, "sprites/ui/logo.png", VRAM)
    if not (ok1 and bg) or not (ok2 and lg) then
        -- no room right now: free cached card art and try again next frame
        if ok1 and bg then Image.destroy(bg) end
        if ok2 and lg then Image.destroy(lg) end
        free_sprite_cache()
        MENU_ART_WAIT = 300          -- don't retry (and reread the files) every frame
        return
    end
    Image.scale(bg, 256, 194)
    menubg, logo = bg, lg
end

function free_menu_art_now()
    -- if destroying doesn't give memory back on this system, keep it loaded:
    -- loading it again every visit to the menu would only use more
    if KEEP_ART or not (DESTROY_FREES_VRAM and DESTROY_FREES_PAL) then return end
    Image.destroy(menubg); Image.destroy(logo)
    menubg, logo = nil, nil
end

-- regions of sprites/ui/ui_atlas.png (tools/art/pack_ui.py)
UI_REGION = {box = {0, 185, 76, 46}, blind = {76, 185, 76, 17}, card = {152, 185, 19, 28}}
function ui_blit(scr, x, y, name)
    local r = UI_REGION[name]
    screen.blit(scr, x, y, ui_atlas, r[1], r[2], r[3], r[4])
end
-- prompt-button cells (96x16) and shop-sign cells (76x35)
function ui_cell(scr, x, y, cell)
    screen.blit(scr, x, y, ui_atlas, (cell % 2) * 96, 105 + math.floor(cell / 2) * 16, 96, 16)
end
function shop_cell(scr, x, y, cell)
    screen.blit(scr, x, y, ui_atlas, (cell % 3) * 76, math.floor(cell / 3) * 35, 76, 35)
end

-- draw one cell of a sheet laid out `per_row` cells per row
function draw_cell(scr, x, y, img, cell, w, h, per_row)
    screen.blit(scr, x, y, img, (cell % per_row) * w, math.floor(cell / per_row) * h, w, h)
end
