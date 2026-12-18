"""The forest's bouncing mushroom (19/12), from the PixelLab pictures.

    python tools/prep_shroom.py

assets/src/foret-090/champignon/m3.png -> assets/img/shroom.png: 3 frames side by side standing on their foot (as it
is, pressed down, stretched up as it throws him), made by moving whole rows: no blurred pixel.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
im = Image.open(ROOT / "assets/src/foret-090/champignon/m3.png").convert("RGBA")
im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
im = im.crop(im.getbbox())
W, H = im.width + 8, im.height + 5

def rows(keep, dx):
    """The picture with only the rows `keep`, each widened by `dx` pixels (its middle column repeated)."""
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    y = H - len(keep)
    for k in keep:
        r = im.crop((0, k, im.width, k + 1))
        bb = r.getbbox()
        if bb:
            half = im.width // 2
            w = im.width + dx
            x0 = (W - w) // 2
            if dx >= 0:
                out.paste(r.crop((0, 0, half, 1)), (x0, y))
                for d in range(dx):
                    out.paste(r.crop((half, 0, half + 1, 1)), (x0 + half + d, y))
                out.paste(r.crop((half, 0, im.width, 1)), (x0 + half + dx, y))
            else:
                cut = -dx
                out.paste(r.crop((0, 0, half - cut // 2, 1)), (x0, y))
                out.paste(r.crop((half + cut - cut // 2, 0, im.width, 1)), (x0 + half - cut // 2, y))
        y += 1
    return out

n = im.height
flat = [k for k in range(n) if k % 3 != 1]           # two rows of three: pressed down
tall = sorted(list(range(n)) + [6, 10, 14, n - 4])   # a few rows twice: stretched
sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
for i, f in enumerate((rows(list(range(n)), 0), rows(flat, 6), rows(tall, -4))):
    sheet.paste(f, (W * i, 0))
sheet.save(ROOT / "assets/img/shroom.png")
print("shroom", sheet.size, "cap", im.size)
