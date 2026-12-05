"""(0.84) The lava floor's kit (his rule of 05/12: a deep picture, and pieces that all chain: hole, start / end,
3 flats at least, slope; foreground silhouettes of the same theme), from the PixelLab pictures kept in
assets/src/lave-084/kit-*.png (344 x 192, DA « A · orgues de basalte », lava over the top, chosen on 05/12).

Each piece:
- its dark backdrop is made transparent from the top edge down (flood fill over the dark, greyish pixels, never through the near-black outlines;
  the hole's chasm too, so the scenery shows through the hole), then the specks left floating above the
  surface (embers) are cleared, column by column: the lava's bubbling top stays uneven, never cut straight;
- its two ends are the same strip of basalt (T, SEAM*2 columns from the middle of the first flat): its
  right end is T's left half, its left end T's right half, each sewn into the piece along the path where
  the two pictures differ least (a min-cost cut, mostly down a gap between columns), and raised or lowered
  to the piece's own lava height there. The start's left end and the end's right end take a strip of
  the start's own cool ash instead (C), so they meet the ground without lava. Any end followed by any start is T again: no seam line, ever
  (05/12: a dithered fade showed as a dotted band);
- written to assets/img/lava-kit-<name>.png; the end and the downhill slope are the start and the uphill
  slope mirrored.

The silhouettes in front (tools/mock_lava_floor.py's rows) are written to assets/img/lava-fore-*.png.

Every piece's top, left and right (where the lava's surface meets its edges), and the hole's lavafalls (their
x ranges, 0-1) are printed, for scripts/lava_kit.gd.

  python tools/prep_lava_kit.py
"""
import pathlib
import sys
from collections import deque

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
import mock_lava_floor as mock  # noqa: E402

SRC = ROOT / 'assets/src/lave-084'
OUT = ROOT / 'assets/img'
CROP = 14            # rows taken off the top (only backdrop there)
SEAM = 30            # columns of each end that become the shared strip
T_AT = 150           # where the shared strip is taken from, in the first flat
COOL_AT = 30         # and the cool one (the start's ash, before the lava; the end's is its mirror)
PIECES = [('plat-1', 'kit-plat-1', False), ('plat-2', 'kit-plat-2', False), ('plat-3', 'kit-plat-3', False),
          ('trou', 'kit-trou', False), ('debut', 'kit-debut', False), ('fin', 'kit-debut', True),
          ('montee', 'kit-pente', False), ('descente', 'kit-pente', True)]


