# Music soundbank

`soundbanks/soundbank.bin` holds Balatro's five music layers as SFX 0-4:

| SFX | Track  | Plays when (same rules as the PC game)              |
|-----|--------|-----------------------------------------------------|
| 0   | music1 | default (blinds, menus)                             |
| 1   | music2 | Arcana, Spectral, Standard or Buffoon pack is open  |
| 2   | music3 | Celestial pack is open                              |
| 3   | music4 | in the shop                                         |
| 4   | music5 | a Boss Blind is active (until it is defeated)       |

As on PC, all five play at the same time, always in sync, and `src/music.lua`
only fades their volumes (rate dt*3) so the song shifts smoothly. On Game Over
the whole mix slows down to half speed.

How the bank was made (`tools/audio/build_music.py`):
- the same 22.4 s section (one musical phrase) is cut from every track, so the
  layers line up, with a 40 ms crossfade on the loop seam;
- each one is marked as a looping sample, so the DS hardware loops it with no
  gap and no restarts from Lua;
- Balatro plays its music at 0.7 speed, so the audio is stored at 11703 Hz and
  played back at 8192 Hz: you hear 32 s of music per loop, at the PC pitch;
- 8-bit mono, 1.3 MB in total. (V5.4-V5.12 used a 64 s loop at 2.6 MB, which
  left the DS too little RAM for the full game and made art disappear.)

## Rebuilding

You need Python 3 with numpy, ffmpeg, and the five `musicN.ogg` files from your
own copy of Balatro (they are in `resources/sounds/` inside `Balatro.exe`, which
opens as a zip):

```bash
python3 tools/audio/build_music.py <folder with music1.ogg..music5.ogg> .
```

The script writes the bank directly (`tools/audio/msl.py` writes the same format
`mmutil -d` produces), so devkitPro is not needed.
