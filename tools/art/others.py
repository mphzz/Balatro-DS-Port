from kit import Ic, TINTS
import math
REG = {}   # key -> (code, func, tint_key)
def R(key, code, tint):
    def deco(f):
        REG[key] = (code, f, tint)
        return f
    return deco

# ===================== TAROTS (purple) =====================
def tarot_frame(c):
    c.rect(2, 0, 14, 18, 'm'); c.frame(3, 1, 13, 17, 'v')

T = "Tarot"
@R("c_fool", "0", T)
def _(c):
    tarot_frame(c); c.line(8, 9, 8, 15, 'E'); c.disc(8, 7, 2, 'w'); c.disc(8, 7, 0, 'y'); c.px(8, 7, 'y')
    c.ring(8, 7, 3, 'p')
@R("c_magician", "I", T)
def _(c):
    tarot_frame(c); c.line(5, 15, 10, 6, 'K'); c.star(11, 5, 'y'); c.px(6, 14, 'w')
@R("c_high_priestess", "II", T)
def _(c):
    tarot_frame(c); c.disc(8, 9, 4, 'b'); c.disc(10, 8, 3, 'm'); c.px(5, 4, 'y'); c.px(11, 14, 'y')
@R("c_empress", "III", T)
def _(c):
    tarot_frame(c); c.ring(8, 6, 3, 'r'); c.line(8, 9, 8, 15, 'r'); c.line(6, 12, 10, 12, 'r')
@R("c_emperor", "IV", T)
def _(c):
    tarot_frame(c); c.poly([(4, 12), (4, 6), (6, 8), (8, 4), (10, 8), (12, 6), (12, 12)], 'y'); c.rect(4, 12, 12, 14, 'Y')
@R("c_heirophant", "V", T)
def _(c):
    tarot_frame(c); c.line(4, 15, 12, 5, 'Y'); c.line(12, 15, 4, 5, 'Y'); c.ring(4, 5, 1, 'Y'); c.ring(12, 5, 1, 'Y')
    c.rect(6, 8, 10, 11, 'b')
@R("c_lovers", "VI", T)
def _(c):
    tarot_frame(c); c.art(4, 5, [".rr.rr.", "rrrrrrr", "rrrrrrr", ".rrrrr.", "..rrr..", "...r..."]); c.px(5, 6, 'w')
    c.line(5, 14, 11, 14, 'v')
@R("c_chariot", "VII", T)
def _(c):
    tarot_frame(c); c.ring(8, 9, 5, 'G'); c.line(8, 4, 8, 14, 'G'); c.line(3, 9, 13, 9, 'G'); c.disc(8, 9, 1, 'd')
@R("c_justice", "VIII", T)
def _(c):
    tarot_frame(c); c.line(8, 3, 8, 15, 'Y'); c.line(4, 6, 12, 6, 'Y')
    c.poly([(3, 10), (5, 7), (7, 10)], 'c'); c.poly([(9, 10), (11, 7), (13, 10)], 'c'); c.rect(6, 15, 10, 15, 'Y')
@R("c_hermit", "IX", T)
def _(c):
    tarot_frame(c); c.rect(6, 6, 10, 13, 'y'); c.frame(6, 6, 10, 13, 'd'); c.line(8, 3, 8, 6, 'd'); c.px(8, 9, 'o')
    c.txt(7, 14, "", 'k')
@R("c_wheel_of_fortune", "X", T)
def _(c):
    tarot_frame(c); c.disc(8, 9, 5, 'o'); c.ring(8, 9, 5, 'Y')
    for a in range(0, 360, 45):
        c.line(8, 9, 8 + int(round(4 * math.cos(math.radians(a)))), 9 + int(round(4 * math.sin(math.radians(a)))), 'Y')
@R("c_strength", "XI", T)
def _(c):
    tarot_frame(c); c.rect(4, 8, 12, 10, 'd'); c.rect(3, 6, 5, 12, 'K'); c.rect(11, 6, 13, 12, 'K'); c.txt(7, 12, "+", 'r')
