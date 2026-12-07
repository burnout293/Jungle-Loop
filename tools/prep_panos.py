"""(0.86) The « Panos »: the great pieces of scenery behind the floor (his word of 06/12/2026, « Pano », with the
option « porteur » for those the platforms may stand in front of). Made ready from PixelLab's pictures
(../Archives/Jungle-Loop/propositions/0.85/cascades) so that no edge is cut straight (his absolute rule):

  pano-heights-piton.png      Piliers A, the pinnacle and its waterfall (porteur)
  pano-heights-ile.png        Piliers B, the floating island (free-standing)
  pano-dungeon-gargouille.png Donjon A, the gargoyle spitting water (free-standing)
  pano-dungeon-chevalier.png  Donjon C, the chained knight, without a waterfall (free-standing)

The heights' two stand in a sea of clouds drawn up to the picture's sides: the clouds are kept whole at the foot
of what stands in them, and fall away towards the sides in rounded puffs, outlined like the clouds' own tops.
(07/12) « Peux y avoir une pano sans continuation »: the gargoyle is a shrine standing alone, whole on the
screen: its frieze laid straight on its two pillars (the arches that led to the next bays taken out, and what
was left of them outside the pillars, but for the moss), a stretch of its falling water taken out so it stands
lower, its foot on the floor (the floor's own bricks left out).

    python tools/prep_panos.py          (then tools/find_falls.py: their water flows)
"""
import pathlib
import random

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent.parent
SRC = HERE.parent / 'Archives' / 'Jungle-Loop' / 'propositions' / '0.85' / 'cascades'
OUT = HERE / 'assets' / 'img'


def lum(a):
    return 0.3 * a[..., 0] + 0.59 * a[..., 1] + 0.11 * a[..., 2]


def load(name):
    return np.array(Image.open(SRC / name).convert('RGBA')).astype(np.int32)


