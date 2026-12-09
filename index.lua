-- =====================================================================
-- Balatro DS Port - index.lua (entry point)
-- =====================================================================
-- MicroLua runs everything in one global Lua state: dofile() just adds
-- each module's globals. Load order matters.
--   src/data_gen.lua    all Jokers/Tarots/Planets/Spectrals/Vouchers/
--                       Decks/Packs/Tags/Blinds/Stakes (generated from
--                       the game's own data by tools/dump.lua)
--   src/core.lua        game state, card objects, pools, creation
--   src/poker.lua       poker hand evaluation
--   src/jokers.lua      every Joker's effect (calculate_joker)
--   src/consumables.lua Tarot / Planet / Spectral effects
--   src/blind.lua       Small/Big/Boss blind logic
--   src/flow.lua        run flow: rounds, scoring, shop, packs, tags
--   src/describe.lua    description text for every item
--   src/render.lua      card / joker drawing
--   src/ui.lua          screens, controls, animations
-- =====================================================================

dofile("src/data_gen.lua")
dofile("src/challenges_gen.lua")
dofile("src/sprite_list.lua")
dofile("src/utils.lua")
dofile("src/core.lua")
dofile("src/poker.lua")
dofile("src/jokers.lua")
dofile("src/consumables.lua")
dofile("src/blind.lua")
dofile("src/flow.lua")
dofile("src/describe.lua")
dofile("src/render.lua")
dofile("src/save.lua")
dofile("src/music.lua")
dofile("src/flames_gen.lua")
init_colors()
load_profile()

-- Images (same assets as the original port)
load_card_faces()   -- easy-read or classic faces (Options), see render.lua
vram_self_test()    -- does freeing a picture give its memory back here? (render.lua)
card_face_frame = {}
do
    local ranks = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "j", "q", "k", "a"}
    for i, rank in ipairs(ranks) do card_face_frame[rank] = i - 1 end
end
-- one pre-composited HUD panel instead of two layers (tools/art/pack_ui.py)
hud = Image.load("sprites/ui/hud_merged.png", VRAM)
-- one shared sheet for the shop sign, prompt buttons, blind boxes and card
-- frame (tools/art/pack_ui.py): the DS caps how many pictures can be live
ui_atlas = Image.load("sprites/ui/ui_atlas.png", VRAM)
-- menubg / logo are only needed on menu screens: loaded on demand and freed
-- when a run starts (menu_art() / free_menu_art() in render.lua)

random_timer = Timer.new()
random_timer:start()

dofile("src/ui.lua")
dofile("src/menus.lua")

-- ---------------------------------------------------------------------
-- Background music: Balatro's five synced layers (see src/music.lua)
-- ---------------------------------------------------------------------
music_start()

-- =====================================================================
-- Main loop (START on the title screen quits back to MicroLua)
-- =====================================================================
-- Keep the Lua heap close to what is actually live. The DS has 4MB in all
-- and the music takes 2.6MB, so the default GC (which lets the heap reach
-- twice the live size before collecting) can run out of room.
collectgarbage("setpause", 110)
collectgarbage("setstepmul", 300)
collectgarbage("collect")

local running = true
local function frame_fn()
    if not mem_overlay_input() then ui_input() end
    ui_draw()
    mem_overlay_draw()
end
while running do
    Controls.read()
    if UI.mode == "title" and Keys.newPress.Start then running = false end

    local ok, err = pcall(frame_fn)
    if not ok and tostring(err):find("memory") then
        -- out of RAM: drop every cached sprite, collect, and carry on
        mem_log("out of memory: " .. tostring(err))
        pcall(free_sprite_cache)
        collectgarbage("collect")
        ok = true
    end
    if not ok then
        -- show the error instead of crashing to a blank screen
        screen.print(SCREEN_DOWN, 0, 0, "Error (please report):", Color.new(31, 0, 0))
        screen.drawTextBox(SCREEN_DOWN, 0, 10, 255, 191, tostring(err), Color.new(31, 31, 31))
        if Keys.newPress.Start then running = false end
    end
    local mok, merr = pcall(music_update)
    if not mok then MUSIC.err = merr end
    -- finish this frame, then load/free textures while nothing is being drawn
    if stopDrawing and startDrawing then
        stopDrawing()
        local sok, serr = pcall(sprites_between_frames)
        if not sok then mem_log("between frames: " .. tostring(serr)) end
        startDrawing()
    else
        render()
        pcall(sprites_between_frames)
    end
end

music_stop()
if card_face_sheet then Image.destroy(card_face_sheet) end