@R("c_hanged_man", "XII", T)
def _(c):
    tarot_frame(c); c.line(4, 3, 12, 3, 'N'); c.line(8, 3, 8, 6, 'N')
    c.card(5, 7, None, None, 7, 9); c.line(6, 9, 10, 13, 'r'); c.line(10, 9, 6, 13, 'r')
@R("c_death", "XIII", T)
def _(c):
    tarot_frame(c); c.line(10, 3, 6, 16, 'N'); c.poly([(10, 3), (4, 4), (6, 6), (9, 5)], 'g')
@R("c_temperance", "XIV", T)
def _(c):
    tarot_frame(c); c.rect(4, 4, 7, 8, 'y'); c.rect(9, 10, 12, 14, 'y'); c.line(7, 6, 10, 11, 'b'); c.line(8, 6, 11, 11, 'c')
@R("c_devil", "XV", T)
def _(c):
    tarot_frame(c); c.poly([(4, 8), (4, 3), (6, 6)], 'R'); c.poly([(12, 8), (12, 3), (10, 6)], 'R')
    c.disc(8, 11, 3, 'y'); c.ring(8, 11, 3, 'Y'); c.px(8, 11, 'Y')
@R("c_tower", "XVI", T)
def _(c):
    tarot_frame(c); c.rect(6, 6, 10, 16, 'G'); c.rect(5, 4, 11, 6, 'g'); c.px(8, 9, 'K'); c.px(8, 12, 'K')
    c.line(11, 2, 9, 5, 'y'); c.line(9, 5, 11, 6, 'y')
@R("c_star", "XVII", T)
def _(c):
    tarot_frame(c); c.star(8, 7, 'y'); c.art(6, 11, ["..o..", ".ooo.", "ooooo", ".ooo.", "..o.."])
@R("c_moon", "XVIII", T)
def _(c):
    tarot_frame(c); c.disc(7, 6, 3, 'y'); c.disc(9, 5, 3, 'm'); c.art(6, 11, ["..B..", ".BBB.", "BBBBB", "..B..", ".BBB."])
@R("c_sun", "XIX", T)
def _(c):
    tarot_frame(c); c.disc(8, 6, 2, 'y'); c.ring(8, 6, 4, 'o'); c.art(6, 11, [".r.r.", "rrrrr", "rrrrr", ".rrr.", "..r.."])
@R("c_judgement", "XX", T)
def _(c):
    tarot_frame(c); c.poly([(4, 9), (10, 6), (12, 3), (12, 13), (10, 10)], 'y'); c.rect(4, 8, 6, 10, 'Y')
    c.line(6, 14, 10, 14, 'b')
@R("c_world", "XXI", T)
def _(c):
    tarot_frame(c); c.disc(8, 7, 4, 'b'); c.rect(6, 5, 8, 7, 'e'); c.rect(9, 8, 10, 9, 'e')
    c.art(6, 12, ["..K..", ".KKK.", "KKKKK", "..K..", ".KKK."])

# ===================== PLANETS (cyan) =====================
P_ = "Planet"
def planet(c, r, col, dark, cx=8, cy=9):
    c.disc(cx, cy, r, col)
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6 and (x - cx + 0.6 * r) ** 2 + (y - cy + 0.6 * r) ** 2 > (r * 1.25) ** 2:
                c.px(x, y, dark)
def stars(c):
    for x, y in ((1, 2), (15, 1), (14, 16), (2, 15)):
        c.px(x, y, 'w')
@R("c_pluto", "PLU", P_)
def _(c):
    stars(c); planet(c, 4, 'm', 'n'); c.art(7, 9, [".w.w.", "wwwww", ".www.", "..w.."][0:3])
