"""Deck card backs for the Balatro DS port (original pixel art, styled after
each deck's back in the PC game). Two sizes per deck:
  sprites/gen/back_<key>.png    24x32  (playing cards, deck pile, deck select)
  sprites/gen/back_<key>_s.png  19x28  (face-down jokers / consumables)

Usage: python3 tools/art/backs.py <project dir> [preview.png]
"""
import math, os, sys, random
from PIL import Image

RIM = (232, 236, 242)


def blank(w, h, col):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for y in range(h):
        for x in range(w):
            px[x, y] = col + (255,)
    return im, px


def finish(im, rim=RIM, inner=None):
    """card silhouette: 1px light rim with cut corners like the port's cards"""
    w, h = im.size
    px = im.load()
    for y in range(h):
        for x in range(w):
            if x in (0, w - 1) or y in (0, h - 1):
                px[x, y] = rim + (255,)
    for (x, y) in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        px[x, y] = (0, 0, 0, 0)
    if inner:
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if x in (1, w - 2) or y in (1, h - 2):
                    px[x, y] = inner + (255,)
    return im


def mirror4(px, w, h, fn):
    """call fn(x, y) for the top-left quarter; mirror results to all quarters"""
    hw, hh = (w + 1) // 2, (h + 1) // 2
    for y in range(hh):
        for x in range(hw):
            c = fn(x, y, hw, hh)
            if c is None:
                continue
            for (xx, yy) in ((x, y), (w - 1 - x, y), (x, h - 1 - y), (w - 1 - x, h - 1 - y)):
                px[xx, yy] = c + (255,)