def keyed(path):
    a = np.array(Image.open(path).convert('RGBA'))
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(int)
    # the backdrop's dark greys, but never the near-black outlines: they close the rock, whose shadows
    # share the backdrop's colour (the start's cool basalt was eaten through them)
    dark = (rgb.max(2) < 56) & (rgb.max(2) >= 12) & (rgb.max(2) - rgb.min(2) < 26)
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        if dark[0, x]:
            seen[0, x] = True
            q.append((0, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and dark[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    a[seen, 3] = 0
    for x in range(w):                         # specks floating above the surface: up to its first solid run
        col = a[:, x, 3] > 0
        y = 0
        while y < h - 4 and not col[y:y + 4].all():
            y += 1
        a[:y, x, 3] = 0
    return a[CROP:]


def surface(a, x):
    col = a[:, x, 3] > 0
    return int(np.argmax(col)) if col.any() else -1


def shifted(strip, dy, h):
    """The strip moved down dy rows (up if negative), h rows tall; rows it leaves empty at the bottom are its
    own bottom rows mirrored (the lava's glow, behind the silhouettes)."""
    out = np.zeros((h, strip.shape[1], 4), np.uint8)
    for y in range(h):
        v = y - dy
        if v >= strip.shape[0]:
            v = 2 * strip.shape[0] - 1 - v
        if 0 <= v < strip.shape[0]:
            out[y] = strip[v]
    return out


def cut_path(cost, lo, hi):
    """The vertical path (one column a row, moving at most one a row) of least total cost, between columns lo
    and hi (inclusive)."""
    h, w = cost.shape
    acc = np.full((h, w), np.inf)
    acc[0, lo:hi + 1] = cost[0, lo:hi + 1]
    back = np.zeros((h, w), int)
    for y in range(1, h):
        for x in range(lo, hi + 1):
            best, bx = np.inf, x
            for dx in (-1, 0, 1):
                px = x + dx
                if lo <= px <= hi and acc[y - 1, px] < best:
                    best, bx = acc[y - 1, px], px
            acc[y, x] = best + cost[y, x]
            back[y, x] = bx
    path = [0] * h
    path[-1] = int(np.argmin(acc[-1, lo:hi + 1])) + lo
    for y in range(h - 1, 0, -1):
        path[y - 1] = back[y, path[y]]
    return path


def sew(a, strip, at_right):
    """The piece with its right (or left) SEAM columns becoming `strip`, cut along the cheapest path."""
    h, w = a.shape[:2]
    x0 = w - SEAM if at_right else 0
    mine = a[:, x0:x0 + SEAM].astype(int)
    theirs = strip.astype(int)
    cost = (np.abs(mine[..., :3] - theirs[..., :3]).sum(2) * ((mine[..., 3] > 0) | (theirs[..., 3] > 0))
            + 400 * ((mine[..., 3] > 0) != (theirs[..., 3] > 0)))
    pure = SEAM // 3                           # the outer third is the strip alone: the join itself
    path = cut_path(cost.astype(float), 0, SEAM - pure - 1) if at_right else cut_path(cost.astype(float), pure, SEAM - 1)
    out = a.copy()
    for y in range(h):
        if at_right:
            out[y, x0 + path[y]:] = strip[y, path[y]:]
        else:
            out[y, :path[y] + 1] = strip[y, :path[y] + 1]
    return out


def falls(a):
    """The hole's lavafalls: the lava's columns low in the picture, in the middle half."""
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(int)
    lava = ((rgb[..., 0] - rgb[..., 2]) > 80) & (rgb[..., 0] > 150) & (a[..., 3] > 0)
    low = lava[h // 2:h - 20].mean(0)
    xs = [x for x in range(w // 4, 3 * w // 4) if low[x] > 0.5]
    runs = []
    for x in xs:
        if runs and x == runs[-1][1] + 1:
            runs[-1][1] = x
        else:
            runs.append([x, x])
    runs = [r for r in runs if r[1] - r[0] >= 4]
    return [(round((r[0] - 2) / w, 3), round((r[1] + 3) / w, 3)) for r in runs]


def main():
    src = {}
    for name, f, flip in PIECES:
        a = keyed(SRC / (f + '.png'))
        src[name] = a[:, ::-1].copy() if flip else a
    flat = src['plat-1']
    T = flat[:, T_AT:T_AT + 2 * SEAM]
    t_top = surface(T, SEAM)
    C = src['debut'][:, COOL_AT:COOL_AT + 2 * SEAM]          # the cool end's own strip: ash, no lava
    c_top = surface(C, SEAM)
    for name, _, _ in PIECES:
        a = src[name]
        h, w = a.shape[:2]
        left, right = surface(a, 1), surface(a, w - 2)
        L, lt = (C, c_top) if name == 'debut' else (T, t_top)
        R, rt = (C, c_top) if name == 'fin' else (T, t_top)
        a = sew(a, shifted(L[:, SEAM:], left - lt, h), False)
        a = sew(a, shifted(R[:, :SEAM], right - rt, h), True)
        Image.fromarray(a).save(OUT / f'lava-kit-{name}.png')
        extra = ('  falls ' + str(falls(a))) if name == 'trou' else ''
        print(f'{name:9s} {w}x{h}  edge left {left} right {right}{extra}')
    # (the game's own silhouettes' heights, art.gd: 22 and 30 low, 24 and 30 high; taller, the low ones hid
    # the floor line, 40 pixels over the bottom of the screen)
    rows = {
        'low-far': mock.low_row((36, 13, 13, 255), (160, 52, 18, 255), 11, 22),
        'low-near': mock.low_row((12, 6, 8, 255), (255, 122, 26, 255), 31, 30),
        'high-far': mock.high_row((36, 13, 13, 255), 5, 24),
        'high-near': mock.high_row((12, 6, 8, 255), 9, 30),
    }
    for k, im in rows.items():
        im.save(OUT / f'lava-fore-{k}.png')
    print('silhouettes:', ', '.join(rows))


if __name__ == '__main__':
    main()