@R("c_mercury", "MER", P_)
def _(c):
    stars(c); planet(c, 5, 'g', 'G'); c.px(6, 7, 'G'); c.px(10, 11, 'G'); c.px(9, 6, 'd')
@R("c_uranus", "URA", P_)
def _(c):
    stars(c); planet(c, 6, 'c', 't'); c.line(8, 1, 8, 17, 'w')
@R("c_venus", "VEN", P_)
def _(c):
    stars(c); planet(c, 6, 'y', 'o'); c.line(3, 7, 12, 6, 'm'); c.line(4, 11, 13, 12, 'm')
@R("c_saturn", "SAT", P_)
def _(c):
    stars(c); planet(c, 5, 'y', 'Y'); c.line(0, 12, 16, 6, 'm'); c.line(0, 13, 16, 7, 'n')
@R("c_jupiter", "JUP", P_)
def _(c):
    stars(c); planet(c, 7, 'o', 'n')
    for y in (5, 8, 12):
        c.line(2, y, 14, y, 'm')
    c.ell(9, 9, 12, 11, 'R')
@R("c_earth", "EAR", P_)
def _(c):
    stars(c); planet(c, 6, 'b', 'B'); c.poly([(4, 6), (8, 4), (9, 8), (6, 11)], 'e'); c.poly([(10, 10), (13, 9), (12, 13)], 'e')
@R("c_mars", "MAR", P_)
def _(c):
    stars(c); planet(c, 5, 'r', 'R'); c.px(6, 7, 'o'); c.px(10, 10, 'o'); c.px(8, 12, 'R')
@R("c_neptune", "NEP", P_)
def _(c):
    stars(c); planet(c, 6, 'B', 'V'); c.line(3, 8, 13, 8, 'b'); c.ell(9, 10, 11, 11, 'K')
@R("c_planet_x", "PLX", P_)
def _(c):
    stars(c); c.ring(8, 9, 7, 'P'); planet(c, 5, 'v', 'V'); c.txt(7, 7, "x", 'w')
@R("c_ceres", "CER", P_)
def _(c):
    stars(c); planet(c, 4, 'G', 'd'); c.px(7, 8, 'd'); c.px(9, 10, 'g'); c.disc(13, 4, 1, 'g')
@R("c_eris", "ERI", P_)
def _(c):
    stars(c); planet(c, 4, 'w', 'g'); c.disc(13, 13, 1, 'G')

# ===================== SPECTRAL (blue) =====================
S = "Spectral"
def sframe(c):
    c.rect(2, 0, 14, 18, 'B'); c.frame(3, 1, 13, 17, 'c')
@R("c_familiar", "FML", S)
def _(c):
    sframe(c); c.card(4, 5, None, "J", 7, 9); c.card(6, 7, None, "K", 7, 9); c.art(10, 2, [".w.", "www", ".w."])
@R("c_grim", "GRM", S)
def _(c):
    sframe(c); c.card(5, 5, None, "A", 7, 9); c.line(11, 3, 9, 15, 'g'); c.poly([(11, 3), (6, 3), (8, 5)], 'g')
@R("c_incantation", "INC", S)
def _(c):
    sframe(c); c.card(4, 6, None, "7", 7, 9); c.card(7, 8, None, "3", 7, 9); c.art(9, 2, [".c.", "cwc", ".c."])
@R("c_talisman", "TAL", S)
def _(c):
    sframe(c); c.disc(8, 9, 4, 'y'); c.ring(8, 9, 4, 'Y'); c.star(8, 9, 'Y')
@R("c_aura", "AUR", S)
def _(c):
    sframe(c); c.ring(8, 9, 5, 'c'); c.card(5, 5, None, None, 7, 9)
    c.px(8, 9, 'P'); c.px(7, 8, 'y'); c.px(9, 10, 'e')
