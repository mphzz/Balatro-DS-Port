from kit import Ic
REG = {}
def J(key, code):
    def deco(f):
        REG[key] = (code, f)
        return f
    return deco

@J("j_cavendish", "CAV")
def _(c):
    for off in (0, 4):
        c.poly([(2 + off, 15), (12 + off // 2, 6), (14, 2), (15, 4), (13, 9), (5 + off, 17)], 'y')
    c.line(5, 16, 13, 7, 'Y'); c.rect(13, 1, 15, 3, 'N')
    c.px(4, 16, 'E'); c.px(8, 16, 'E')

@J("j_card_sharp", "SHP")
def _(c):
    c.card(2, 2, 'h', None, 9, 13); c.txt(4, 4, "A", 'r'); c.suit(4, 9, 'h')
    c.poly([(11, 4), (16, 0), (13, 7)], 'g'); c.line(12, 8, 10, 11, 'N')
    c.art(12, 12, [".w.", "www", ".w."])

@J("j_red_card", "RED")
def _(c):
    c.rect(3, 1, 13, 17, 'w'); c.rect(4, 2, 12, 16, 'r')
    c.frame(5, 3, 11, 15, 'R')
    c.poly([(8, 5), (11, 9), (8, 13), (5, 9)], 'R')

@J("j_madness", "MAD")
def _(c):
    c.disc(8, 9, 7, 'v')
    c.ring(8, 9, 5, 'V'); c.ring(8, 9, 3, 'P'); c.disc(8, 9, 1, 'K')
    c.px(2, 2, 'P'); c.px(14, 3, 'P'); c.px(15, 15, 'P')

@J("j_square", "SQR")
def _(c):
    c.rect(2, 3, 14, 15, 'o'); c.rect(4, 5, 12, 13, 'y')
    for x, y in ((2, 3), (14, 3), (2, 15), (14, 15)):
        c.px(x, y, 'R')
    c.txt(7, 7, "4", 'R')

@J("j_seance", "SEA")
def _(c):
    c.disc(8, 7, 6, 'c'); c.disc(8, 7, 4, 'v'); c.disc(6, 5, 1, 'w')
    c.rect(3, 13, 13, 15, 'N'); c.rect(5, 12, 11, 12, 'n'); c.rect(2, 16, 14, 17, 'N')

@J("j_riff_raff", "RIF")
def _(c):
    for i, (x, y) in enumerate(((1, 7), (6, 4), (11, 7))):
        c.rect(x, y + 4, x + 4, y + 10, 'b' if i != 1 else 'B')
        c.rect(x + 1, y, x + 3, y + 4, 'K'); c.rect(x, y + 4, x + 4, y + 4, 'K')
        c.rect(x + 1, y + 6, x + 3, y + 7, 's')

@J("j_vampire", "VMP")
def _(c):
    c.ell(1, 4, 15, 14, 'R'); c.ell(3, 6, 13, 11, 'K')
    c.poly([(4, 6), (6, 6), (5, 10)], 'w'); c.poly([(10, 6), (12, 6), (11, 10)], 'w')
    c.rect(7, 6, 9, 7, 'w')
    c.poly([(11, 13), (13, 16), (11, 18), (9, 16)], 'r')

@J("j_shortcut", "SHC")
def _(c):
    c.rect(1, 13, 3, 16, 'G'); c.rect(13, 13, 15, 16, 'G')
    for x in (5, 9):
        c.rect(x, 14, x + 2, 16, 'g')
    c.line(2, 12, 4, 6, 'o'); c.line(4, 6, 8, 3, 'o'); c.line(8, 3, 12, 6, 'o'); c.line(12, 6, 13, 10, 'o')
    c.poly([(11, 9), (15, 9), (13, 12)], 'o')

@J("j_hologram", "HOL")
def _(c):
    c.poly([(8, 1), (14, 4), (14, 10), (8, 13), (2, 10), (2, 4)], 'c')
    c.line(8, 7, 8, 13, 'b'); c.line(2, 4, 8, 7, 'b'); c.line(14, 4, 8, 7, 'b')
    c.rect(4, 15, 12, 17, 'd'); c.rect(6, 14, 10, 14, 'b')

@J("j_vagabond", "VAG")
def _(c):
    c.line(2, 17, 13, 3, 'n'); c.line(3, 17, 14, 3, 'N')
    c.disc(11, 6, 4, 'r'); c.px(10, 5, 'w'); c.px(13, 7, 'w'); c.px(9, 8, 'w')
    c.rect(11, 1, 12, 2, 'r')

@J("j_baron", "BAR")
def _(c):
    c.poly([(1, 13), (1, 5), (5, 9), (8, 3), (11, 9), (15, 5), (15, 13)], 'y')
    c.rect(1, 13, 15, 16, 'Y')
    c.disc(8, 14, 1, 'r'); c.px(4, 14, 'b'); c.px(12, 14, 'b')
    c.px(1, 4, 'w'); c.px(15, 4, 'w'); c.px(8, 2, 'w')

@J("j_cloud_9", "CL9")
def _(c):
    c.ell(1, 7, 9, 15, 'w'); c.ell(5, 3, 14, 13, 'w'); c.ell(9, 8, 16, 15, 'w'); c.rect(4, 11, 13, 15, 'w')
    c.txt(7, 7, "9", 'b')

@J("j_rocket", "RKT")
def _(c):
    c.art(0, 1, [
        "........k........", ".......krk.......", "......krrrk......", ".....kwwwwwk.....", ".....kwwwwwk.....",
        ".....kwkkkwk.....", ".....kwkbkwk.....", ".....kwkkkwk.....", ".....kwwwwwk.....", "....kkwwwwwkk....",
        "...krkwwwwwkrk...", "..krrkwwwwwkrrk..", "..kkkkkkkkkkkkk..", "......kyoyk......", ".......yoy.......",
        "........o........"])

@J("j_obelisk", "OBL")
def _(c):
    c.poly([(8, 0), (11, 3), (11, 15), (5, 15), (5, 3)], 'g')
    c.line(8, 1, 8, 14, 'w'); c.rect(3, 15, 13, 17, 'G')
    c.px(7, 6, 'G'); c.px(9, 9, 'G'); c.px(7, 12, 'G')

@J("j_midas_mask", "MID")
def _(c):
    c.ell(2, 1, 14, 17, 'y'); c.line(3, 4, 6, 2, 'w')
    c.rect(4, 6, 6, 8, 'K'); c.rect(10, 6, 12, 8, 'K')
    c.line(8, 8, 8, 11, 'Y'); c.line(6, 13, 10, 13, 'Y')

@J("j_luchador", "LUC")
def _(c):
    c.ell(2, 1, 14, 17, 'r')
    c.poly([(3, 5), (7, 6), (7, 9), (3, 9)], 'y'); c.poly([(13, 5), (9, 6), (9, 9), (13, 9)], 'y')
    c.rect(4, 7, 6, 8, 'K'); c.rect(10, 7, 12, 8, 'K')
    c.ell(5, 11, 11, 15, 'y'); c.rect(6, 12, 10, 14, 'K')
    c.line(8, 1, 8, 5, 'w')

@J("j_photograph", "PHO")
def _(c):
    c.rect(0, 5, 16, 15, 'd'); c.rect(3, 3, 7, 5, 'd'); c.rect(12, 6, 14, 7, 'y')
    c.disc(8, 10, 4, 'K'); c.disc(8, 10, 2, 'b'); c.px(7, 9, 'w')

@J("j_gift", "GFT")
def _(c):
    c.rect(1, 7, 15, 17, 'r'); c.rect(0, 5, 16, 8, 'R')
    c.rect(7, 5, 9, 17, 'y')
    c.ell(3, 1, 8, 5, 'y'); c.ell(8, 1, 13, 5, 'y'); c.px(5, 3, 'R'); c.px(11, 3, 'R')

@J("j_turtle_bean", "BEN")
def _(c):
    c.ell(2, 3, 15, 16, 'e')
    c.ell(5, 6, 9, 13, 'l')
    c.px(11, 6, 'E'); c.px(12, 10, 'E'); c.line(9, 4, 12, 3, 'E')

@J("j_erosion", "ERO")
def _(c):
    c.poly([(0, 17), (0, 4), (6, 4), (9, 8), (11, 17)], 'n')
    c.poly([(0, 4), (6, 4), (5, 6), (0, 6)], 'e')
    c.px(12, 10, 'n'); c.px(13, 13, 'n'); c.px(14, 16, 'n'); c.px(11, 7, 'n')
    c.rect(11, 16, 16, 17, 'c')

@J("j_reserved_parking", "PRK")
def _(c):
    c.rect(2, 1, 14, 11, 'b'); c.frame(3, 2, 13, 10, 'w')
    c.art(6, 3, ["www.", "w..w", "www.", "w...", "w..."])
    c.rect(7, 12, 9, 17, 'G')

@J("j_mail", "MAL")
def _(c):
    c.rect(0, 4, 16, 15, 'm')
    c.line(0, 4, 8, 10, 'G'); c.line(16, 4, 8, 10, 'G')
    c.rect(11, 6, 14, 9, 'r'); c.txt(2, 11, "$", 'E')

@J("j_to_the_moon", "MOO")
def _(c):
    c.disc(9, 8, 7, 'y'); c.disc(12, 6, 6, (None or 'c'))
    c.recolor('c', 'y', (0, 0, 0, 0))
    c.img.paste((0, 0, 0, 0), (0, 0, 17, 19))
    c.disc(9, 8, 7, 'y'); c.disc(13, 6, 6, 'w')
    # carve crescent: remove the white disc
    for y in range(19):
        for x in range(17):
            if c.img.getpixel((x, y)) == c.C('w'):
                c.img.putpixel((x, y), (0, 0, 0, 0))
    c.px(5, 6, 'Y'); c.px(6, 11, 'Y'); c.px(4, 9, 'Y')
    c.line(12, 16, 16, 12, 'e'); c.poly([(13, 12), (16, 12), (16, 15)], 'e')

@J("j_hallucination", "HAL")
def _(c):
    c.ell(1, 2, 15, 11, 'r'); c.rect(1, 8, 15, 9, 'r')
    c.disc(5, 5, 1, 'w'); c.disc(10, 4, 1, 'w'); c.disc(12, 8, 1, 'w'); c.px(7, 8, 'w')
    c.rect(5, 10, 11, 17, 'm'); c.line(5, 10, 11, 10, 'g')

@J("j_fortune_teller", "FOR")
def _(c):
    c.rect(3, 1, 13, 17, 'v'); c.frame(4, 2, 12, 16, 'y')
    c.star(8, 7, 'y'); c.disc(8, 13, 1, 'w')

@J("j_juggler", "JUG")
def _(c):
    c.disc(3, 12, 2, 'r'); c.disc(8, 4, 2, 'b'); c.disc(13, 12, 2, 'e')
    c.line(4, 9, 6, 6, 'g'); c.line(10, 6, 12, 9, 'g'); c.line(5, 15, 11, 15, 'g')

@J("j_drunkard", "DRK")
def _(c):
    c.poly([(3, 16), (1, 13), (9, 5), (12, 8)], 'E')
    c.poly([(9, 5), (12, 2), (14, 4), (12, 8)], 'E'); c.rect(12, 1, 14, 2, 'n')
    c.poly([(4, 14), (3, 12), (8, 8), (9, 10)], 'm')
    c.disc(14, 13, 1, 'R'); c.px(15, 16, 'R')

@J("j_stone", "STN")
def _(c):
    c.poly([(2, 15), (1, 9), (5, 3), (12, 2), (15, 8), (14, 15)], 'G')
    c.poly([(5, 4), (11, 3), (9, 6), (5, 7)], 'g')
    c.px(10, 11, 'd'); c.px(5, 12, 'd'); c.px(12, 8, 'd')

@J("j_golden", "GLD")
def _(c):
    for i in range(3):
        c.ell(2, 13 - i * 3, 14, 17 - i * 3, 'Y'); c.ell(2, 12 - i * 3, 14, 16 - i * 3, 'y')
    c.coin(8, 5, 4)

@J("j_lucky_cat", "CAT")
def _(c):
    c.ell(2, 4, 14, 17, 'w')
    c.poly([(3, 6), (4, 1), (7, 4)], 'w'); c.poly([(13, 6), (12, 1), (9, 4)], 'w')
    c.px(4, 3, 'p'); c.px(12, 3, 'p')
    c.px(6, 8, 'K'); c.px(10, 8, 'K'); c.px(8, 10, 'p')
    c.rect(13, 3, 15, 8, 'w'); c.coin(8, 14, 3)

@J("j_baseball", "BSB")
def _(c):
    c.disc(8, 9, 7, 'w')
    for y in range(4, 15):
        c.px(4 + abs(y - 9) // 3, y, 'r'); c.px(12 - abs(y - 9) // 3, y, 'r')

@J("j_bull", "BUL")
def _(c):
    c.ell(3, 4, 13, 16, 'n'); c.ell(4, 11, 12, 17, 'p')
    c.poly([(3, 6), (0, 1), (1, 6)], 'm'); c.poly([(13, 6), (16, 1), (15, 6)], 'm')
    c.px(6, 8, 'K'); c.px(10, 8, 'K'); c.px(6, 14, 'R'); c.px(10, 14, 'R')
    c.ring(8, 16, 1, 'y')

@J("j_diet_cola", "COL")
def _(c):
    c.rect(4, 2, 12, 17, 'r'); c.rect(4, 1, 12, 2, 'g'); c.rect(4, 17, 12, 17, 'g')
    c.rect(4, 7, 12, 11, 'w'); c.line(5, 9, 11, 9, 'r'); c.line(6, 3, 6, 15, 'p')

@J("j_trading", "TRD")
def _(c):
    c.rect(3, 1, 13, 17, 'y'); c.rect(4, 2, 12, 11, 'c'); c.star(8, 6, 'w')
    c.rect(4, 13, 12, 13, 'Y'); c.rect(4, 15, 10, 15, 'Y')

@J("j_flash", "FLS")
def _(c):
    c.rect(1, 3, 15, 15, 'w')
    c.poly([(9, 1), (4, 10), (8, 10), (6, 17), (12, 7), (8, 7)], 'y')

@J("j_popcorn", "POP")
def _(c):
    c.art(0, 3, [
        "...kkk..kkk......", "..kwwwkkwwmk.....", ".kwwmwwwwwwwk....", ".kwwwwwmwwwwwk...", "kkkkkkkkkkkkkkk..",
        "kwwrrwwrrwwrrwk..", ".kwrrwwrrwwrrk...", ".kwrrwwrrwwrrk...", ".kwrrwwrrwwrrk...", "..kwrwwrrwwrk....",
        "..kwrwwrrwwrk....", "..kwrwwrrwwrk....", "...kkkkkkkkk....."])

@J("j_trousers", "PNT")
def _(c):
    c.poly([(3, 1), (13, 1), (15, 17), (10, 17), (8, 7), (6, 17), (1, 17)], 'b')
    c.rect(3, 1, 13, 3, 'B'); c.px(8, 2, 'y'); c.line(8, 4, 8, 7, 'B')

@J("j_ancient", "ANC")
def _(c):
    c.ell(3, 5, 13, 17, 'o'); c.rect(6, 1, 10, 6, 'o'); c.rect(5, 1, 11, 2, 'n')
    c.rect(3, 10, 13, 11, 'K'); c.art(5, 12, ["k.k.k.k"])
    c.line(2, 7, 4, 10, 'n'); c.line(14, 7, 12, 10, 'n')

@J("j_ramen", "RMN")
def _(c):
    c.line(3, 0, 10, 8, 'n'); c.line(6, 0, 12, 7, 'n')
    c.ell(0, 7, 16, 11, 'm'); c.poly([(0, 9), (16, 9), (12, 17), (4, 17)], 'r')
    c.line(3, 9, 13, 9, 'y'); c.line(4, 8, 12, 8, 'y'); c.disc(11, 8, 1, 'w')
    c.line(3, 12, 13, 12, 'w')

@J("j_walkie_talkie", "WLK")
def _(c):
    c.rect(4, 4, 12, 17, 'd'); c.rect(10, 0, 11, 4, 'K')
    c.rect(5, 5, 11, 9, 'l'); for_y = [11, 13, 15]
    for y in for_y:
        c.line(5, y, 11, y, 'K')
    c.txt(6, 6, "4", 'E')

@J("j_selzer", "SEL")
def _(c):
    c.poly([(5, 3), (11, 3), (12, 6), (12, 17), (4, 17), (4, 6)], 'c')
    c.rect(6, 0, 10, 3, 'G'); c.rect(4, 9, 12, 12, 'b')
    for x, y in ((6, 6), (9, 14), (7, 15), (10, 7)):
        c.px(x, y, 'w')

@J("j_castle", "CST")
def _(c):
    c.rect(2, 6, 14, 17, 'g')
    for x in (2, 6, 10, 14):
        c.rect(x - (0 if x == 2 else 1), 4, x + (1 if x != 14 else 0), 6, 'g')
    c.rect(1, 2, 4, 7, 'G'); c.rect(12, 2, 15, 7, 'G')
    c.rect(6, 12, 10, 17, 'N'); c.disc(8, 12, 2, 'N')
    c.px(4, 9, 'K'); c.px(12, 9, 'K'); c.line(8, 0, 8, 4, 'K'); c.rect(9, 0, 11, 1, 'r')

@J("j_smiley", "SML")
def _(c):
    c.disc(8, 9, 7, 'y')
    c.rect(5, 6, 6, 8, 'K'); c.rect(10, 6, 11, 8, 'K')
    c.line(5, 13, 11, 13, 'K'); c.px(4, 12, 'K'); c.px(12, 12, 'K')

@J("j_campfire", "CMP")
def _(c):
    c.line(2, 16, 14, 13, 'N'); c.line(2, 13, 14, 16, 'N'); c.line(2, 15, 14, 14, 'n')
    c.poly([(8, 1), (13, 8), (12, 13), (4, 13), (3, 8), (6, 5)], 'r')
    c.poly([(8, 5), (11, 10), (10, 13), (6, 13), (5, 10)], 'o')
    c.poly([(8, 8), (9, 12), (7, 12)], 'y')
