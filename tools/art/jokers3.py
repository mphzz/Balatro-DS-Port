from kit import Ic
REG = {}
def J(key, code):
    def deco(f):
        REG[key] = (code, f)
        return f
    return deco

def fan(c, n, suit, rank=None):
    xs = {2: [3, 8], 3: [1, 5, 9], 4: [0, 3, 6, 9], 5: [0, 2, 4, 6, 8]}[n]
    for i, x in enumerate(xs):
        c.card(x, 2 + (i % 2) * 2, suit, rank, 7, 11)

@J("j_ticket", "TKT")
def _(c):
    c.poly([(0, 5), (16, 3), (16, 14), (0, 16)], 'y')
    c.disc(0, 10, 2, 'w'); c.disc(16, 9, 2, 'w')
    c.recolor('w', 'y'); c.img.putpixel((0, 10), (0, 0, 0, 0)); c.img.putpixel((16, 9), (0, 0, 0, 0))
    c.line(4, 6, 4, 14, 'Y'); c.txt(7, 7, "$", 'Y')

@J("j_mr_bones", "BON")
def _(c):
    c.line(4, 14, 12, 4, 'w'); c.line(5, 14, 13, 4, 'w'); c.line(4, 13, 12, 3, 'w')
    for (x, y) in ((3, 14), (4, 16), (12, 2), (14, 4)):
        c.disc(x, y, 2, 'w')
    c.line(5, 13, 11, 5, 'g')

@J("j_acrobat", "ACR")
def _(c):
    c.line(3, 0, 5, 12, 'n'); c.line(13, 0, 11, 12, 'n')
    c.rect(4, 12, 12, 13, 'r')
    c.rect(1, 15, 15, 17, 'b'); c.star(8, 7, 'y')

@J("j_sock_and_buskin", "SOK")
def _(c):
    c.ell(0, 1, 9, 12, 'y'); c.ell(7, 6, 16, 17, 'b')
    c.px(2, 5, 'K'); c.px(6, 5, 'K'); c.line(3, 8, 6, 8, 'K'); c.px(2, 7, 'K'); c.px(7, 7, 'K')
    c.px(10, 10, 'K'); c.px(13, 10, 'K'); c.line(10, 14, 13, 14, 'K'); c.px(9, 15, 'K'); c.px(14, 15, 'K')

@J("j_swashbuckler", "SWB")
def _(c):
    c.line(2, 15, 14, 1, 'g'); c.line(14, 15, 2, 1, 'g')
    c.line(3, 15, 15, 1, 'w')
    c.rect(1, 13, 5, 14, 'Y'); c.rect(11, 13, 15, 14, 'Y')
    c.rect(1, 15, 3, 17, 'N'); c.rect(13, 15, 15, 17, 'N')

@J("j_troubadour", "LUT")
def _(c):
    c.ell(1, 8, 11, 17, 'o'); c.disc(6, 12, 1, 'N')
    c.line(9, 9, 15, 2, 'N'); c.line(10, 9, 16, 2, 'n'); c.rect(14, 0, 16, 2, 'N')
    c.line(5, 15, 13, 5, 'm')

@J("j_certificate", "CRT")
def _(c):
    c.rect(1, 3, 15, 15, 'm'); c.frame(2, 4, 14, 14, 'Y')
    c.line(4, 6, 12, 6, 'G'); c.line(4, 8, 10, 8, 'G')
    c.disc(11, 12, 3, 'r'); c.poly([(9, 14), (11, 17), (12, 14)], 'r')

@J("j_smeared", "SMR")
def _(c):
    c.card(1, 1, None, None, 15, 17)
    c.suit(3, 4, 'h'); c.suit(9, 9, 'd')
    c.line(3, 14, 13, 4, 'P'); c.line(4, 14, 14, 4, 'p')

@J("j_throwback", "THR")
def _(c):
    c.poly([(1, 9), (8, 3), (8, 15)], 'b'); c.poly([(8, 9), (15, 3), (15, 15)], 'b')

@J("j_hanging_chad", "CHD")
def _(c):
    c.rect(1, 2, 15, 15, 'm'); c.frame(1, 2, 15, 15, 'G')
    for i in range(3):
        c.frame(3, 4 + i * 4, 5, 6 + i * 4, 'G')
    c.rect(3, 4, 5, 6, 'K'); c.poly([(5, 6), (8, 8), (6, 9)], 'm')
    c.line(7, 9, 13, 9, 'g'); c.line(7, 13, 13, 13, 'g'); c.line(7, 5, 13, 5, 'g')

