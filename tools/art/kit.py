# Pixel-art toolkit for the Balatro DS port sprites (original art).
# Icons are drawn on a 17x19 canvas, get an automatic dark outline,
# then are placed on the port's 19x28 card with a tinted panel + label.
import os
from PIL import Image, ImageDraw, ImageOps

CARD_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "sprites", "cards", "card.png")
CARD = Image.open(CARD_PATH).convert("RGBA")
IW, IH = 17, 19

PAL = {
    'k': (59, 52, 56), 'w': (255, 255, 255), 'm': (240, 230, 200), 'g': (196, 196, 204), 'G': (130, 130, 142),
    'd': (85, 85, 98), 'y': (250, 210, 70), 'Y': (214, 150, 36), 'o': (245, 136, 42), 'r': (232, 72, 60),
    'R': (160, 36, 44), 'p': (250, 170, 192), 'P': (220, 70, 150), 'b': (84, 152, 242), 'B': (40, 86, 186),
    'c': (160, 222, 252), 'n': (160, 102, 58), 'N': (104, 64, 40), 'e': (92, 192, 102), 'E': (44, 128, 70),
    'l': (176, 232, 96), 'v': (172, 112, 212), 'V': (100, 60, 150), 's': (250, 204, 164), 't': (56, 182, 170),
    'K': (30, 26, 30),
}
TINTS = {1: (0, 157, 255), 2: (78, 178, 99), 3: (254, 95, 85), 4: (178, 106, 187),
         'Tarot': (167, 130, 209), 'Planet': (19, 175, 206), 'Spectral': (69, 132, 250),
         'Voucher': (203, 114, 74)}

FONT = {
 'A': ["010", "101", "111", "101", "101"], 'B': ["110", "101", "110", "101", "110"], 'C': ["011", "100", "100", "100", "011"],
 'D': ["110", "101", "101", "101", "110"], 'E': ["111", "100", "110", "100", "111"], 'F': ["111", "100", "110", "100", "100"],
 'G': ["011", "100", "101", "101", "011"], 'H': ["101", "101", "111", "101", "101"], 'I': ["111", "010", "010", "010", "111"],
 'J': ["001", "001", "001", "101", "010"], 'K': ["101", "101", "110", "101", "101"], 'L': ["100", "100", "100", "100", "111"],
 'M': ["101", "111", "111", "101", "101"], 'N': ["110", "101", "101", "101", "101"], 'O': ["010", "101", "101", "101", "010"],
 'P': ["110", "101", "110", "100", "100"], 'Q': ["010", "101", "101", "110", "011"], 'R': ["110", "101", "110", "101", "101"],
 'S': ["011", "100", "010", "001", "110"], 'T': ["111", "010", "010", "010", "010"], 'U': ["101", "101", "101", "101", "111"],
 'V': ["101", "101", "101", "101", "010"], 'W': ["101", "101", "111", "111", "101"], 'X': ["101", "101", "010", "101", "101"],
 'Y': ["101", "101", "010", "010", "010"], 'Z': ["111", "001", "010", "100", "111"],
 '0': ["111", "101", "101", "101", "111"], '1': ["010", "110", "010", "010", "111"], '2': ["110", "001", "010", "100", "111"],
 '3': ["110", "001", "010", "001", "110"], '4': ["101", "101", "111", "001", "001"], '5': ["111", "100", "110", "001", "110"],
 '6': ["011", "100", "110", "101", "010"], '7': ["111", "001", "010", "010", "010"], '8': ["010", "101", "010", "101", "010"],
 '9': ["010", "101", "011", "001", "110"], '$': ["011", "110", "010", "011", "110"], '+': ["000", "010", "111", "010", "000"],
 'x': ["000", "101", "010", "101", "000"], '?': ["110", "001", "010", "000", "010"], '!': ["010", "010", "010", "000", "010"],
 '-': ["000", "000", "111", "000", "000"], '/': ["001", "001", "010", "100", "100"],
}

SUITS = {
 'h': ["r.r.r"[0:0] + ".r.r.", "rrrrr", "rrrrr", ".rrr.", "..r.."],
 'd': ["..o..", ".ooo.", "ooooo", ".ooo.", "..o.."],
 's': ["..K..", ".KKK.", "KKKKK", "KKKKK", "..K.."],
 'c': [".BBB.", "BBBBB", "BBBBB", ".BBB."[0:5], "..B.."],
}
SUITS['h'] = [".r.r.", "rrrrr", "rrrrr", ".rrr.", "..r.."]
SUITS['s'] = ["..K..", ".KKK.", "KKKKK", "..K..", ".KKK."]
SUITS['c'] = ["..B..", ".BBB.", "BBBBB", "..B..", ".BBB."]
SUIT_COL = {'h': 'r', 'd': 'o', 's': 'K', 'c': 'B'}


