# Replays logged draw calls into PNG screenshots (approximate MicroLua look).
import sys, os, glob
from PIL import Image, ImageDraw, ImageFont
root = sys.argv[1]
font = ImageFont.load_default()
cache = {}
def img(path, scale=None):
    k = (path, scale)
    if k not in cache:
        im = Image.open(os.path.join(root, path)).convert("RGBA")
        if scale: im = im.resize(scale, Image.NEAREST)
        cache[k] = im
    return cache[k]
def col(s): return tuple(int(v) for v in s.split(","))
def render(txt):
    scr = {0: Image.new("RGBA", (256, 192), (0,0,0,255)), 1: Image.new("RGBA", (256, 192), (0,0,0,255))}
    for line in open(txt, encoding="utf-8").read().split("\n"):
        if not line: continue
        p = line.split("|")
        t = p[0]
        if t == "T":
            s, x, y, a, c = int(p[1]), int(p[2]), int(p[3]), int(p[4]), col(p[5])
            text = "|".join(p[6:])
            layer = Image.new("RGBA", (256, 192), (0,0,0,0))
            d = ImageDraw.Draw(layer)
            for i, ch in enumerate(text):
                d.text((x + i*6, y - 2), ch, fill=c + (255,), font=font)
            if a < 100:
                al = layer.split()[3].point(lambda v: v * a // 100); layer.putalpha(al)
            scr[s].alpha_composite(layer)
        elif t in ("F", "R", "L"):
            s, x0, y0, x1, y1, a, c = int(p[1]), int(p[2]), int(p[3]), int(p[4]), int(p[5]), int(p[6]), col(p[7])
            layer = Image.new("RGBA", (256, 192), (0,0,0,0))
            d = ImageDraw.Draw(layer)
            A = 255 if a >= 100 else int(255 * a / 100)
            xa, xb = sorted((x0, x1)); ya, yb = sorted((y0, y1))
            if t == "F": d.rectangle([xa, ya, xb - 1, yb - 1], fill=c + (A,))
            elif t == "R": d.rectangle([xa, ya, xb, yb], outline=c + (A,))
            else: d.line([x0, y0, x1, y1], fill=c + (A,))
            scr[s].alpha_composite(layer)
        elif t == "B":
            s, x, y, a, path = int(p[1]), int(p[2]), int(p[3]), int(p[4]), p[5]
            sx, sy, w, h, mir, tint = int(p[6]), int(p[7]), int(p[8]), int(p[9]), p[10] == "1", p[11]
            scale = (256, 194) if "mainmenubg" in path else None
            im = img(path, scale)
            if w > 0: im = im.crop((sx, sy, sx + w, sy + h))
            if mir: im = im.transpose(Image.FLIP_TOP_BOTTOM)
            if tint:
                tc = col(tint); r, g, b, al = im.split()
                r = r.point(lambda v: v * tc[0] // 255); g = g.point(lambda v: v * tc[1] // 255); b = b.point(lambda v: v * tc[2] // 255)
                im = Image.merge("RGBA", (r, g, b, al))
            if a < 100:
                al = im.split()[3].point(lambda v: v * a // 100); im = im.copy(); im.putalpha(al)
            layer = Image.new("RGBA", (256, 192), (0,0,0,0))
            layer.paste(im, (x, y), im)
            scr[s].alpha_composite(layer)
    out = Image.new("RGBA", (256, 192*2 + 8), (20,20,20,255))
    out.paste(scr[1], (0, 0)); out.paste(scr[0], (0, 200))
    return out.resize((512, (192*2 + 8)*2), Image.NEAREST)
for f in sorted(glob.glob(os.path.join(root, "tests/shots/*.txt")) + glob.glob(os.path.join(root, "tests/shots/anim/*.txt"))):
    render(f).save(f[:-4] + ".png")
    print("wrote", f[:-4] + ".png")