@J("j_rough_gem", "GEM")
def _(c):
    c.poly([(3, 6), (6, 2), (11, 2), (14, 6), (8, 16)], 'o')
    c.poly([(3, 6), (14, 6), (8, 16)], 'Y'); c.poly([(6, 2), (8, 6), (11, 2)], 'y')
    c.line(5, 4, 6, 3, 'w')

@J("j_bloodstone", "BLD")
def _(c):
    c.ell(2, 2, 14, 16, 'R'); c.ell(4, 4, 12, 14, 'r'); c.disc(6, 6, 1, 'p')
    c.px(10, 11, 'R'); c.px(8, 9, 'R')

@J("j_arrowhead", "ARW")
def _(c):
    c.poly([(8, 0), (14, 11), (10, 10), (8, 13), (6, 10), (2, 11)], 'c')
    c.line(8, 2, 8, 10, 'b'); c.rect(7, 13, 9, 17, 'n')

@J("j_onyx_agate", "ONX")
def _(c):
    c.poly([(8, 1), (14, 6), (14, 12), (8, 17), (2, 12), (2, 6)], 'K')
    c.poly([(8, 3), (12, 7), (12, 11), (8, 15), (4, 11), (4, 7)], 'V')
    c.line(5, 7, 7, 5, 'v')

@J("j_glass", "GLS")
def _(c):
    c.poly([(3, 1), (13, 1), (12, 8), (4, 8)], 'c')
    c.ell(3, 1, 13, 10, 'c'); c.rect(7, 10, 9, 15, 'c'); c.rect(4, 15, 12, 16, 'c')
    c.line(5, 3, 5, 6, 'w'); c.line(9, 3, 11, 6, 'g'); c.line(11, 6, 10, 8, 'g')

@J("j_ring_master", "SHW")
def _(c):
    c.poly([(8, 1), (16, 12), (0, 12)], 'r')
    c.poly([(8, 1), (11, 12), (5, 12)], 'w')
    c.rect(1, 12, 15, 17, 'r'); c.rect(6, 13, 10, 17, 'K')
    c.rect(8, 0, 10, 1, 'y')

@J("j_flower_pot", "FLW")
def _(c):
    c.poly([(4, 12), (12, 12), (11, 17), (5, 17)], 'n'); c.rect(3, 11, 13, 12, 'N')
    c.line(8, 6, 8, 11, 'E'); c.line(8, 9, 11, 7, 'E')
    for (x, y, col) in ((8, 2, 'r'), (5, 5, 'o'), (11, 5, 'K'), (8, 6, 'B')):
        c.disc(x, y, 2, col)
    c.disc(8, 4, 1, 'y')

@J("j_blueprint", "BPR")
def _(c):
    c.rect(0, 1, 16, 17, 'B')
    c.frame(2, 3, 14, 15, 'c'); c.line(2, 9, 14, 9, 'c'); c.line(8, 3, 8, 9, 'c')
    c.rect(10, 11, 12, 13, 'c'); c.px(4, 12, 'c'); c.px(5, 13, 'c')

@J("j_wee", "WEE")
def _(c):
    c.card(5, 6, None, "2", 7, 9)
    c.art(1, 1, [".y.", "yyy", ".y."]); c.art(13, 2, [".y.", "yyy", ".y."])
    c.txt(10, 13, "+", 'b')

@J("j_merry_andy", "AND")
def _(c):
    c.poly([(2, 17), (6, 7), (11, 12)], 'v')
    c.line(3, 15, 7, 11, 'y')
    for (x, y, col) in ((10, 3, 'r'), (13, 6, 'b'), (8, 6, 'e'), (14, 2, 'y'), (11, 9, 'P')):
        c.rect(x, y, x + 1, y + 1, col)

@J("j_oops", "OOP")
def _(c):
    c.rect(1, 2, 15, 16, 'w'); c.frame(1, 2, 15, 16, 'g')
    for (x, y) in ((4, 5), (4, 9), (4, 13), (12, 5), (12, 9), (12, 13)):
        c.disc(x, y, 1, 'K')