@R("c_wraith", "WRT", S)
def _(c):
    sframe(c); c.ell(4, 3, 12, 12, 'w'); c.poly([(4, 8), (12, 8), (12, 16), (10, 14), (8, 16), (6, 14), (4, 16)], 'w')
    c.px(6, 7, 'K'); c.px(10, 7, 'K')
@R("c_sigil", "SIG", S)
def _(c):
    sframe(c); c.ring(8, 9, 5, 'c'); c.px(8, 4, 'r'); c.px(13, 9, 'o'); c.px(8, 14, 'w'); c.px(3, 9, 'b')
    c.disc(8, 9, 1, 'w')
@R("c_ouija", "OUI", S)
def _(c):
    sframe(c); c.poly([(8, 3), (13, 13), (3, 13)], 'm'); c.ring(8, 10, 2, 'N'); c.px(8, 10, 'c')
@R("c_ectoplasm", "ECT", S)
def _(c):
    sframe(c)
    c.art(4, 3, ["..lll....", ".lllll.l.", "lllllllll", "lllllllll", ".lllllll.", "..llllll.", "..l.ll.l.", "..l..l...", "..l..l...", ".....l..."])
    c.px(6, 5, 'w'); c.px(7, 5, 'w'); c.px(10, 7, 'E'); c.px(5, 8, 'E')
@R("c_immolate", "IMM", S)
def _(c):
    sframe(c); c.poly([(8, 2), (12, 9), (11, 14), (5, 14), (4, 9)], 'r'); c.poly([(8, 7), (10, 11), (9, 14), (7, 14), (6, 11)], 'y')
@R("c_ankh", "ANK", S)
def _(c):
    sframe(c); c.ring(8, 6, 2, 'y'); c.rect(7, 8, 9, 16, 'y'); c.rect(4, 9, 12, 10, 'y')
@R("c_deja_vu", "DEJ", S)
def _(c):
    sframe(c); c.disc(7, 8, 3, 'R'); c.disc(9, 10, 3, 'r'); c.px(9, 10, 'p')
@R("c_hex", "HEX", S)
def _(c):
    sframe(c); c.poly([(8, 3), (13, 12), (3, 12)], 'P'); c.poly([(8, 15), (3, 6), (13, 6)], 'v')
@R("c_trance", "TRN", S)
def _(c):
    sframe(c); c.ring(8, 9, 4, 'b'); c.ring(8, 9, 2, 'c'); c.px(8, 9, 'w')
@R("c_medium", "MED", S)
def _(c):
    sframe(c); c.disc(8, 8, 4, 'v'); c.ring(8, 8, 4, 'V'); c.rect(5, 13, 11, 15, 'N'); c.px(7, 6, 'w')
@R("c_cryptid", "CRY", S)
def _(c):
    sframe(c); c.ell(5, 6, 11, 15, 'N')
    for x in (5, 7, 9, 11):
        c.disc(x, 4, 1, 'N')
@R("c_soul", "SOL", S)
def _(c):
    sframe(c); c.poly([(8, 2), (12, 7), (8, 16), (4, 7)], 'c'); c.poly([(8, 2), (10, 7), (8, 12), (6, 7)], 'w')
    c.px(3, 3, 'y'); c.px(13, 4, 'y'); c.px(12, 14, 'y')
@R("c_black_hole", "BHL", S)
def _(c):
    sframe(c); c.ring(8, 9, 5, 'v'); c.ring(8, 9, 4, 'P'); c.disc(8, 9, 3, 'K')

# ===================== VOUCHERS (orange-brown) =====================
V = "Voucher"
def vticket(c):
    c.rect(0, 2, 16, 16, 'm'); c.frame(1, 3, 15, 15, 'Y')
def badge(c):
    c.star(14, 2, 'y')
def icon_overstock(c):
    c.rect(3, 6, 13, 13, 'n'); c.line(3, 9, 13, 9, 'N'); c.rect(5, 4, 7, 6, 'r'); c.rect(9, 4, 11, 6, 'b')
