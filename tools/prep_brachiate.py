"""(0.87) The gorilla under the vines, hand over hand (07/12/2026: « il attrape le truc en haut avec une main puis
une autre pour avancer », « comme quand il marche, jambe droite, jambe gauche, mais avec les mains »): its body and
its arm, cut out of PixelLab's lianes/f8 (the side view hanging by one fist), each piece turned beforehand at every
angle the game needs, the pixel-art way (RotSprite: Scale2x three times, then each pixel taken from the nearest
one of the turned picture), so that render.gd only puts them together:

  - its body (all but the raised arm), turned about its shoulder, -24 to 24 degrees;
  - its upper arm (shoulder to elbow), turned about its shoulder; its forearm and fist, about its elbow: every
    direction from -120 to 120 degrees (from straight up, clockwise). The same arm serves for both hands: the far
    one is drawn darker, behind the body.

    python tools/prep_brachiate.py   -> assets/img/mount-gorilla-brachiate.png, meta.json["mounts"]["gorilla-brachiate"]

The seat (where the rider sits): on its leaf cape, mid-back, clear of its near arm's sweep (drawn over him: it is
on our side of him) and under the counters at the top of the screen (the hanging picture had him on its
shoulder, where the arm now goes by his face).
"""
import json
import math
import pathlib

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent.parent
SRC = HERE.parent / 'Archives' / 'Jungle-Loop' / 'propositions' / '0.86' / 'gorille' / 'lianes'
OUT = HERE / 'assets' / 'img'

P = (113.0, 64.0)          # its shoulder (in f8)
E = (108.5, 41.0)          # its elbow
Q = (104.0, 17.0)          # its fist's middle: where it grips
CUT_Y, CUT_X = 60, 98      # the raised arm: above this row, right of this column (its thumb: above row 30, wherever)
RS, RE = 12.0, 7.0         # the shoulder's and the elbow's round ends (so that a turned piece leaves no gap)
BODY = (-24, 24, 2)        # degrees: first, last, step
ARM = (-120, 120, 3)
COLS = 16                  # pictures per row in the sheet
SEAT = (80.0, 86.0)        # where the rider sits (in f8): on its leaf cape


