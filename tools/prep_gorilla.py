"""(0.86) The gorilla B (his choice of 06/12/2026), its sheets for the game from PixelLab's animations
(../Archives/Jungle-Loop/propositions/0.86/gorille):

  mount-gorilla.png       one row: its run (8, course-2 with its feathers mended), its leap in the air (5, saut
                          f3-f7), its violent landing (6, atterrissage g2-g7: the impact's white lines, then gone)
  mount-gorilla-hang.png  hanging from the vines by one fist, swinging (lianes f6-f8 and back: 4)

and their numbers in meta.json["mounts"]: "gorilla" {frames, run, air, land, seats}, "gorilla-hang" {frames, seatX,
seats}. A seat is where the rider's trunk rests: on its back, just behind its feathers (tied at its shoulders), so
it follows the back as it moves. Every picture keeps its feet on the same row (139 in PixelLab's 176 x 144); the
hanging ones keep their gripping fist on the same spot (the body swings under it).

    python tools/prep_gorilla.py
"""
import json
import pathlib

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent.parent
SRC = HERE.parent / 'Archives' / 'Jungle-Loop' / 'propositions' / '0.86' / 'gorille'
OUT = HERE / 'assets' / 'img'
BOX = (8, 0, 172, 140)                 # the run's, leap's and landing's common picture (x0, y0, x1, y1)

RUN = [('course-2', 'g%d' % i) for i in range(8)]
AIR = [('saut', 'f%d' % i) for i in range(3, 8)]
LAND = [('atterrissage', 'g%d' % i) for i in range(2, 8)]
# (07/12, « TRES mal animé ») only the pictures that agree with each other: hanging, its side view alone (f4, f5
# turned it to face us: it spun round on its fist); in the air, its run's own strides after the push-off (saut
# f4-f7 had it flying fist first, a super-hero); landing, its crouch and getting up (g2-g4 drew the impact's white
# lines over its body). The sheet keeps every picture; meta.json names those used.
HANG = [('lianes', 'f%d' % i) for i in (6, 7, 8, 7)]
AIR_USED = [8, 2, 3, 3, 5]             # push-off, rising, over the top (twice: no paddling), falling
LAND_USED = [16, 17, 18]


def load(sub, name):
    return np.array(Image.open(SRC / sub / (name + '.png')).convert('RGBA'))


def feathers(a):
    """The feathers' middle (they are tied at its shoulders): orange-red pixels high on the picture."""
    r, g = a[..., 0].astype(int), a[..., 1].astype(int)
    m = (a[..., 3] > 0) & (r > 150) & (r > g + 30)
    m[a.shape[0] // 2 + 10:] = False
    m[:20] = False                                   # (hanging: its fist up there, not its feathers)
    ys, xs = np.nonzero(m)
    if not len(xs):
        return None
    keep = xs <= xs.min() + 12                       # the hindmost: its eyes and its necklace's beads are orange
                                                     # too, but ahead of them (it faces right)
    return (float(xs[keep].mean()), float(ys[keep].mean()))


def seat(a, f):
    """Where the rider sits: a few pixels behind the feathers, on the top of its back there."""
    x = int(round(f[0])) - 8
    col = np.nonzero(a[:, x, 3] > 0)[0]
    top = int(col.min()) if len(col) else int(f[1])
    if top < f[1] - 15:                              # its raised arm above the back (hanging): by the feathers
        top = int(f[1]) - 1
    return [x, top + 3]


def seats_of(frames):
    fs = [feathers(a) for a in frames]
    for i, f in enumerate(fs):                       # (feathers hidden by its arm: between its neighbours')
        if f is None:
            near = [fs[j] for j in (i - 1, i + 1) if 0 <= j < len(fs) and fs[j] is not None]
            fs[i] = tuple(np.mean(near, 0))
    return [seat(a, f) for a, f in zip(frames, fs)]


def sheet(frames):
    h = frames[0].shape[0]
    w = frames[0].shape[1]
    out = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, a in enumerate(frames):
        out[:, i * w:(i + 1) * w] = a
    return Image.fromarray(out, 'RGBA')


# the run, the leap, the landing: one row
x0, y0, x1, y1 = BOX
rows = [load(*s)[y0:y1, x0:x1] for s in RUN + AIR + LAND]
st = seats_of(rows)
sheet(rows).save(OUT / 'mount-gorilla.png')
n_run, n_air = len(RUN), len(AIR)
gorilla = {"frames": len(rows), "run": n_run, "air": AIR_USED, "land": LAND_USED, "seatX": st[0][0], "seatY": st[0][1], "seats": st}

# hanging: its gripping fist on the same spot in every picture
raw = [load(*s) for s in HANG]
grips = []
for a in raw:
    ys, xs = np.nonzero(a[..., 3] > 0)
    top = ys.min()
    grips.append(int(round(xs[ys <= top + 3].mean())))
g0 = max(grips)
pad = g0 - min(grips)
hung = []
for a, g in zip(raw, grips):
    b = np.zeros((a.shape[0], a.shape[1] + pad, 4), np.uint8)
    b[:, g0 - g:g0 - g + a.shape[1]] = a
    hung.append(b)
ys = np.nonzero(np.any([h[..., 3] > 0 for h in hung], axis=(0, 2)))[0]
xs = np.nonzero(np.any([h[..., 3] > 0 for h in hung], axis=(0, 1)))[0]
hung = [h[ys.min():ys.max() + 1, xs.min():xs.max() + 1] for h in hung]
hs = seats_of(hung)
sheet(hung).save(OUT / 'mount-gorilla-hang.png')
hang = {"frames": len(hung), "seatX": int(g0 - xs.min()), "seats": hs}

meta_p = OUT / 'meta.json'
meta = json.loads(meta_p.read_text(encoding='utf-8'))
meta["mounts"]["gorilla"] = gorilla
meta["mounts"]["gorilla-hang"] = hang
meta_p.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + chr(10), encoding='utf-8')
print('mount-gorilla', len(rows), 'x', rows[0].shape[1], 'x', rows[0].shape[0], 'seats', st)
print('mount-gorilla-hang', len(hung), 'x', hung[0].shape[1], 'x', hung[0].shape[0], 'grip x', hang["seatX"], 'seats', hs)
