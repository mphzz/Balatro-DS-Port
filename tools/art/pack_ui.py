"""Shrink the UI textures' VRAM footprint (DS textures are padded to powers of two).

 - sprites/ui/hud_merged.png: the HUD panel pre-composited the way the game used
   to draw it every frame (grey fill + hudbackground at 50% + hud), so one
   80x192 texture replaces two.
 - sprites/ui/moreui_packed.png: the 7 shop-sign/frame cells (76x35) of
   moreui.png re-laid 3 per row (228x105 -> 256x128 texture instead of 1024x64).
Usage: python3 tools/art/pack_ui.py <project dir>"""
import os, sys
from PIL import Image

def make(proj):
    ui = os.path.join(proj, "sprites", "ui")
    hud = Image.open(os.path.join(ui, "hud.png")).convert("RGBA")
    bg = Image.open(os.path.join(ui, "hudbackground.png")).convert("RGBA")
    base = Image.new("RGBA", hud.size, (52, 52, 52, 255))
    half = bg.copy()
    half.putalpha(bg.getchannel("A").point(lambda a: a // 2))
    base.alpha_composite(half)
    base.alpha_composite(hud)
    base.save(os.path.join(ui, "hud_merged.png"), optimize=True)

    more = Image.open(os.path.join(ui, "moreui.png")).convert("RGBA")
    W, H, N, PER = 76, 35, 7, 3
    out = Image.new("RGBA", (W * PER, H * ((N + PER - 1) // PER)), (0, 0, 0, 0))
    for f in range(N):
        cell = more.crop((f * W, 0, f * W + W, H))
        out.paste(cell, ((f % PER) * W, (f // PER) * H))
    out.save(os.path.join(ui, "moreui_packed.png"), optimize=True)

    # ---- one shared UI sheet (one texture + one palette instead of five).
    # The DS ran into a cap of roughly 32 live pictures, so fewer is better.
    atlas = Image.new("RGBA", (256, 232), (0, 0, 0, 0))
    atlas.paste(out, (0, 0))                                   # shop cells: (0,0), 76x35, 3 per row
    tut = Image.open(os.path.join(ui, "ui.png")).convert("RGBA")
    for c in range(10):                                        # ui cells: (0,105), 96x16, 2 per row
        cell = tut.crop((c * 96, 0, c * 96 + 96, 16))
        atlas.paste(cell, ((c % 2) * 96, 105 + (c // 2) * 16))
    atlas.paste(Image.open(os.path.join(ui, "blinduibox.png")).convert("RGBA"), (0, 185))   # 76x46
    atlas.paste(Image.open(os.path.join(ui, "blindui.png")).convert("RGBA"), (76, 185))     # 76x17
    atlas.paste(Image.open(os.path.join(proj, "sprites", "cards", "card.png")).convert("RGBA"), (152, 185))  # 19x28
    atlas.save(os.path.join(ui, "ui_atlas.png"), optimize=True)

    # ---- one sheet per card style: 13 ranks across, suits h,d,s,c down
    pc = os.path.join(proj, "sprites", "cards", "playing_cards")
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import kit
    for suf, name in (("", "faces_classic"), ("_easy", "faces_easy")):
        sheet = Image.new("RGBA", (312, 128), (0, 0, 0, 0))
        for r, l in enumerate("hdsc"):
            sheet.paste(Image.open(os.path.join(pc, "cards_%s%s.png" % (l, suf))).convert("RGBA"), (0, r * 32))
        sheet.save(os.path.join(pc, name + ".png"), optimize=True)
        kit.negative(sheet).save(os.path.join(proj, "sprites", "gen", name + "_n.png"), optimize=True)

if __name__ == "__main__":
    make(sys.argv[1])
