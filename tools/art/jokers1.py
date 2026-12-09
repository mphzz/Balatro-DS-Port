from kit import Ic
REG = {}
def J(key, code):
    def deco(f):
        REG[key] = (code, f)
        return f
    return deco

@J("j_wily", "WLY")
def _(c):
    c.card(1, 6, 's', None, 7, 10); c.card(5, 4, 's', None, 7, 10); c.card(9, 2, 's', None, 7, 10)
    c.txt(10, 12, "+", 'b'); c.rect(9, 14, 15, 16, 'b')

@J("j_devious", "DEV")
def _(c):
    for i in range(4):
        c.rect(1 + i * 4, 13 - i * 3, 4 + i * 4, 16, 'bB'[i % 2])
    c.art(10, 1, ["..y..", ".yyy.", "yyyyy", "..y..", "..y.."])

@J("j_crafty", "CRF")
def _(c):
    c.card(1, 6, 'h', None, 7, 10); c.card(5, 4, 'h', None, 7, 10); c.card(9, 2, 'h', None, 7, 10)

@J("j_four_fingers", "4FG")
def _(c):
    for i in range(4):
        c.rect(3 + i * 3, 2 + (1 if i in (0, 3) else 0), 4 + i * 3, 10, 's')
    c.rect(3, 9, 14, 16, 's'); c.rect(14, 9, 15, 13, 's')
    for i in range(3):
        c.line(5 + i * 3, 4, 5 + i * 3, 9, 'n')

@J("j_mime", "MIM")
def _(c):
    c.ell(2, 1, 14, 17, 'w')
    c.rect(5, 6, 6, 8, 'K'); c.rect(10, 6, 11, 8, 'K')
    c.px(5, 5, 'K'); c.px(11, 5, 'K')
    c.line(6, 13, 10, 13, 'r'); c.px(5, 14, 'r'); c.px(11, 14, 'r')
    c.line(8, 1, 8, 3, 'G')

@J("j_credit_card", "CRD")
def _(c):
    c.rect(0, 4, 16, 14, 'b'); c.rect(0, 6, 16, 7, 'K')
    c.rect(2, 9, 4, 11, 'y'); c.rect(2, 13, 14, 13, 'w'); c.rect(9, 9, 14, 10, 'c')

@J("j_ceremonial", "DAG")
def _(c):
    c.poly([(8, 0), (10, 2), (10, 10), (6, 10), (6, 2)], 'g')
    c.line(8, 1, 8, 9, 'w')
    c.rect(3, 11, 13, 12, 'Y'); c.rect(7, 13, 9, 16, 'N'); c.rect(6, 17, 10, 17, 'Y')
    c.px(3, 11, 'r'); c.px(13, 11, 'r')

@J("j_mystic_summit", "SUM")
def _(c):
    c.poly([(0, 17), (8, 4), (16, 17)], 'G')
    c.poly([(8, 4), (5, 9), (7, 8), (9, 10), (11, 9)], 'w')
    c.poly([(0, 17), (4, 11), (8, 17)], 'd')
    c.star(13, 3, 'y')

@J("j_marble", "MRB")
def _(c):
    c.rect(1, 4, 15, 16, 'g')
    c.line(2, 7, 7, 10, 'G'); c.line(7, 10, 13, 8, 'G'); c.line(9, 12, 14, 15, 'G'); c.line(3, 14, 6, 12, 'w')
    c.rect(1, 4, 15, 4, 'w')

@J("j_loyalty_card", "LOY")
def _(c):
    c.rect(0, 3, 16, 15, 'm'); c.rect(0, 3, 16, 5, 'r')
    for i in range(5):
        c.disc(2 + i * 3, 9, 1, 'K' if i < 3 else 'G')
    for i in range(5):
        c.px(2 + i * 3, 13, 'G')

@J("j_8_ball", "8BL")
def _(c):
    c.disc(8, 9, 7, 'K')
    c.disc(8, 8, 3, 'w')
    c.art(7, 6, ["kk", "..", "kk", ".."][0:0] or ["kk", "kk"][0:0])
    c.txt(7, 6, "8", 'K')
    c.px(4, 5, 'G'); c.px(5, 4, 'G')

@J("j_misprint", "MIS")
def _(c):
    c.card(2, 1, None, None, 13, 17)
    for i, col in enumerate("rbyePv"):
        c.rect(4 + (i % 2), 3 + i * 2, 12 - (i % 3), 3 + i * 2, col)
    c.txt(7, 12, "?", 'K')