@J("j_idol", "IDL")
def _(c):
    c.ell(4, 0, 12, 7, 'y'); c.rect(5, 6, 11, 14, 'y'); c.rect(3, 14, 13, 17, 'Y')
    c.px(6, 3, 'K'); c.px(10, 3, 'K'); c.line(7, 5, 9, 5, 'Y')
    c.rect(4, 8, 5, 12, 'Y'); c.rect(11, 8, 12, 12, 'Y'); c.px(8, 10, 'r')

@J("j_seeing_double", "DBL")
def _(c):
    c.card(1, 2, 'c', None, 9, 12); c.card(7, 5, 'c', None, 9, 12)
    c.disc(3, 16, 1, 'K'); c.disc(13, 16, 1, 'K'); c.line(4, 16, 12, 16, 'K')

@J("j_matador", "MAT")
def _(c):
    c.line(2, 1, 14, 1, 'N')
    c.poly([(3, 2), (14, 2), (15, 14), (9, 17), (2, 12)], 'r')
    c.line(6, 4, 7, 14, 'R'); c.line(11, 4, 12, 15, 'R')

@J("j_hit_the_road", "HIT")
def _(c):
    c.poly([(5, 0), (11, 0), (16, 17), (0, 17)], 'd')
    for y in (2, 7, 12):
        c.rect(8, y, 8, y + 2, 'y')
    c.card(10, 9, None, "J", 7, 9)

@J("j_duo", "DUO")
def _(c):
    fan(c, 2, None, "K")

@J("j_trio", "TRI")
def _(c):
    fan(c, 3, None, "Q")

@J("j_family", "FAM")
def _(c):
    fan(c, 4, None, "J")

@J("j_order", "ORD")
def _(c):
    for i in range(5):
        c.rect(1 + i * 3, 15 - i * 3, 3 + i * 3, 17, 'by'[i % 2] if False else ('b' if i % 2 == 0 else 'B'))
    c.line(1, 11, 13, 1, 'y'); c.poly([(11, 1), (15, 0), (14, 4)], 'y')

@J("j_tribe", "TRB")
def _(c):
    fan(c, 5, 'd')

@J("j_stuntman", "STU")
def _(c):
    c.ring(8, 8, 7, 'o'); c.ring(8, 8, 6, 'r')
    for (x, y) in ((1, 3), (15, 4), (8, 0), (2, 13), (14, 12)):
        c.poly([(x - 1, y + 2), (x, y - 1), (x + 1, y + 2)], 'y')
    c.rect(7, 15, 9, 17, 'G'); c.star(8, 8, 'y')

@J("j_invisible", "INV")
def _(c):
    for x in range(2, 15, 2):
        c.px(x, 1, 'G'); c.px(x, 17, 'G')
    for y in range(1, 18, 2):
        c.px(2, y, 'G'); c.px(14, y, 'G')
    c.art(6, 6, [".gg.", "g..g", "..g.", ".g..", "....", ".g.."])

@J("j_brainstorm", "BRN")
def _(c):
    c.ell(1, 4, 15, 16, 'p')
    c.line(8, 5, 8, 15, 'P'); c.line(3, 9, 6, 8, 'P'); c.line(10, 12, 13, 11, 'P'); c.line(4, 13, 6, 12, 'P')
    c.poly([(11, 0), (8, 5), (11, 5), (9, 9), (14, 3), (11, 3)], 'y')

@J("j_satellite", "SAT")
def _(c):
    c.rect(6, 6, 10, 12, 'g')
    c.rect(0, 7, 4, 11, 'b'); c.rect(12, 7, 16, 11, 'b')
    c.line(2, 7, 2, 11, 'B'); c.line(14, 7, 14, 11, 'B')
    c.line(8, 1, 8, 6, 'G'); c.disc(8, 1, 1, 'r'); c.rect(7, 13, 9, 15, 'G')

@J("j_shoot_the_moon", "STM")
def _(c):
    c.disc(11, 5, 5, 'w'); c.px(9, 4, 'g'); c.px(12, 7, 'g'); c.px(13, 3, 'g')
    c.card(1, 8, None, "Q", 7, 9)
    c.line(6, 11, 9, 8, 'y')