def icon_clearance(c):
    c.poly([(3, 9), (7, 5), (13, 5), (13, 13), (7, 13)], 'r'); c.px(6, 9, 'w'); c.txt(8, 7, "%", 'w')
    c.txt(8, 7, "-", 'w')
def icon_hone(c):
    c.poly([(4, 13), (11, 5), (13, 7), (6, 14)], 'G'); c.art(10, 9, [".c.", "cwc", ".c."])
def icon_reroll(c):
    c.rect(4, 5, 12, 13, 'w'); c.frame(4, 5, 12, 13, 'G'); c.px(6, 7, 'K'); c.px(10, 11, 'K'); c.px(8, 9, 'K')
def icon_ball(c):
    c.disc(8, 8, 4, 'c'); c.disc(7, 7, 1, 'w'); c.rect(5, 12, 11, 13, 'N')
def icon_telescope(c):
    c.poly([(3, 10), (11, 5), (12, 7), (4, 12)], 'b'); c.line(7, 9, 5, 14, 'N'); c.line(7, 9, 10, 14, 'N')
def icon_grabber(c):
    c.rect(5, 6, 11, 13, 's'); c.rect(4, 8, 5, 11, 's'); c.txt(7, 7, "+", 'b')
def icon_waste(c):
    c.rect(5, 6, 11, 13, 'G'); c.rect(4, 5, 12, 6, 'd'); c.line(7, 8, 7, 12, 'd'); c.line(9, 8, 9, 12, 'd')
def icon_tarot(c):
    c.rect(5, 5, 10, 13, 'v'); c.frame(5, 5, 10, 13, 'y'); c.coin(11, 11, 2)
def icon_planet(c):
    c.disc(7, 8, 3, 'b'); c.line(3, 10, 11, 6, 'y'); c.coin(11, 12, 2)
def icon_seed(c):
    c.ell(5, 11, 11, 13, 'n'); c.line(8, 7, 8, 11, 'E'); c.ell(4, 6, 8, 8, 'e'); c.ell(8, 5, 12, 7, 'e')
def icon_blank(c):
    c.frame(5, 5, 11, 13, 'G')
def icon_magic(c):
    c.rect(5, 6, 11, 12, 'K'); c.rect(3, 12, 13, 13, 'K'); c.rect(5, 10, 11, 10, 'r'); c.art(10, 3, [".y.", "yyy", ".y."])
def icon_glyph(c):
    c.poly([(8, 4), (13, 13), (3, 13)], 'y'); c.line(8, 6, 8, 12, 'Y'); c.line(6, 9, 10, 9, 'Y')
def icon_clapper(c):
    c.rect(4, 8, 12, 13, 'K'); c.poly([(4, 5), (12, 4), (12, 7), (4, 8)], 'w'); c.line(6, 5, 7, 7, 'K'); c.line(9, 5, 10, 7, 'K')
def icon_brush(c):
    c.line(5, 13, 10, 6, 'n'); c.line(6, 13, 11, 6, 'n'); c.poly([(10, 6), (12, 3), (13, 4), (11, 7)], 'P')
