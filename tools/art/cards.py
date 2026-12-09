"""Easy-read playing card faces (24x32), one sheet per suit.

Big bold rank + suit index in the top-left, which is
the part still visible when cards overlap in hand. Number cards and Aces show
one large suit in the middle instead of small pips; J/Q/K keep the original
art with the big index laid over its corner.

Writes sprites/cards/playing_cards/cards_<s>_easy.png (same frame order as the
classic sheets: 10,2,3,...,9,J,Q,K,A) and sprites/gen/cards_<s>_easy_n.png.

Usage: python3 tools/art/cards.py <project dir> [preview.png]
"""
import os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit

ORDER = ["10", "2", "3", "4", "5", "6", "7", "8", "9", "J", "Q", "K", "A"]
W, H = 24, 32

# Bold 5x7 glyphs (2px strokes) -- readable at 1x on the DS
GLYPH = {
    "A": [".###.", "##.##", "##.##", "#####", "##.##", "##.##", "##.##"],
    "2": [".###.", "##.##", "...##", "..##.", ".##..", "##...", "#####"],
    "3": ["####.", "...##", "...##", ".###.", "...##", "...##", "####."],
    "4": ["##.##", "##.##", "##.##", "#####", "...##", "...##", "...##"],
    "5": ["#####", "##...", "####.", "...##", "...##", "##.##", ".###."],
    "6": [".###.", "##...", "##...", "####.", "##.##", "##.##", ".###."],
    "7": ["#####", "...##", "..##.", "..##.", ".##..", ".##..", ".##.."],
    "8": [".###.", "##.##", "##.##", ".###.", "##.##", "##.##", ".###."],
    "9": [".###.", "##.##", "##.##", ".####", "...##", "...##", ".###."],
    "J": ["..###", "...##", "...##", "...##", "...##", "##.##", ".###."],
    "Q": [".###.", "##.##", "##.##", "##.##", "##.##", "##.#.", ".##.#"],
    "K": ["##.##", "##.##", "####.", "###..", "####.", "##.##", "##.##"],
    "1": [".##", "###", ".##", ".##", ".##", ".##", ".##"],
    "0": [".##.", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."],
}
# "0" in "10" is narrower (4px) so "10" fits the same 8px index column
GLYPH["0b"] = [".##.", "##.#", "##.#", "##.#", "##.#", "##.#", ".##."]

SMALL_SUIT = {  # 5x5
    "h": [".#.#.", "#####", "#####", ".###.", "..#.."],
    "d": ["..#..", ".###.", "#####", ".###.", "..#.."],
    "s": ["..#..", ".###.", "#####", "#####", ".#.#."],
    "c": [".###.", ".###.", "#####", "#####", "..#.."],
}
PIP = {  # 3x3 pips for number cards
    "h": ["#.#", "###", ".#."],
    "d": [".#.", "###", ".#."],
    "s": [".#.", "###", "#.#"],
    "c": [".#.", "###", ".#."],
}
BIG = {  # 9x9 ace
    "h": [".##...##.", "####.####", "#########", "#########", ".#######.", "..#####..", "...###...", "....#....", "........."],
    "d": ["....#....", "...###...", "..#####..", ".#######.", "#########", ".#######.", "..#####..", "...###...", "....#...."],
    "s": ["....#....", "...###...", "..#####..", ".#######.", "#########", "#########", ".##.#.##.", "....#....", "...###..."],
    "c": ["...###...", "..#####..", "..#####..", ".##.#.##.", "#########", "#########", ".##.#.##.", "....#....", "...###..."],
}
# pip centres in the free area (x 9..20, y 3..28) for each count
COLS = (11, 18)
MID = 14.5
PIPS = {
    2: [(MID, 7), (MID, 24)],
    3: [(MID, 7), (MID, 15.5), (MID, 24)],
    4: [(11, 7), (18, 7), (11, 24), (18, 24)],
    5: [(11, 7), (18, 7), (MID, 15.5), (11, 24), (18, 24)],
    6: [(11, 7), (18, 7), (11, 15.5), (18, 15.5), (11, 24), (18, 24)],
    7: [(11, 7), (18, 7), (MID, 11), (11, 15.5), (18, 15.5), (11, 24), (18, 24)],
    8: [(11, 7), (18, 7), (MID, 11), (11, 15.5), (18, 15.5), (MID, 20), (11, 24), (18, 24)],
    9: [(11, 6), (18, 6), (11, 11.5), (18, 11.5), (MID, 15.5), (11, 19.5), (18, 19.5), (11, 25), (18, 25)],
    10: [(11, 6), (18, 6), (MID, 9), (11, 12.5), (18, 12.5), (11, 18.5), (18, 18.5), (MID, 22), (11, 25), (18, 25)],
}


def stamp(px, pat, x0, y0, col, flip=False):
    h = len(pat)
    w = len(pat[0])
    for j, row in enumerate(pat):
        for i, ch in enumerate(row):
            if ch == "#":
                if flip:
                    px[x0 + w - 1 - i, y0 + h - 1 - j] = col
                else:
                    px[x0 + i, y0 + j] = col


def suit_colour(sheet):
    """the most common saturated colour on the sheet = the suit ink"""
    counts = {}
    for p in sheet.get_flattened_data() if hasattr(sheet, 'get_flattened_data') else sheet.getdata():
        if p[3] and max(p[:3]) - min(p[:3]) > 40 or (p[3] and max(p[:3]) < 110):
            counts[p[:3]] = counts.get(p[:3], 0) + 1
    return max(counts, key=counts.get) + (255,)


def index_patterns(rank):
    if rank == "10":
        g1, g0 = GLYPH["1"], GLYPH["0b"]
        return [a + "." + b for a, b in zip(g1, g0)]  # 8 wide, 1px gap between 1 and 0
    return GLYPH[rank]


def draw_index(px, rank, suit, ink, paper, clear=False):
    pat = index_patterns(rank)
    w = len(pat[0])
    # top-left: rank at (2,2), suit under it at (2,10)
    if clear:
        for y in range(1, 16):
            for x in range(1, 9):
                px[x, y] = paper
    stamp(px, pat, 2, 2, ink)
    stamp(px, SMALL_SUIT[suit], 2, 10, ink)
    # no upside-down copy: hand cards are never shown rotated, and the free
    # space goes to the big centre suit instead


# (V5.6 fixed the classic files: cards_s.png used to hold the Clubs art)
ART_FILE = {"h": "h", "d": "d", "s": "s", "c": "c"}


def make_sheet(proj, suit):
    src = Image.open(os.path.join(proj, "sprites/cards/playing_cards/cards_%s.png" % ART_FILE[suit])).convert("RGBA")
    ink = suit_colour(src)
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for f, rank in enumerate(ORDER):
        cell = src.crop((f * W, 0, f * W + W, H))
        px = cell.load()
        # paper = the most common light colour inside the card
        cnt = {}
        for y in range(2, H - 2):
            for x in range(2, W - 2):
                p = px[x, y]
                if p[3] and min(p[:3]) > 200:
                    cnt[p] = cnt.get(p, 0) + 1
        paper = max(cnt, key=cnt.get)
        if rank in ("J", "Q", "K"):
            draw_index(px, rank, suit, ink, paper, clear=True)
        else:
            # blank the face inside the border, keep the border
            for y in range(2, H - 2):
                for x in range(2, W - 2):
                    px[x, y] = paper
            # one big suit in the middle: with the rank this large, counting
            # pips isn't needed and the card reads at a glance
            stamp(px, BIG[suit], 11, 14, ink)
            draw_index(px, rank, suit, ink, paper)
        out.paste(cell, (f * W, 0))
    return out


if __name__ == "__main__":
    proj = sys.argv[1]
    sheets = {}
    for s in "hdsc":
        sh = make_sheet(proj, s)
        sh.save(os.path.join(proj, "sprites/cards/playing_cards/cards_%s_easy.png" % s), optimize=True)
        kit.negative(sh).save(os.path.join(proj, "sprites/gen/cards_%s_easy_n.png" % s), optimize=True)
        sheets[s] = sh
    if len(sys.argv) > 2:
        S = Image.new("RGBA", (13 * 26, 8 * 34), (38, 84, 66, 255))
        for r, s in enumerate("hdsc"):
            old = Image.open(os.path.join(proj, "sprites/cards/playing_cards/cards_%s.png" % ART_FILE[s])).convert("RGBA")
            for i in range(13):
                c = old.crop((i * W, 0, i * W + W, H)); S.paste(c, (i * 26 + 1, r * 34 + 1), c)
                c = sheets[s].crop((i * W, 0, i * W + W, H)); S.paste(c, (i * 26 + 1, (r + 4) * 34 + 1), c)
        S.resize((S.width * 3, S.height * 3), Image.NEAREST).save(sys.argv[2])
    print("easy-read sheets written")
