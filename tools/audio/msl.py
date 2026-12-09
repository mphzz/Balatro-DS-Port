"""Minimal Maxmod soundbank (.bin) reader/writer for 8-bit DS samples.

Mirrors what mmutil writes for WAV files on the NDS target
(msl.c MSL_Export / mas.c Write_SampleData / samplefix.c FixSample_NDS),
so the game can load it with Sound.loadBank()."""
import struct

HDR = 16  # SAMPLE_HEADER_SIZE on NDS


def read_bank(path):
    d = open(path, 'rb').read()
    ns, nsong = struct.unpack_from('<HH', d, 0)
    assert d[4:12] == b'*maxmod*', 'not a maxmod bank'
    out = []
    for i in range(ns):
        p = struct.unpack_from('<I', d, 12 + 4 * i)[0]
        size, typ, ver, flag, smash = struct.unpack_from('<IBBBB', d, p)
        lstart, llen, fmt, rep, freq, _ = struct.unpack_from('<IIBBHI', d, p + 8)
        n = size - HDR - 4
        data = d[p + 8 + 16 - 4 + 4: p + 8 + 16 - 4 + 4 + n]
        out.append(dict(size=size, typ=typ, ver=ver, flag=flag, smash=smash,
                        lstart=lstart, llen=llen, fmt=fmt, rep=rep, freq=freq,
                        data=data, pad=d[p + 8 + 16 + n: p + 8 + 16 + n + 4], off=p))
    return nsong, out


def sample_record(signed8, rate, loop=True):
    """signed8: bytes of signed 8-bit PCM. Loop = whole sample (start 0)."""
    n = len(signed8)
    if n & 3:
        signed8 = signed8 + bytes(4 - (n & 3))
        n = len(signed8)
    body = struct.pack('<IIBBHI', 0 if loop else 0, n // 4, 0, 1 if loop else 2,
                       (rate * 1024 + 16384) // 32768, 0)
    pad = signed8[:4] if loop else bytes(4)
    return struct.pack('<IBBBB', n + HDR + 4, 2, 0x18, 1, 0xBA) + body + signed8 + pad


def write_bank(path, records):
    head = struct.pack('<HH', len(records), 0) + b'*maxmod*'
    table_end = len(head) + 4 * len(records)
    offs, blob, pos = [], b'', table_end
    for r in records:
        padn = (-pos) & 3
        blob += bytes(padn); pos += padn
        offs.append(pos)
        blob += r; pos += len(r)
    with open(path, 'wb') as f:
        f.write(head + b''.join(struct.pack('<I', o) for o in offs) + blob)
