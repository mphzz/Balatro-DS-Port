-- =====================================================================
-- Music: Balatro's layered soundtrack
--
-- Balatro plays its five music tracks at the same time, perfectly in
-- sync, and only changes their volumes (engine/sound_manager.lua
-- RESTART_MUSIC + SET_SFX, functions/misc_functions.lua modulate_sound):
--
--   music2  Arcana / Spectral / Standard / Buffoon pack open
--   music3  Celestial pack open
--   music4  in the shop
--   music5  a Boss Blind is active (until it is defeated)
--   music1  everything else
--
-- The wanted track fades toward full volume and the others toward 0 at
-- rate dt*3, so the change is a quick, smooth blend of the same song.
-- On Game Over the whole mix slides down to half speed (PITCH_MOD).
--
-- soundbanks/soundbank.bin holds the five layers (SFX 0..4) cut at the
-- same loop points and flagged as looping samples, so the DS sound
-- hardware loops them with no gap and they never drift apart.
-- tools/audio/build_music.py rebuilds it from the game's own files.
-- =====================================================================

MUSIC = {
    tracks = 5,
    max_volume = 160,      -- same loudness the port always used (0..255)
    handles = {},
    vol = {1, 0, 0, 0, 0}, -- Balatro starts music1 at 1, the rest at 0
    sent_vol = {},
    pitch = 1,
    sent_pitch = 1024,   -- only touch the rate once it actually changes
    timer = nil,
    last_ms = 0,
}

local MENU_MODES = {title = true, deck_select = true, collection = true,
                    challenges = true, options = true, arttest = true}

local function in_run()
    return not MENU_MODES[UI and UI.mode or "title"]
end

-- Same priority order as Balatro's desired_track.
function music_desired_track()
    if not in_run() then return 1 end
    if STATE == "pack" and PACK then
        if PACK.kind == "Celestial" then return 3 end  -- booster_pack_meteors
        return 2                                       -- sparkles / plain booster
    end
    if STATE == "shop" then return 4 end
    if BLIND and BLIND.boss then return 5 end
    return 1
end

function music_target_pitch()
    if in_run() and STATE == "game_over" then return 0.5 end
    return 1
end

function music_start()
    Sound.loadBank("soundbanks/soundbank.bin")
    for i = 1, MUSIC.tracks do Sound.loadSFX(i - 1) end
    -- start all layers back to back in the same frame so they stay in sync
    for i = 1, MUSIC.tracks do MUSIC.handles[i] = Sound.startSFX(i - 1) end
    for i = 1, MUSIC.tracks do
        local v = math.floor(MUSIC.vol[i] * MUSIC.max_volume + 0.5)
        Sound.setSFXVolume(MUSIC.handles[i], v)
        MUSIC.sent_vol[i] = v
    end
    MUSIC.timer = Timer.new()
    MUSIC.timer:start()
    MUSIC.last_ms = 0
end

-- Pure easing step, separated so the tests can drive it without a DS.
function music_step(dt)
    if dt > 0.25 then dt = 0.25 end   -- a long hitch shouldn't snap the mix
    local want = music_desired_track()
    local k = math.min(1, dt * 3)
    for i = 1, MUSIC.tracks do
        local target = (i == want) and 1 or 0
        MUSIC.vol[i] = MUSIC.vol[i] + (target - MUSIC.vol[i]) * k
    end
    local kp = math.min(1, dt)
    MUSIC.pitch = MUSIC.pitch * (1 - kp) + music_target_pitch() * kp
end

function music_update()
    if not MUSIC.timer then return end
    local now = MUSIC.timer:getTime()
    local dt = (now - MUSIC.last_ms) / 1000
    MUSIC.last_ms = now
    if dt <= 0 then return end
    music_step(dt)
    for i = 1, MUSIC.tracks do
        local v = math.floor(MUSIC.vol[i] * MUSIC.max_volume + 0.5)
        if v ~= MUSIC.sent_vol[i] then
            Sound.setSFXVolume(MUSIC.handles[i], v)
            MUSIC.sent_vol[i] = v
        end
    end
    -- Maxmod rate: 1024 = the sample's own speed. Change all layers in the
    -- same frame so they keep playing in step.
    local p = math.floor(MUSIC.pitch * 1024 + 0.5)
    if p ~= MUSIC.sent_pitch and Sound.setSFXPitch then
        for i = 1, MUSIC.tracks do Sound.setSFXPitch(MUSIC.handles[i], p) end
        MUSIC.sent_pitch = p
    end
end

function music_stop()
    for i = 1, MUSIC.tracks do
        if MUSIC.handles[i] then Sound.stopSFX(MUSIC.handles[i]) end
    end
    for i = 1, MUSIC.tracks do Sound.unloadSFX(i - 1) end
    Sound.unloadBank()
end