def crop(a):
    ys, xs = np.nonzero(a[..., 3] > 0)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def is_cloud(a):
    """The clouds: pale, a little green-blue, never saturated."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (a[..., 3] > 0) & (lum(a) > 150) & (g >= r) & (b >= r - 6) & (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b) < 60)


def puff_clouds(a, band_top, seed, margin=26):
    """The sea of clouds along the bottom: whole where something stands in it, then rounded puffs lower and lower
    out to the sides, where nothing is left. band_top: the clouds' highest row (picture's rows)."""
    rnd = random.Random(seed)
    H, W = a.shape[:2]
    cloud = is_cloud(a)
    band = H - band_top
    # what stands in the clouds: the columns of the band holding anything that is not cloud
    solid = ((a[band_top:, :, 3] > 0) & ~cloud[band_top:]).sum(0) > 4
    cols = np.nonzero(solid)[0]
    left, right = (cols.min() - margin, cols.max() + margin) if len(cols) else (W // 2 - 40, W // 2 + 40)
    allowed = np.zeros(W)
    allowed[max(0, left):min(W, right) + 1] = band + 4
    for side, start, step in [(-1, left, -1), (1, right, 1)]:
        x = start
        h = band * 0.9
        while 0 <= x < W and h > 6:
            r = rnd.randint(13, 20)
            cx = x + step * r * 0.7
            for xx in range(max(0, int(cx - r)), min(W, int(cx + r) + 1)):
                dx = xx - cx
                if abs(dx) <= r:
                    allowed[xx] = max(allowed[xx], h - r + (r * r - dx * dx) ** 0.5)
            x = int(cx + step * r * 0.55)
            h *= rnd.uniform(0.58, 0.68)
    for x in range(W):                                   # nothing left at the picture's two sides: never cut there
        allowed[x] = min(allowed[x], max(0, min(x, W - 1 - x) - 2) * 1.5)
    # the clouds' outline: the colour of their tops where they are left whole
    tops = []
    for x in range(max(0, left), min(W, right)):
        ys = np.nonzero(cloud[band_top - 8:, x])[0]
        if len(ys):
            tops.append(tuple(a[band_top - 8 + ys[0], x, :3]))
    edge = np.array(max(set(tops), key=tops.count) if tops else (150, 190, 190))
    shade = np.clip(edge + (np.array([235, 247, 243]) - edge) * 0.45, 0, 255)
    out = a.copy()
    for x in range(W):
        lim = H - int(round(allowed[x]))
        if lim <= band_top - 10:
            continue                                     # whole here
        col = cloud[:, x]
        for y in range(band_top - 10, H):
            if y < lim and col[y]:
                out[y, x, 3] = 0                          # above the puff: gone
        # the puff's own edge, as the clouds draw theirs: an outline, then a lighter row
        if lim < H and col[min(H - 1, lim)]:
            out[lim, x, :3] = edge
            out[lim, x, 3] = 255
            if lim + 1 < H:
                out[lim + 1, x, :3] = shade
    # a pixel of outline alone at a step between two columns: fill it so the edge stays closed
    for x in range(1, W - 1):
        lim, nl = H - int(round(allowed[x])), H - int(round(allowed[x + 1]))
        if lim > band_top - 10 and nl > band_top - 10 and abs(lim - nl) > 1:
            lo, hi = sorted((lim, nl))
            xx = x if lim > nl else x + 1                  # the lower one's side climbs to the higher one
            for y in range(lo, hi):
                if y < H and cloud[y, xx]:
                    out[y, xx, :3] = edge
                    out[y, xx, 3] = 255
    return out


def break_sides(a, seed, course=8, deepest=18):
    """A wall's two sides broken stone by stone: each course of the masonry loses a few pixels, more towards the
    top, so the piece ends as a ruin and never on a straight line. Outlined in the darkest blue."""
    rnd = random.Random(seed)
    H, W = a.shape[:2]
    out = a.copy()
    ink = np.array([12, 13, 26])
    cut = np.zeros((H, 2), int)
    for y0 in range(0, H, course):
        for s in range(2):
            up = 1 - y0 / H                              # deeper bites high up
            cut[y0:y0 + course, s] = rnd.randint(0, int(4 + deepest * up)) // 2 * 2
    for y in range(H):
        for s, (x0, step) in enumerate([(0, 1), (W - 1, -1)]):
            n = cut[y, s]
            for k in range(n):
                out[y, x0 + step * k, 3] = 0
            x = x0 + step * n
            if 0 <= x < W and out[y, x, 3] > 0:
                out[y, x, :3] = ink
                if y + 1 < H and cut[min(H - 1, y + 1), s] > n:   # the stone's underside, where the next course bites deeper
                    pass
    for y in range(1, H):                                # the tops of the bites: their edge in ink too
        for s, (x0, step) in enumerate([(0, 1), (W - 1, -1)]):
            a0, a1 = cut[y - 1, s], cut[y, s]
            if a1 < a0:                                  # a stone sticking out under a deeper bite: its top
                for k in range(a1, a0):
                    x = x0 + step * k
                    if out[y, x, 3] > 0:
                        out[y, x, :3] = ink
            elif a1 > a0:                                # a deeper bite under a stone: that stone's underside
                for k in range(a0, a1):
                    x = x0 + step * k
                    if out[y - 1, x, 3] > 0:
                        out[y - 1, x, :3] = ink
    return out


def shrine(a, frieze=22, arches=62, water=(226, 248), foot=316, pillars=(49, 291)):
    """The gargoyle's wall made a shrine standing alone (rows of the 341 x 341 picture): its frieze straight on the
    wall under the arches, a stretch of the water column out, nothing under its foot. Under the frieze, outside
    the pillars, only the moss is left; the stone cut there is outlined in ink."""
    rows = list(range(0, frieze)) + list(range(arches, water[0])) + list(range(water[1], foot))
    out = a[rows].copy()
    H, W = out.shape[:2]
    ink = np.array([12, 13, 26])
    cap = frieze + 30                                    # down to the pillars' capitals
    for y in range(frieze, min(H, cap)):
        for x in list(range(0, pillars[0])) + list(range(pillars[1] + 1, W)):
            r, g, b = out[y, x, :3]
            if out[y, x, 3] > 0 and not (g > r + 12 and g > b):
                out[y, x, 3] = 0
    keep = out[..., 3] > 0                               # every stone left at a cut: its edge in ink
    for y in range(frieze, min(H, cap)):
        for x in range(1, W - 1):
            if keep[y, x] and (not keep[y, x - 1] or not keep[y, x + 1]):
                r, g, b = out[y, x, :3]
                if not (g > r + 12 and g > b):
                    out[y, x, :3] = ink
    for y in range(H):                                   # the frieze's two ends (its coping cut by the picture)
        xs = np.nonzero(out[y, :, 3] > 0)[0]
        if y < frieze and len(xs):
            out[y, xs[0], :3] = ink
            out[y, xs[-1], :3] = ink
    return out


def save(a, name):
    Image.fromarray(a.astype(np.uint8), 'RGBA').save(OUT / (name + '.png'))
    print(name, a.shape[1], 'x', a.shape[0])


def band_top_of(a):
    """The clouds' highest row: the first row from the bottom up where, on the picture's outer quarters, clouds
    no longer fill most of it."""
    H, W = a.shape[:2]
    cloud = is_cloud(a)
    sides = np.concatenate([cloud[:, :W // 4], cloud[:, -W // 4:]], 1)
    y = H - 1
    while y > 0 and sides[y].mean() > 0.12:
        y -= 1
    return y + 1


for src, name, seed in [('piliers-A-piton-cascade.png', 'pano-heights-piton', 7), ('piliers-B-ile-flottante.png', 'pano-heights-ile', 11)]:
    a = crop(load(src))
    save(crop(puff_clouds(a, band_top_of(a), seed)), name)
save(crop(shrine(load('donjon-A-gargouille.png'))), 'pano-dungeon-gargouille')
save(crop(load('donjon-C-chevalier-sans-cascade.png')), 'pano-dungeon-chevalier')