@J("j_dusk", "DSK")
def _(c):
    c.rect(0, 2, 16, 11, 'v'); c.rect(0, 8, 16, 11, 'P')
    c.disc(8, 11, 5, 'o'); c.disc(8, 11, 3, 'y')
    c.rect(0, 12, 16, 16, 'V'); c.line(2, 14, 6, 14, 'v'); c.line(9, 15, 14, 15, 'v')

@J("j_raised_fist", "FST")
def _(c):
    c.rect(3, 5, 13, 12, 's')
    for i in range(4):
        c.line(4 + i * 2 + (i > 1), 5, 4 + i * 2 + (i > 1), 8, 'n')
    c.rect(2, 7, 4, 11, 's'); c.line(3, 9, 6, 9, 'n')
    c.rect(5, 13, 11, 17, 's'); c.rect(5, 15, 11, 17, 'b')

@J("j_chaos", "CHA")
def _(c):
    c.disc(8, 9, 7, 'r')
    c.disc(8, 9, 5, 'y'); c.disc(8, 9, 3, 'e'); c.disc(8, 9, 1, 'b')
    c.px(1, 1, 'P'); c.px(15, 2, 'b'); c.px(14, 16, 'e'); c.px(2, 16, 'y')

@J("j_fibonacci", "FIB")
def _(c):
    c.rect(1, 2, 15, 16, 'm')
    c.frame(1, 2, 9, 10, 'Y'); c.frame(9, 2, 15, 8, 'Y'); c.frame(9, 8, 15, 16, 'Y'); c.frame(1, 10, 9, 16, 'Y')
    c.line(9, 10, 3, 4, 'o'); c.line(3, 4, 9, 2, 'o'); c.line(9, 2, 15, 8, 'o'); c.line(15, 8, 9, 16, 'o')

@J("j_steel_joker", "STL")
def _(c):
    c.rect(1, 3, 15, 15, 'g'); c.rect(1, 3, 15, 4, 'w'); c.rect(1, 14, 15, 15, 'G')
    for x, y in ((3, 6), (13, 6), (3, 12), (13, 12)):
        c.px(x, y, 'd')
    c.line(5, 9, 11, 9, 'G')

@J("j_scary_face", "SCR")
def _(c):
    c.ell(1, 4, 15, 17, 'o')
    c.line(5, 5, 5, 16, 'Y'); c.line(11, 5, 11, 16, 'Y')
    c.rect(7, 1, 9, 4, 'E')
    c.poly([(3, 8), (6, 8), (4, 11)], 'K'); c.poly([(10, 8), (13, 8), (12, 11)], 'K')
    c.art(3, 13, ["K.K.K.K.K.K", ".KKKKKKKKK."])

@J("j_abstract", "ABS")
def _(c):
    c.disc(5, 6, 4, 'r')
    c.poly([(9, 17), (16, 17), (12, 9)], 'b')
    c.rect(2, 11, 8, 17, 'y')
    c.rect(10, 1, 15, 6, 'e')

@J("j_delayed_grat", "DLY")
def _(c):
    c.rect(2, 1, 14, 2, 'N'); c.rect(2, 16, 14, 17, 'N')
    c.poly([(3, 3), (13, 3), (9, 9), (13, 15), (3, 15), (7, 9)], 'c')
    c.poly([(5, 4), (11, 4), (8, 8)], 'y'); c.poly([(5, 15), (11, 15), (8, 12)], 'y')

@J("j_hack", "HAK")
def _(c):
    c.rect(0, 2, 16, 13, 'd'); c.rect(1, 3, 15, 12, 'K')
    c.txt(2, 5, ">", 'l'); c.rect(6, 9, 9, 9, 'l')
    c.txt(10, 5, "5", 'e')
    c.rect(5, 14, 11, 15, 'G'); c.rect(3, 16, 13, 17, 'g')

@J("j_pareidolia", "PAR")
def _(c):
    c.ell(0, 3, 16, 16, 'w'); c.ell(3, 1, 12, 8, 'w')
    c.rect(5, 7, 6, 9, 'K'); c.rect(10, 7, 11, 9, 'K')
    c.line(5, 12, 11, 12, 'K'); c.px(4, 11, 'K'); c.px(12, 11, 'K')

@J("j_gros_michel", "GRO")
def _(c):
    c.art(0, 1, [
        "..............kk.", ".............knNk", "............kNnk.", "...........kyyk..", "..........kyyYk..",
        ".........kyyyYk..", "........kyyyYk...", "......kkyyyYYk...", "....kkyyyyyYk....", "..kkyyyyyyYk.....",
        ".kyyyyyyyYYk.....", "kYyyyyyYYYk......", "kYYyyYYYkk.......", ".kkYYYkk.........", "...kkk..........."])