class Ic:
    def __init__(self, w=IW, h=IH):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def C(self, c):
        return PAL[c] + (255,)

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), self.C(c))

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0, y0, x1, y1], fill=self.C(c))

    def frame(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0, y0, x1, y1], outline=self.C(c))

    def ell(self, x0, y0, x1, y1, c):
        self.d.ellipse([x0, y0, x1, y1], fill=self.C(c))

    def disc(self, cx, cy, r, c):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6:
                    self.px(x, y, c)

    def ring(self, cx, cy, r, c):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                dd = (x - cx) ** 2 + (y - cy) ** 2
                if r * r - r * 1.2 <= dd <= r * r + r * 0.6:
                    self.px(x, y, c)

    def line(self, x0, y0, x1, y1, c):
        self.d.line([x0, y0, x1, y1], fill=self.C(c))

    def poly(self, pts, c):
        self.d.polygon(pts, fill=self.C(c))

    def art(self, x, y, rows):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != '.':
                    self.px(x + i, y + j, ch)

    def txt(self, x, y, s, c='K'):
        for i, ch in enumerate(s):
            g = FONT.get(ch)
            if not g:
                continue
            for yy, row in enumerate(g):
                for xx, v in enumerate(row):
                    if v == '1':
                        self.px(x + i * 4 + xx, y + yy, c)

    def suit(self, x, y, s):
        self.art(x, y, SUITS[s])

    def card(self, x, y, s=None, r=None, w=7, h=9, face='w'):
        self.rect(x, y, x + w - 1, y + h - 1, face)
        self.frame(x, y, x + w - 1, y + h - 1, 'k')
        if r:
            self.txt(x + 2, y + 2, r, SUIT_COL.get(s, 'K'))
        elif s:
            self.suit(x + (w - 5) // 2, y + (h - 5) // 2, s)

    def coin(self, cx, cy, r=3, c='y', dark='Y'):
        self.disc(cx, cy, r, c)
        self.ring(cx, cy, r, dark)
        if r >= 3:
            self.txt(cx - 1, cy - 2, '$', dark)

    def star(self, cx, cy, c='y'):
        self.art(cx - 2, cy - 2, ["..y..", ".yyy.", "yyyyy", ".yyy.", ".y.y."])
        if c != 'y':
            self.recolor('y', c, (cx - 2, cy - 2, cx + 2, cy + 2))

    def recolor(self, a, b, box=None):
        x0, y0, x1, y1 = box or (0, 0, self.w - 1, self.h - 1)
        A, Bc = self.C(a), self.C(b)
        for y in range(max(0, y0), min(self.h, y1 + 1)):
            for x in range(max(0, x0), min(self.w, x1 + 1)):
                if self.img.getpixel((x, y)) == A:
                    self.img.putpixel((x, y), Bc)

    def outlined(self):
        """External 1px dark outline (4-neighbourhood) like the port's sprites."""
        src = self.img.copy()
        out = src.copy()
        k = self.C('k')
        for y in range(self.h):
            for x in range(self.w):
                if src.getpixel((x, y))[3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < self.w and 0 <= yy < self.h and src.getpixel((xx, yy))[3] > 0 and src.getpixel((xx, yy)) != k:
                            out.putpixel((x, y), k)
                            break
        return out


def label(img, text, y=21):
    text = text[:5]
    w = len(text) * 4 - 1
    x0 = (19 - w) // 2
    for i, ch in enumerate(text):
        g = FONT.get(ch)
        if not g:
            continue
        for yy, row in enumerate(g):
            for xx, v in enumerate(row):
                if v == "1":
                    img.putpixel((x0 + i * 4 + xx, y + yy), PAL['k'] + (255,))


def compose(icon_img, code, tint, outline=True, panel=True):
    card = CARD.copy()
    if panel and tint:
        soft = tuple(int(c * 0.45 + 255 * 0.55) for c in tint)
        ImageDraw.Draw(card).rectangle([2, 2, 16, 19], fill=soft + (255,))
    card.alpha_composite(icon_img, (1, 1))
    label(card, code)
    return card


def negative(img):
    r, g, b, a = img.split()
    inv = ImageOps.invert(Image.merge("RGB", (r, g, b)))
    inv.putalpha(a)
    return inv


def fx_pattern(ed, w, h):
    p = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = None
            if ed == "foil" and (x + y) % 6 in (0, 1):
                c = (140, 200, 255)
            if ed == "holo" and y % 3 == 0:
                c = (255, 110, 170)
            if ed == "polychrome":
                c = [(255, 110, 110), (255, 230, 90), (110, 240, 140), (120, 150, 255)][((x + y) // 4) % 4]
            if c:
                p.putpixel((x, y), c + (255,))
    return p
