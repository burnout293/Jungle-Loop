# The dungeon's gangway and its cave mushroom (19/12), cut and recoloured from pictures the game already has:
#   python tools/prep_gang.py
# assets/img/walkway.png (one gangway, 121 px long) -> gang.png: its left end (25 px), four middle pieces (20 px: an iron
# band and the planks up to the next one), its right end (12 px, its chain's ring over the last piece), then the clamp alone (11 px), to hang a long one.
# assets/img/shroom.png -> shroom-cave.png: the forest's bouncing mushroom in the dungeon's colours.
import colorsys
from pathlib import Path
from PIL import Image

IMG = Path(__file__).resolve().parent.parent / "assets" / "img"
src = Image.open(IMG / "walkway.png").convert("RGBA")
H = src.height
cuts = [(0, 25), (25, 45), (45, 65), (72, 92), (92, 112), (109, 121), (1, 12)]
out = Image.new("RGBA", (sum(b - a for a, b in cuts), H))
x = 0
for i, (a, b) in enumerate(cuts):
    piece = src.crop((a, 0, b, H))
    if 0 < i < 5:                                    # (the ropes and the chains' ends: only what is at the planks' height)
        piece.paste((0, 0, 0, 0), (0, 0, b - a, 23))
        piece.paste((0, 0, 0, 0), (0, 36, b - a, H))
    out.paste(piece, (x, 0))
    x += b - a
out.save(IMG / "gang.png")

s = Image.open(IMG / "shroom.png").convert("RGBA")
px = s.load()
for y in range(s.height):
    for x in range(s.width):
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        h, sat, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        warm = h < 0.12 or h > 0.9
        if warm and sat > 0.35:                      # the cap: violet
            h, sat, v = 0.73 + (h if h < 0.5 else h - 1) * 0.4, sat * 0.58, v * 0.82
        elif sat > 0.12:                             # its foot and its spots: a pale cold light
            h, sat, v = 0.5, sat * 0.6, v * 0.95
        r, g, b = colorsys.hsv_to_rgb(h % 1, min(1, sat), v)
        px[x, y] = (round(r * 255), round(g * 255), round(b * 255), a)
s.save(IMG / "shroom-cave.png")