def ornate(w, h, base, line, worn=False):
    """the classic deck back: solid colour, light frame, mirrored lattice +
    medallion, drawn procedurally"""
    im, px = blank(w, h, base)
    L = line

    def fn(x, y, hw, hh):
        # frame: inset line 2px in, dotted border row inside it
        if x == 2 or y == 2:
            return L
        if (x == 4 or y == 4) and (x + y) % 2 == 0 and x >= 4 and y >= 4:
            return L
        if x < 6 or y < 6:
            return None
        # lattice of diamonds, centred on the card's middle
        cx, cy = hw - 1 - x, hh - 1 - y
        d = abs(cx) + abs(cy)
        if d % 4 == 0:
            return L
        if (cx % 4 == 2) and (cy % 4 == 0):
            return L
        return None

    mirror4(px, w, h, fn)
    # centre medallion
    cx, cy = (w - 1) / 2, (h - 1) / 2
    for y in range(h):
        for x in range(w):
            r = math.hypot((x - cx) * 1.0, (y - cy) * 0.8)
            if 2.2 < r < 3.4:
                px[x, y] = L + (255,)
            elif r <= 2.2:
                px[x, y] = base + (255,)
    px[int(cx), int(cy)] = L + (255,)
    px[int(math.ceil(cx)), int(math.ceil(cy))] = L + (255,)
    if worn:
        rnd = random.Random(9)
        stain = (214, 170, 128)
        for _ in range(w * h // 9):
            x, y = rnd.randrange(w), rnd.randrange(h)
            edge = min(x, y, w - 1 - x, h - 1 - y)
            if edge < 3 or rnd.random() < 0.15:
                px[x, y] = stain + (255,)
        return finish(im, rim=(244, 226, 196))
    return finish(im)


def noise_field(w, h, seed, scale=1.0):
    rnd = random.Random(seed)
    waves = [(rnd.uniform(0.15, 0.5) * scale, rnd.uniform(0.15, 0.5) * scale,
              rnd.uniform(0, 6.28), rnd.uniform(0.6, 1.0)) for _ in range(5)]

    def f(x, y):
        v = 0
        for a, b, p, amp in waves:
            v += amp * math.sin(a * x + b * y + p + 0.8 * math.sin(0.3 * y - 0.2 * x + p))
        return v
    return f


def bands(w, h, seed, cols, scale=1.0, step=0.9, outline=None):
    im, px = blank(w, h, cols[0])
    f = noise_field(w, h, seed, scale)
    for y in range(h):
        for x in range(w):
            v = f(x, y)
            i = int(math.floor(v / step)) % len(cols)
            px[x, y] = cols[i] + (255,)
    if outline:
        src = im.copy().load()
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if src[x, y] != src[x + 1, y] and src[x + 1, y][:3] == cols[0]:
                    px[x, y] = outline + (255,)
    return im, px


def magic(w, h):
    im, px = bands(w, h, 3, [(120, 98, 200), (176, 150, 236), (60, 66, 70), (236, 196, 100),
                             (60, 66, 70), (150, 120, 220)], scale=1.3, step=0.7)
    return finish(im)


def nebula(w, h):
    im, px = blank(w, h, (40, 72, 80))
    for y in range(h):
        for x in range(w):
            v = math.sin((x * 0.55 - y * 0.75) + 1.3 * math.sin(y * 0.35))
            if v > 0.75:
                px[x, y] = (70, 112, 112, 255)
            elif v < -0.85:
                px[x, y] = (88, 82, 130, 255)
    rnd = random.Random(5)
    for _ in range(w * h // 55):
        x, y = rnd.randrange(2, w - 2), rnd.randrange(2, h - 2)
        px[x, y] = (236, 230, 170, 255)
    x, y = w // 3, h // 4
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        px[x + dx, y + dy] = (250, 244, 200, 255)
    return finish(im)


def ghost(w, h):
    im, px = bands(w, h, 11, [(70, 92, 160), (104, 136, 214), (150, 186, 240), (240, 240, 248),
                              (214, 186, 92), (104, 136, 214)], scale=0.9, step=0.75)
    return finish(im)


def checkered(w, h):
    """argyle: rotated checkerboard of teal and red diamonds, light stitching"""
    im, px = blank(w, h, (230, 90, 80))
    ox, oy = w // 2, h // 2
    for y in range(h):
        for x in range(w):
            u, v = (x - ox) + (y - oy) + 400, (x - ox) - (y - oy) + 400
            if (u // 6 + v // 6) % 2 == 0:
                px[x, y] = (56, 104, 110, 255)
            if (u % 12 == 0 or v % 12 == 0) and (x + y) % 2 == 0:
                px[x, y] = (250, 236, 220, 255)
    return finish(im)


def zodiac(w, h):
    base, gold, white = (78, 72, 132), (236, 200, 90), (246, 244, 236)
    im, px = blank(w, h, base)
    rnd = random.Random(2)
    pts = [(rnd.randrange(2, w - 2), rnd.randrange(2, h - 2)) for _ in range(7)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(0, n + 1, 2):
            px[x0 + (x1 - x0) * i // max(n, 1), y0 + (y1 - y0) * i // max(n, 1)] = (110, 104, 170, 255)
    cx = (w - 1) / 2
    cy = h * 0.4
    for x in range(w):
        px[int(cx), 0] = gold + (255,)
    for y in range(h):
        if y % 2 == 0:
            px[int(round(cx)), y] = gold + (255,)
    for y in range(h):
        for x in range(w):
            r = math.hypot(x - cx, y - cy)
            if abs(r - w * 0.3) < 0.6:
                px[x, y] = gold + (255,)
            elif r < 1.6:
                px[x, y] = white + (255,)
    for yy in (2, h - 3, int(h * 0.72)):
        for dx in (-1, 0, 1):
            px[int(round(cx)) + dx, yy] = white + (255,)
        px[int(round(cx)), yy - 1] = white + (255,)
        px[int(round(cx)), yy + 1] = white + (255,)
    return finish(im)


def painted(w, h):
    im, px = bands(w, h, 21, [(250, 248, 240), (240, 90, 80), (250, 200, 60), (40, 150, 240),
                              (60, 66, 70), (250, 160, 200), (120, 200, 120)], scale=1.4, step=0.55)
    return finish(im)


def anaglyph(w, h):
    bg, red, blue, both = (214, 230, 248), (250, 96, 88), (16, 148, 250), (72, 84, 90)
    im, px = blank(w, h, bg)
    for y in range(h):
        for x in range(w):
            a = math.hypot(x - w * 0.25, y - h * 0.15) < w * 0.75
            b = math.hypot(x - w * 0.85, y - h * 0.85) < w * 0.65
            if a and b:
                px[x, y] = both + (255,)
            elif a:
                px[x, y] = red + (255,)
            elif b:
                px[x, y] = blue + (255,)
    return finish(im)


def plasma(w, h):
    im, px = blank(w, h, (220, 160, 180))
    f = noise_field(w, h, 31, 1.6)
    for y in range(h):
        for x in range(w):
            t = y / (h - 1)
            base = (int(226 - 50 * t), int(160 - 10 * t), int(176 + 30 * t))
            v = f(x, y)
            if abs(v) < 0.22:
                base = (int(base[0] * 0.72), int(base[1] * 0.68), int(base[2] * 0.8))
            elif v > 1.6:
                base = tuple(min(255, c + 20) for c in base)
            px[x, y] = base + (255,)
    return finish(im)


def erratic(w, h):
    bg = (60, 74, 84)
    cols = [(250, 160, 50), (60, 150, 240), (240, 90, 80), (250, 200, 70)]
    im, px = blank(w, h, bg)
    rnd = random.Random(4)
    for gy in range(3, h - 2, 4):
        for gx in range(3, w - 2, 4):
            c = rnd.choice(cols) + (255,)
            kind = rnd.randrange(3)
            if kind == 0:      # +
                for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                    px[gx + dx, gy + dy] = c
            elif kind == 1:    # x
                for dx, dy in ((0, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                    px[gx + dx, gy + dy] = c
            else:              # small square
                for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                    px[gx + dx - 1, gy + dy - 1] = c
    return finish(im)


def challenge(w, h):
    base, wall = (196, 76, 120), (246, 222, 232)
    im, px = blank(w, h, base)
    # maze on a 2px grid (recursive backtracker), walls = light
    cw, ch = (w - 3) // 2, (h - 3) // 2
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            px[x, y] = wall + (255,)
    rnd = random.Random(7)
    seen = set()
    stack = [(0, 0)]
    seen.add((0, 0))

    def open_cell(cx, cy):
        px[2 + cx * 2, 2 + cy * 2] = base + (255,)
    open_cell(0, 0)
    while stack:
        cx, cy = stack[-1]
        nb = [(cx + dx, cy + dy, dx, dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
              if 0 <= cx + dx < cw and 0 <= cy + dy < ch and (cx + dx, cy + dy) not in seen]
        if not nb:
            stack.pop()
            continue
        nx, ny, dx, dy = rnd.choice(nb)
        px[2 + cx * 2 + dx, 2 + cy * 2 + dy] = base + (255,)
        open_cell(nx, ny)
        seen.add((nx, ny))
        stack.append((nx, ny))
    return finish(im)


DECKS = {
    'b_red': lambda w, h: ornate(w, h, (232, 86, 76), (255, 236, 230)),
    'b_blue': lambda w, h: ornate(w, h, (20, 146, 236), (226, 244, 255)),
    'b_yellow': lambda w, h: ornate(w, h, (244, 166, 30), (255, 246, 214)),
    'b_green': lambda w, h: ornate(w, h, (78, 150, 120), (226, 246, 236)),
    'b_black': lambda w, h: ornate(w, h, (66, 76, 80), (226, 230, 232)),
    'b_magic': magic,
    'b_nebula': nebula,
    'b_ghost': ghost,
    'b_abandoned': lambda w, h: ornate(w, h, (230, 196, 160), (252, 240, 222), worn=True),
    'b_checkered': checkered,
    'b_zodiac': zodiac,
    'b_painted': painted,
    'b_anaglyph': anaglyph,
    'b_plasma': plasma,
    'b_erratic': erratic,
    'b_challenge': challenge,
}

if __name__ == '__main__':
    proj = sys.argv[1]
    out = os.path.join(proj, 'sprites', 'gen')
    os.makedirs(out, exist_ok=True)
    made = []
    for key, fn in DECKS.items():
        big, small = fn(24, 32), fn(19, 28)
        big.save(os.path.join(out, 'back_%s.png' % key))
        small.save(os.path.join(out, 'back_%s_s.png' % key))
        made.append((key, big, small))
    if len(sys.argv) > 2:
        S = Image.new('RGBA', (len(made) * 30 + 4, 70), (40, 90, 70, 255))
        for i, (k, b, s) in enumerate(made):
            S.paste(b, (4 + i * 30, 4), b)
            S.paste(s, (6 + i * 30, 40), s)
        S.resize((S.width * 4, S.height * 4), Image.NEAREST).save(sys.argv[2])
    print(len(made), 'deck backs')