VOUCH = [
    ("v_overstock_norm", "OVR", icon_overstock, False), ("v_overstock_plus", "OVR+", icon_overstock, True),
    ("v_clearance_sale", "CLR", icon_clearance, False), ("v_liquidation", "LIQ", icon_clearance, True),
    ("v_hone", "HON", icon_hone, False), ("v_glow_up", "GLW", icon_hone, True),
    ("v_reroll_surplus", "RRL", icon_reroll, False), ("v_reroll_glut", "RRL+", icon_reroll, True),
    ("v_crystal_ball", "CRY", icon_ball, False), ("v_omen_globe", "OMN", icon_ball, True),
    ("v_telescope", "TEL", icon_telescope, False), ("v_observatory", "OBS", icon_telescope, True),
    ("v_grabber", "GRB", icon_grabber, False), ("v_nacho_tong", "NCH", icon_grabber, True),
    ("v_wasteful", "WST", icon_waste, False), ("v_recyclomancy", "RCY", icon_waste, True),
    ("v_tarot_merchant", "TAR", icon_tarot, False), ("v_tarot_tycoon", "TAR+", icon_tarot, True),
    ("v_planet_merchant", "PLA", icon_planet, False), ("v_planet_tycoon", "PLA+", icon_planet, True),
    ("v_seed_money", "SED", icon_seed, False), ("v_money_tree", "TRE", icon_seed, True),
    ("v_blank", "BLK", icon_blank, False), ("v_antimatter", "ANT", icon_blank, True),
    ("v_magic_trick", "MGC", icon_magic, False), ("v_illusion", "ILL", icon_magic, True),
    ("v_hieroglyph", "HRG", icon_glyph, False), ("v_petroglyph", "PTG", icon_glyph, True),
    ("v_directors_cut", "DIR", icon_clapper, False), ("v_retcon", "RTC", icon_clapper, True),
    ("v_paint_brush", "PNT", icon_brush, False), ("v_palette", "PAL", icon_brush, True),
]
for key, code, fn, up in VOUCH:
    def make(fn=fn, up=up, key=key):
        def f(c):
            vticket(c); fn(c)
            if key == "v_antimatter":
                c.rect(5, 5, 11, 13, 'K'); c.ring(8, 9, 2, 'v')
            if up:
                badge(c)
        return f
    REG[key] = (code, make(), V)

# ===================== BOOSTER PACKS =====================
PACK_COL = {"arcana": ('v', 'V'), "celestial": ('t', 'B'), "spectral": ('B', 'V'),
            "standard": ('g', 'G'), "buffoon": ('r', 'R')}
PACK_CODE = {"arcana": "ARC", "celestial": "CEL", "spectral": "SPE", "standard": "STD", "buffoon": "BUF"}
def pack_icon(c, kind, size):
    a, b = PACK_COL[kind]
    c.rect(1, 1, 15, 17, a); c.rect(1, 1, 15, 2, b); c.rect(1, 16, 15, 17, b)
    for x in range(1, 16, 2):
        c.px(x, 0, b); c.px(x, 18, b)
    if kind == "arcana":
        c.rect(5, 4, 11, 13, 'm'); c.frame(5, 4, 11, 13, 'y'); c.star(8, 8, 'y')
    elif kind == "celestial":
        c.disc(8, 8, 4, 'b'); c.line(3, 10, 13, 6, 'y'); c.px(4, 4, 'w'); c.px(12, 13, 'w')
    elif kind == "spectral":
        c.ell(5, 4, 11, 10, 'w'); c.poly([(5, 8), (11, 8), (11, 13), (9, 12), (8, 13), (6, 12), (5, 13)], 'w')
        c.px(7, 7, 'K'); c.px(9, 7, 'K')
    elif kind == "standard":
        c.card(4, 4, 'h', None, 7, 9); c.card(6, 6, 's', None, 7, 9)
    elif kind == "buffoon":
        c.rect(4, 4, 12, 13, 'w'); c.frame(4, 4, 12, 13, 'K'); c.txt(7, 6, "J", 'R'); c.star(8, 11, 'y')
    n = {"normal": 1, "jumbo": 2, "mega": 3}[size]
    for i in range(n):
        c.rect(6 + i * 2 - (n - 1), 14, 6 + i * 2 - (n - 1), 14, 'y')
for kind in PACK_COL:
    for size in ("normal", "jumbo", "mega"):
        for v in range(1, 5):
            key = "p_%s_%s_%d" % (kind, size, v)
            REG[key] = (PACK_CODE[kind] + {"normal": "", "jumbo": "J", "mega": "M"}[size],
                        (lambda kind=kind, size=size: (lambda c: pack_icon(c, kind, size)))(), None)