@J("j_drivers_license", "LIC")
def _(c):
    c.rect(0, 3, 16, 15, 'c'); c.rect(0, 3, 16, 5, 'b')
    c.rect(2, 7, 6, 13, 'g'); c.disc(4, 9, 1, 's'); c.rect(3, 11, 5, 13, 'B')
    c.line(8, 8, 14, 8, 'G'); c.line(8, 10, 13, 10, 'G'); c.line(8, 12, 14, 12, 'G')

@J("j_cartomancer", "CTO")
def _(c):
    for i, col in enumerate(('v', 'V', 'v')):
        c.rect(1 + i * 5, 3 + (i % 2) * 2, 6 + i * 5, 15 + (i % 2) * 2, col)
        c.frame(1 + i * 5, 3 + (i % 2) * 2, 6 + i * 5, 15 + (i % 2) * 2, 'y')
    c.star(8, 10, 'y')

@J("j_astronomer", "AST")
def _(c):
    c.poly([(1, 9), (12, 3), (14, 7), (3, 13)], 'b')
    c.poly([(12, 3), (15, 1), (16, 6), (14, 7)], 'B')
    c.line(7, 9, 4, 17, 'N'); c.line(7, 9, 10, 17, 'N')
    c.art(2, 1, [".y.", "yyy", ".y."])

@J("j_burnt", "BRT")
def _(c):
    c.card(3, 5, None, None, 11, 13)
    c.poly([(3, 17), (3, 10), (6, 13), (8, 8), (10, 12), (13, 9), (13, 17)], 'N')
    c.poly([(5, 6), (7, 1), (8, 5), (10, 2), (11, 7)], 'o'); c.poly([(7, 6), (8, 3), (9, 6)], 'y')

@J("j_bootstraps", "BTS")
def _(c):
    c.poly([(3, 3), (9, 3), (9, 10), (15, 12), (15, 16), (2, 16)], 'N')
    c.rect(2, 16, 15, 17, 'K')
    c.ell(7, 0, 11, 5, 'y'); c.ell(8, 1, 10, 4, (None or 'N'))
    c.line(3, 6, 8, 6, 'n')

# ---------------- Legendary ----------------
@J("j_caino", "CAN")
def _(c):
    c.card(3, 5, None, "K", 11, 13)
    c.poly([(2, 7), (4, 0), (6, 5), (8, 1), (10, 5), (12, 0), (14, 7)], 'r')
    c.poly([(5, 6), (6, 3), (8, 5), (10, 3), (11, 6)], 'o')

@J("j_triboulet", "TBL")
def _(c):
    c.poly([(0, 8), (0, 3), (2, 5), (4, 2), (6, 5), (8, 3), (8, 8)], 'y'); c.rect(0, 8, 8, 9, 'Y')
    c.poly([(8, 15), (8, 10), (10, 12), (12, 9), (14, 12), (16, 10), (16, 15)], 'y'); c.rect(8, 15, 16, 16, 'Y')
    c.txt(2, 11, "K", 'R'); c.txt(11, 3, "Q", 'R')

@J("j_yorick", "YRK")
def _(c):
    c.ell(2, 1, 14, 13, 'm'); c.rect(5, 11, 11, 16, 'm')
    c.ell(4, 5, 7, 9, 'K'); c.ell(9, 5, 12, 9, 'K')
    c.px(8, 10, 'K'); c.line(6, 14, 10, 14, 'G'); c.px(7, 15, 'G'); c.px(9, 15, 'G')

@J("j_chicot", "CHI")
def _(c):
    c.line(4, 17, 11, 5, 'Y'); c.line(5, 17, 12, 5, 'y')
    c.disc(12, 4, 3, 'v'); c.disc(12, 4, 1, 'P')
    c.px(15, 1, 'y'); c.px(9, 0, 'y'); c.px(15, 7, 'y')

@J("j_perkeo", "PKO")
def _(c):
    c.poly([(6, 6), (10, 6), (12, 9), (12, 17), (4, 17), (4, 9)], 'V')
    c.rect(7, 1, 9, 6, 'V'); c.rect(6, 0, 10, 1, 'n')
    c.rect(4, 11, 12, 14, 'm'); c.star(8, 12, 'v')
    c.px(2, 3, 'c'); c.px(14, 4, 'c'); c.px(13, 1, 'c')
