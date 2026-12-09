"""Build soundbanks/soundbank.bin with Balatro's five music layers.

Usage: python3 -I tools/audio/build_music.py <dir with music1..5.ogg> <project dir>

Balatro plays all five tracks together in sync and fades between them
(engine/sound_manager.lua RESTART_MUSIC / SET_SFX). The tracks are played at
pitch 0.7, so we keep the audio at normal speed and set the sample rate in the
bank to 70% of the stored rate: the DS plays it back slowed exactly like the PC.

All five tracks are cut at the same loop points (one 22.4 s phrase, found by
chroma self-similarity; a single phrase keeps the bank at 1.3 MB so the DS
has RAM left for the game), with a short crossfade at the seam, and marked as
looping samples so the DS hardware loops them with no gap and no drift."""
import os, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import msl

SRC, PROJ = sys.argv[1], sys.argv[2]
PLAY_RATE = 8192                  # Hz the DS plays at (0.7 x stored rate)
R = round(PLAY_RATE / 0.7)        # stored rate (11703 Hz)
LOOP_START_S = 236110 / 11025     # found by chroma self-similarity (21.416 s)
LOOP_LEN_S = 246960 / 11025       # 22.400 s = one musical phrase (32 s at Balatro's 0.7 speed)
XFADE_S = 0.04

def decode(path):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(R),
                          '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)

s = int(round(LOOP_START_S * R))
L = int(round(LOOP_LEN_S * R)) & ~3     # loop length must be a multiple of 4 bytes
xf = int(XFADE_S * R)
w = np.sin(np.linspace(0, np.pi / 2, xf)) ** 2   # equal-power-ish fade in of the pre-roll

loops = []
for i in range(1, 6):
    t = decode(os.path.join(SRC, 'music%d.ogg' % i))
    seg = t[s:s + L].copy()
    # blend the tail into the audio that precedes the loop start, so the jump
    # from the last sample back to sample 0 continues the original waveform
    seg[L - xf:] = seg[L - xf:] * (1 - w) + t[s - xf:s] * w
    loops.append(seg)

peak = max(np.max(np.abs(x)) for x in loops)
gain = 0.98 / peak                 # one gain for all, keeps Balatro's relative levels
recs = []
for i, x in enumerate(loops, 1):
    q = np.clip(np.round(x * gain * 127), -128, 127).astype(np.int8)
    recs.append(msl.sample_record(q.tobytes(), PLAY_RATE, loop=True))
msl.write_bank(os.path.join(PROJ, 'soundbanks', 'soundbank.bin'), recs)
with open(os.path.join(PROJ, 'soundbanks', 'soundbank.h'), 'w') as f:
    for i in range(5):
        f.write('#define SFX_MUSIC%d\t%d\r\n' % (i + 1, i))
    f.write('#define MSL_NSONGS\t0\r\n#define MSL_NSAMPS\t5\r\n#define MSL_BANKSIZE\t5\r\n')
print('stored %d Hz, plays at %d Hz, loop %d samples = %.2f s of playback, gain %.2f' %
      (R, PLAY_RATE, L, L / PLAY_RATE, gain))
print('bank bytes', os.path.getsize(os.path.join(PROJ, 'soundbanks', 'soundbank.bin')))
