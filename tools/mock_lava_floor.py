"""(0.84) Mock-up of the lava floor chosen on 05/12 (DA « A · orgues de basalte », lava over the top), at the
game's scale, with its foreground silhouettes (his rule of 05/12: every floor comes with silhouettes of its own
theme in front of the play).

- The floor (PixelLab, assets/src/lave-084/sol-A-lave-dessus.png): the dark backdrop above the lava is made
  transparent from the top edge down (flood fill over the dark, grey pixels), so the lava's bubbling top
  stays uneven, never a straight cut -> assets/src/lave-084/sol-A-lave-dessus-cut.png.
- The silhouettes, drawn like the other sceneries' (art.gd: one colour, two depths, rows FORE_W wide that tile):
  low, broken basalt columns with flat hexagon tops over a rubble band, their top edge lit orange by the lava;
  high, the cave's rough ceiling with basalt prisms hanging from it.
- The backdrop is the dungeon's, warmed: the lava scenery has none yet.

  python tools/mock_lava_floor.py OUT.png
"""
import math
import pathlib
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets/src/lave-084/sol-A-lave-dessus.png'
CUT = ROOT / 'assets/src/lave-084/sol-A-lave-dessus-cut.png'
FORE_W = 640
VW, VH, PIXEL = 569, 320, 2.25


def h01(i, s):
    x = math.sin(i * 127.1 + s * 311.7) * 43758.5453
    return x - math.floor(x)


def cut_floor():
    a = np.array(Image.open(SRC).convert('RGBA'))
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(int)
    dark = (rgb.max(2) < 70) & (rgb.max(2) - rgb.min(2) < 22)
    seen = np.zeros((h, w), bool)
    q = deque((0, x) for x in range(w) if dark[0, x])
    for _, x in q:
        seen[0, x] = True
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, (x + dx) % w
            if 0 <= ny < h and not seen[ny, nx] and dark[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    a[seen, 3] = 0
    a[:24, 3] = 0                                   # (the embers floating in the backdrop)
    top = next(y for y in range(h) if (a[y, :, 3] > 0).mean() > 0.5)
    a = a[max(0, top - 8):]
    Image.fromarray(a).save(CUT)
    return Image.fromarray(a), top - max(0, top - 8)


def low_row(colour, rim, seed, peak):
    c = Image.new('RGBA', (FORE_W, peak), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    prof = [0] * FORE_W
    for i in range(46):                             # rubble band
        cx, r = h01(i, seed) * FORE_W, 3 + h01(i, seed + 1) * peak * 0.28
        for x in range(int(cx - r), int(cx + r) + 1):
            dx = x - cx
            if abs(dx) <= r:
                prof[x % FORE_W] = max(prof[x % FORE_W], int(math.sqrt(r * r - dx * dx) * 0.7))
    for i in range(6):                              # broken basalt columns, flat hexagon caps
        cx = int((i + 0.15 + h01(i, seed + 2) * 0.7) * FORE_W / 6)
        for k in range(1 + int(h01(i, seed + 6) * 3)):      # in clumps of 1 to 3
            w = 9 + int(h01(i * 5 + k, seed + 3) * 7)
            hh = int(peak * (0.4 + 0.6 * h01(i * 5 + k, seed + 4)))
            x0 = cx + k * (w - 1) - w
            slope = (h01(i * 5 + k, seed + 7) - 0.5) * 1.4      # broken across, never flat
            for x in range(x0, x0 + w):
                jag = int(h01(x, seed + 8) * 2)
                prof[x % FORE_W] = max(prof[x % FORE_W], hh - int(abs(slope) * ((x - x0) if slope > 0 else (x0 + w - 1 - x))) - jag)
    for x in range(FORE_W):
        hh = min(peak, max(4, prof[x]))
        d.line([(x, peak - hh), (x, peak)], fill=colour)
        if rim:
            d.point((x, peak - hh), fill=rim)
    return c


def high_row(colour, seed, peak):
    c = Image.new('RGBA', (FORE_W, peak), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    for x in range(FORE_W):                         # the ceiling's rough underside
        hh = 6 + int(4 * h01(x // 4, seed) + 3 * math.sin(x * 0.05 + seed))
        d.line([(x, 0), (x, hh)], fill=colour)
    for i in range(11):                             # basalt prisms hanging down, their tips broken to a slant, some by two
        cx = int((i + h01(i, seed + 1)) * FORE_W / 11)
        for k in range(1 + int(h01(i, seed + 2) * 2)):
            w = 6 + int(h01(i * 3 + k, seed + 3) * 6)
            ln = 8 + int(h01(i * 3 + k, seed + 4) * (peak - 10))
            x0 = cx + k * w
            slope = 0.5 + h01(i * 3 + k, seed + 5) * 1.2           # a broken tip, slanted to a point
            side = h01(i * 3 + k, seed + 6) > 0.5
            for x in range(x0, x0 + w):
                t = (x - x0) if side else (x0 + w - 1 - x)
                d.line([(x % FORE_W, 0), (x % FORE_W, ln - 1 - int(t * slope))], fill=colour)
    return c


def tile_row(canvas, row, y, shift):
    x = -(shift % FORE_W)
    while x < canvas.width:
        canvas.alpha_composite(row, (x, y))
        x += FORE_W


def frame(floor, lip, top, label, font):
    bg = Image.open(ROOT / 'assets/img/dungeon-bg.png').convert('RGBA')
    warm = np.array(bg).astype(float)
    warm[..., 0] = np.clip(warm[..., 0] * 1.25 + 18, 0, 255)
    warm[..., 1] *= 0.72
    warm[..., 2] *= 0.55
    p = Image.fromarray(warm.astype(np.uint8)).resize((VW, VH), Image.NEAREST)
    x = -40
    while x < VW:
        p.alpha_composite(floor, (x, top - lip))
        x += floor.width
    hero = Image.open(ROOT / 'assets/img/hero-body.png').convert('RGBA')
    p.alpha_composite(hero, (150, top - 110 - hero.height))              # in the air: the floor is deadly
    plat = Image.open(ROOT / 'assets/img/dungeon-platform.png').convert('RGBA')
    p.alpha_composite(plat, (120, top - 110))
    tile_row(p, high_row((36, 13, 13, 255), 5, 40), 0, 30)
    tile_row(p, high_row((12, 6, 8, 255), 9, 52), 0, 200)
    tile_row(p, low_row((36, 13, 13, 255), (160, 52, 18, 255), 11, 38), VH - 38, 60)
    tile_row(p, low_row((12, 6, 8, 255), (255, 122, 26, 255), 31, 54), VH - 54, 300)
    p = p.resize((1280, 720), Image.NEAREST)
    o = Image.new('RGBA', (1280, 770), (0, 0, 0, 255))
    o.alpha_composite(p, (0, 50))
    ImageDraw.Draw(o).text((16, 8), label, font=font, fill=(255, 220, 120))
    return o


def main():
    floor, lip = cut_floor()
    font = ImageFont.truetype(str(ROOT / 'assets/fonts/Fredoka-Variable.ttf'), 28)
    a = frame(floor, lip, 280, 'A · lave dessus — vue normale (sol à sa hauteur), Pépito sur une plateforme', font)
    b = frame(floor, lip, 170, 'A · lave dessus — vue profonde (fond de pente, trou)', font)
    o = Image.new('RGB', (1280, 1550), (0, 0, 0))
    o.paste(a.convert('RGB'), (0, 0))
    o.paste(b.convert('RGB'), (0, 780))
    o.save(sys.argv[1])
    print(CUT.name, floor.size, '->', sys.argv[1])


if __name__ == '__main__':
    main()