@J("j_even_steven", "EVN")
def _(c):
    c.card(1, 2, None, None, 7, 11); c.card(9, 5, None, None, 7, 11)
    c.txt(3, 5, "2", 'b'); c.txt(11, 8, "4", 'b')
    c.rect(4, 15, 12, 16, 'b')

@J("j_odd_todd", "ODD")
def _(c):
    c.card(1, 2, None, None, 7, 11); c.card(9, 5, None, None, 7, 11)
    c.txt(3, 5, "3", 'r'); c.txt(11, 8, "7", 'r')
    c.rect(4, 15, 12, 16, 'r')

@J("j_scholar", "SCH")
def _(c):
    c.poly([(0, 6), (8, 2), (16, 6), (8, 10)], 'K')
    c.rect(4, 8, 12, 12, 'K'); c.rect(4, 12, 12, 12, 'd')
    c.line(14, 6, 14, 12, 'y'); c.rect(13, 12, 15, 14, 'y')
    c.card(5, 13, None, "A", 7, 5)

@J("j_business", "BIZ")
def _(c):
    c.rect(0, 4, 16, 14, 'w'); c.frame(0, 4, 16, 14, 'G')
    c.txt(2, 6, "$", 'E'); c.rect(7, 6, 14, 6, 'd'); c.rect(7, 8, 12, 8, 'G'); c.rect(2, 12, 14, 12, 'g')

@J("j_supernova", "NOV")
def _(c):
    for (dx, dy) in ((0, -8), (0, 8), (-8, 0), (8, 0), (-6, -6), (6, 6), (-6, 6), (6, -6)):
        c.line(8, 9, 8 + dx, 9 + dy, 'o')
    c.disc(8, 9, 4, 'y'); c.disc(8, 9, 2, 'w')

@J("j_ride_the_bus", "BUS")
def _(c):
    c.rect(0, 4, 16, 14, 'y'); c.rect(0, 4, 16, 5, 'Y')
    for i in range(4):
        c.rect(1 + i * 4, 6, 3 + i * 4, 9, 'c')
    c.rect(0, 11, 16, 11, 'Y')
    c.disc(4, 15, 2, 'K'); c.disc(12, 15, 2, 'K'); c.px(4, 15, 'g'); c.px(12, 15, 'g')

@J("j_space", "SPC")
def _(c):
    c.disc(8, 9, 5, 'v'); c.line(4, 8, 12, 7, 'V'); c.line(5, 11, 11, 11, 'V')
    c.line(0, 12, 16, 6, 'y'); c.line(0, 13, 16, 7, 'Y')
    c.disc(8, 9, 0, 'v')
    c.px(2, 2, 'w'); c.px(14, 15, 'w'); c.px(13, 2, 'w')

@J("j_egg", "EGG")
def _(c):
    c.ell(3, 1, 13, 17, 'w')
    c.px(6, 6, 'm'); c.px(10, 9, 'm'); c.px(7, 12, 'm'); c.px(11, 14, 'm'); c.px(5, 10, 'm')
    c.line(5, 3, 4, 6, 'g')

@J("j_burglar", "BRG")
def _(c):
    c.ell(3, 8, 15, 17, 'n'); c.rect(7, 6, 11, 9, 'n'); c.line(6, 8, 12, 8, 'N')
    c.txt(8, 11, "$", 'Y')
    c.rect(0, 1, 9, 5, 'K'); c.rect(2, 2, 3, 3, 'w'); c.rect(6, 2, 7, 3, 'w')

@J("j_blackboard", "BLK")
def _(c):
    c.rect(0, 2, 16, 14, 'n'); c.rect(1, 3, 15, 13, 'E')
    c.art(2, 5, ["..w..", ".www.", "wwwww", "..w..", ".www."])
    c.art(9, 5, ["..w..", ".www.", "wwwww", "..w..", ".www."][0:0] or [".www.", "wwwww", ".www.", "..w..", ".www."])
    c.rect(3, 15, 5, 16, 'w'); c.rect(4, 15, 13, 15, 'n')

@J("j_runner", "RUN")
def _(c):
    c.poly([(1, 10), (6, 5), (9, 5), (10, 9), (15, 11), (15, 14), (1, 14)], 'r')
    c.rect(1, 14, 15, 16, 'w'); c.line(5, 7, 8, 7, 'w'); c.line(4, 9, 8, 9, 'w')
    c.line(11, 11, 14, 12, 'R')
    c.line(0, 3, 4, 3, 'c'); c.line(0, 6, 2, 6, 'c')

