"""(0.83) A gate (dungeon, city) made by PixelLab for the ways from one scenery to the next, made fit to stand
in the game: whole from the floor to above the screen, opaque everywhere (the sceneries meet behind it), and
never cut straight at its sides (his rule of 01/12).

  python tools/fix_gate.py <in.png> <out.png> [--fill=#2c3155,#373b5f,#232846] [--edge=14] [--stone=...]
                           [--tone=0.95,0.88,0.72]

--fill: PixelLab's background removal took out the faces of the stones (the colour it took for the
background): every hole is filled again, stone by stone (each hole one stone: its top row lit, its bottom
rows in shadow).
--edge: each side cut by the canvas gets a finished corner: quoins (corner stones, long and short in turn),
outlined, covering that many columns.
--tone: each channel (red, green, blue) times this, to sit in its scenery (05/12: the dungeon gate seen at an
angle came far bluer than the dungeon: 0.95,0.88,0.72).
"""
import sys
import pathlib
from collections import deque

import numpy as np
from PIL import Image


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)


def fill_stones(img, tones):
    h, w = img.shape[:2]
    hole = img[:, :, 3] == 0
    seen = np.zeros((h, w), bool)
    mid, lit, dark = (rgb(t) for t in tones)
    for y0 in range(h):
        for x0 in range(w):
            if not hole[y0, x0] or seen[y0, x0]:
                continue
            q = deque([(y0, x0)])
            seen[y0, x0] = True
            px = []
            while q:
                y, x = q.popleft()
                px.append((y, x))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < h and 0 <= xx < w and hole[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        q.append((yy, xx))
            ys = [p[0] for p in px]
            top, bot = min(ys), max(ys)
            for y, x in px:
                c = lit if y == top else (dark if y >= bot - 1 and bot - top > 3 else mid)
                img[y, x, :3] = c
                img[y, x, 3] = 255
    return img


def quoins(img, edge, tones, outline):
    """Corner stones down both sides: long and short in turn, each outlined, lit on its top row."""
    h, w = img.shape[:2]
    mid, lit, dark = (rgb(t) for t in tones)
    ink = rgb(outline)
    y = 0
    k = 0
    while y < h:
        hh = 11
        for side in (0, 1):
            long_ = (k + side) % 2 == 0
            ww = edge if long_ else edge - 6
            x0 = 0 if side == 0 else w - ww
            for yy in range(y, min(h, y + hh)):
                for xx in range(x0, x0 + ww):
                    border = yy == y or yy == y + hh - 1 or xx == x0 or xx == x0 + ww - 1
                    if border:
                        img[yy, xx, :3] = ink
                    elif yy == y + 1:
                        img[yy, xx, :3] = lit
                    elif yy >= y + hh - 3:
                        img[yy, xx, :3] = dark
                    else:
                        img[yy, xx, :3] = mid
                    img[yy, xx, 3] = 255
        y += hh - 1
        k += 1
    return img


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--'))
    img = np.array(Image.open(args[0]).convert('RGBA'))
    stone = opt.get('stone', '#2c3155,#3d4268,#20243f').split(',')
    if 'fill' in opt:
        img = fill_stones(img, opt['fill'].split(','))
    if 'tone' in opt:
        k = np.array([float(v) for v in opt['tone'].split(',')])
        img[:, :, :3] = np.clip(img[:, :, :3] * k, 0, 255).astype(np.uint8)
    if int(opt.get('edge', 0)) > 0:
        img = quoins(img, int(opt['edge']), stone, opt.get('ink', '#0d0f20'))
    pathlib.Path(args[1]).parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img).save(args[1])
    print(args[1], img.shape[1], 'x', img.shape[0], 'opaque', round(float((img[:, :, 3] > 0).mean()), 3))