def biggest(m):
    """Its largest 8-connected piece."""
    seen = np.zeros_like(m)
    best = []
    for y0, x0 in zip(*np.nonzero(m)):
        if seen[y0, x0]:
            continue
        stack = [(y0, x0)]
        seen[y0, x0] = True
        comp = []
        while stack:
            y, x = stack.pop()
            comp.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < m.shape[0] and 0 <= xx < m.shape[1] and m[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        stack.append((yy, xx))
        if len(comp) > len(best):
            best = comp
    out = np.zeros_like(m)
    for y, x in best:
        out[y, x] = True
    return out


def scale2x(s):
    h, w = s.shape[:2]
    p = np.pad(s, ((1, 1), (1, 1), (0, 0)), mode='edge')
    A = p[0:h, 1:w + 1]
    B = p[1:h + 1, 2:w + 2]
    C = p[1:h + 1, 0:w]
    D = p[2:h + 2, 1:w + 1]
    eq = lambda x, y: np.all(x == y, axis=2)
    o = np.zeros((h * 2, w * 2, 4), s.dtype)
    o[0::2, 0::2] = np.where((eq(C, A) & ~eq(C, D) & ~eq(A, B))[..., None], A, s)
    o[0::2, 1::2] = np.where((eq(A, B) & ~eq(A, C) & ~eq(B, D))[..., None], B, s)
    o[1::2, 0::2] = np.where((eq(D, C) & ~eq(D, B) & ~eq(C, A))[..., None], C, s)
    o[1::2, 1::2] = np.where((eq(B, D) & ~eq(B, A) & ~eq(D, C))[..., None], D, s)
    return o


def turned(b8, pivot, ang, box):
    """The piece (at 8x) turned clockwise by `ang` about `pivot`, in the box (x0, y0, x1, y1) around the pivot."""
    x0, y0, x1, y1 = box
    oy, ox = np.mgrid[y0:y1, x0:x1]
    rx = ox + 0.5
    ry = oy + 0.5
    c, s = math.cos(ang), math.sin(ang)
    sx = rx * c + ry * s + pivot[0]
    sy = -rx * s + ry * c + pivot[1]
    X = np.floor(sx * 8).astype(int)
    Y = np.floor(sy * 8).astype(int)
    ok = (X >= 0) & (Y >= 0) & (X < b8.shape[1]) & (Y < b8.shape[0])
    out = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
    out[ok] = b8[Y[ok], X[ok]]
    return out


def strip(part, pivot, angles):
    """Every turned picture of a piece, all in one box (the smallest that holds them all), the pivot at the same
    place in each."""
    b8 = scale2x(scale2x(scale2x(part)))
    ys, xs = np.nonzero(part[..., 3] > 0)
    r = int(math.ceil(max(math.hypot(x + 0.5 - pivot[0], y + 0.5 - pivot[1]) for x, y in zip(xs, ys)))) + 1
    big = [turned(b8, pivot, math.radians(a), (-r, -r, r, r)) for a in angles]
    on = np.any([b[..., 3] > 0 for b in big], axis=0)
    ys, xs = np.nonzero(on)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return [b[y0:y1, x0:x1] for b in big], (int(r - x0), int(r - y0))


def main():
    a = np.array(Image.open(SRC / 'f8.png').convert('RGBA'))
    H, W = a.shape[:2]
    ys, xs = np.mgrid[0:H, 0:W]
    solid = a[..., 3] > 0
    rgb = a[..., :3].astype(int)
    dull = (rgb.max(axis=2) - rgb.min(axis=2)) < 36        # fur and its greys (not the feathers, the leaf, the rope)
    arm = biggest(solid & (ys < CUT_Y) & ((xs > CUT_X) | (ys < 30)))
    ax = np.array(Q) - np.array(P)
    t = ((xs - P[0]) * ax[0] + (ys - P[1]) * ax[1]) / (ax @ ax)
    tE = ((np.array(E) - np.array(P)) @ ax) / (ax @ ax)
    upper = (arm & (t < tE)) | (solid & dull & (xs >= 101) & ((xs - P[0]) ** 2 + (ys - P[1]) ** 2 <= RS * RS))
    fore = (arm & (t >= tE)) | (arm & ((xs - E[0]) ** 2 + (ys - E[1]) ** 2 <= RE * RE))
    body = solid & ~arm

    def part(m):
        o = np.zeros_like(a)
        o[m] = a[m]
        return o

    dir_of = lambda v: math.atan2(v[0], -v[1])
    L1 = math.dist(P, E)
    L2 = math.dist(E, Q)
    rest1 = dir_of((E[0] - P[0], E[1] - P[1]))
    rest2 = dir_of((Q[0] - E[0], Q[1] - E[1]))
    bang = list(range(BODY[0], BODY[1] + 1, BODY[2]))
    aang = list(range(ARM[0], ARM[1] + 1, ARM[2]))
    pieces = [
        ('body', part(body), P, [math.radians(x) for x in bang], bang),
        ('upper', part(upper), P, [math.radians(x) - rest1 for x in aang], aang),
        ('fore', part(fore), E, [math.radians(x) - rest2 for x in aang], aang),
    ]
    strips = {}
    sheets = []
    y = 0
    width = 0
    for name, img, pivot, turns, degs in pieces:
        pics, (px, py) = strip(img, pivot, [math.degrees(x) for x in turns])
        h, w = pics[0].shape[:2]
        cols = min(COLS, len(pics))
        rows = (len(pics) + cols - 1) // cols
        block = np.zeros((rows * h, cols * w, 4), np.uint8)
        for i, p in enumerate(pics):
            block[(i // cols) * h:(i // cols + 1) * h, (i % cols) * w:(i % cols + 1) * w] = p
        strips[name] = {"y": y, "w": w, "h": h, "cols": cols, "n": len(pics), "px": px, "py": py,
                        "a0": degs[0], "step": degs[1] - degs[0]}
        sheets.append(block)
        y += block.shape[0]
        width = max(width, block.shape[1])
    out = np.zeros((y, width, 4), np.uint8)
    yy = 0
    for b in sheets:
        out[yy:yy + b.shape[0], :b.shape[1]] = b
        yy += b.shape[0]
    Image.fromarray(out).save(OUT / 'mount-gorilla-brachiate.png')
    seat = SEAT
    info = {"P": list(P), "E": list(E), "Q": list(Q), "L1": round(L1, 3), "L2": round(L2, 3),
            "seat": [seat[0] - P[0], seat[1] - P[1]], "far": [-3, -2], **strips}
    meta_p = OUT / 'meta.json'
    meta = json.loads(meta_p.read_text(encoding='utf-8'))
    meta["mounts"]["gorilla-brachiate"] = info
    meta_p.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + chr(10), encoding='utf-8')
    print('mount-gorilla-brachiate', out.shape[1], 'x', out.shape[0], {k: (v["w"], v["h"], v["n"]) for k, v in strips.items()}, 'seat', info["seat"])


if __name__ == '__main__':
    main()