@J("j_ice_cream", "ICE")
def _(c):
    c.art(0, 1, [
        ".....kkkkkk......", "....kppppppk.....", "...kppwwppppk....", "..kppwpppppppk...", "..kppppppppppk...",
        "..kpppppprpppk...", "..kkkkkkkkkkkk...", "...kyYyYyYyYk....", "...kYyYyYyYyk....", "....kyYyYyYk.....",
        "....kYyYyYyk.....", ".....kyYyYk......", ".....kYyYyk......", "......kyYk.......", "......kYyk.......",
        ".......kk........"])

@J("j_dna", "DNA")
def _(c):
    import math
    for y in range(1, 18):
        x1 = int(round(8 + 5 * math.sin(y / 2.6)))
        x2 = int(round(8 - 5 * math.sin(y / 2.6)))
        if y % 3 == 0:
            c.line(min(x1, x2), y, max(x1, x2), y, 'g')
        c.px(x1, y, 'b'); c.px(x1 + 1, y, 'b'); c.px(x2, y, 'r'); c.px(x2 + 1, y, 'r')

@J("j_splash", "SPL")
def _(c):
    c.ell(1, 12, 15, 17, 'b'); c.ell(3, 13, 13, 16, 'c')
    c.poly([(8, 2), (11, 8), (8, 11), (5, 8)], 'b'); c.px(7, 6, 'c')
    c.disc(3, 7, 1, 'b'); c.disc(13, 6, 1, 'b'); c.px(14, 10, 'b'); c.px(2, 11, 'b')

@J("j_blue_joker", "BLU")
def _(c):
    for i in range(4):
        c.rect(3 + i, 12 - i * 3, 14 + i - 1, 16 - i * 3, 'B' if i % 2 else 'b')
    c.rect(6, 3, 16, 7, 'b'); c.frame(6, 3, 16, 7, 'c')

@J("j_sixth_sense", "6TH")
def _(c):
    c.ell(0, 5, 16, 13, 'w'); c.disc(8, 9, 3, 'v'); c.disc(8, 9, 1, 'K'); c.px(7, 8, 'w')
    c.line(1, 9, 3, 6, 'K'); c.line(13, 6, 15, 9, 'K')
    c.txt(7, 13, "6", 'V')

@J("j_constellation", "CON")
def _(c):
    pts = [(2, 14), (5, 8), (9, 11), (12, 4), (15, 9)]
    for a, b in zip(pts, pts[1:]):
        c.line(a[0], a[1], b[0], b[1], "B")
    for x, y in pts:
        c.art(x - 1, y - 1, [".y.", "yyy", ".y."])

@J("j_hiker", "HIK")
def _(c):
    c.poly([(3, 2), (9, 2), (9, 9), (15, 11), (15, 15), (2, 15)], 'n')
    c.rect(2, 15, 15, 17, 'K')
    for y in (4, 6, 8):
        c.line(4, y, 8, y, 'y')
    c.line(10, 12, 14, 12, 'N')

@J("j_faceless", "FCL")
def _(c):
    c.ell(2, 1, 14, 17, 'm')
    c.ell(4, 3, 12, 15, 'w')
    c.line(13, 9, 16, 9, 'n'); c.line(0, 9, 3, 9, 'n')

@J("j_green_joker", "GRN")
def _(c):
    c.disc(5, 6, 3, 'e'); c.disc(11, 6, 3, 'e'); c.disc(5, 11, 3, 'e'); c.disc(11, 11, 3, 'e')
    c.rect(7, 13, 8, 17, 'E')
    c.txt(4, 4, "+", 'w'); c.txt(10, 9, "-", 'w')

@J("j_superposition", "SUP")
def _(c):
    c.disc(6, 8, 5, 'b'); c.disc(10, 8, 5, 'P')
    c.disc(8, 8, 2, 'v')
    c.card(5, 11, None, "A", 7, 7)

@J("j_todo_list", "TDO")
def _(c):
    c.rect(2, 2, 14, 17, 'm'); c.rect(5, 1, 11, 3, 'G')
    for i in range(3):
        y = 6 + i * 4
        c.frame(4, y, 6, y + 2, 'd'); c.line(8, y + 1, 12, y + 1, 'G')
    c.line(4, 7, 5, 8, 'e'); c.line(5, 8, 7, 5, 'e')
