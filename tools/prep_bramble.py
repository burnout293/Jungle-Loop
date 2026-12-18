"""The forest's brambles (19/12), from the PixelLab pictures.

    python tools/prep_bramble.py <folder of the tries>

Writes assets/img/bramble.png (3 clumps side by side, standing on their frame's foot) and
assets/img/bramble-tuft.png (4 tufts side by side, hanging from their frame's top).
"""
import colorsys
import sys
from pathlib import Path
from PIL import Image

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "assets" / "img"

def lit(r, g, b):
    """The vines as purple as the hedgehogs (the pictures come too dark to be seen in time), their outline kept."""
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if v < 0.13 or s < 0.28:                        # the outline, the thorns
        return (r, g, b)
    if 0.6 < h < 0.95:                              # the vines
        h, s, v = h + (0.83 - h) * 0.6, min(1, s * 1.05), min(1, v * 1.75 + 0.03)
    else:                                           # the leaves
        v = min(1, v * 1.5)
    return tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v))

def solid(im):
    """Every pixel fully there or not at all."""
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (*lit(r, g, b), 255) if a >= 128 else (0, 0, 0, 0)
    a = im.getchannel("A")
    return im.crop(a.getbbox())

def sheet(names, foot):
    ims = [solid(Image.open(SRC / (n + ".png"))) for n in names]
    w = max(i.width for i in ims) + 2
    h = max(i.height for i in ims) + (1 if foot else 0)
    out = Image.new("RGBA", (w * len(ims), h), (0, 0, 0, 0))
    for k, i in enumerate(ims):
        out.paste(i, (k * w + (w - i.width) // 2, h - i.height if foot else 0))
    return out

b = sheet(["c0", "c6", "c1"], True)
b.save(OUT / "bramble.png")
t = sheet(["h0", "h10", "h32", "h35"], False)
t.save(OUT / "bramble-tuft.png")
branch = Image.open(OUT / "branch-forest.png").convert("RGBA")   # the walkway's moss alone, over a tuft's flat top
px = branch.load()
for y in range(branch.height):
    for x in range(branch.width):
        r, g, b_, a = px[x, y]
        if a < 128 or g < r * 1.12 or g < b_ * 1.3 or y > 20:
            px[x, y] = (0, 0, 0, 0)
branch.save(OUT / "branch-moss.png")
print("bramble", b.size, "tuft", t.size)
