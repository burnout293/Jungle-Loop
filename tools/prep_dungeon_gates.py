"""(0.83) The dungeon's two new gates (PixelLab, 05/12, « revois le portail, c'est moche, fais moi 2 propositions »):
« gothique » (a gothic portal of the dungeon's own stone) and « crypte » (a crypt's door carved in the rock).
Made ready for the game:
  - the little runner PixelLab drew in each, painted out (its square filled from the stone next to it);
  - its empty rows on top taken away, then each column carried up (mirrored from its own top) so that it
    stands above the screen's top (the place where the sceneries meet must be covered top to bottom);
  - its front (the right post and the wall past it, nearer; 05/12: « la porte est inversée, on passe derrière
    la mauvaise colonne », it was the left one): tools/gate_front.py.

  python tools/prep_dungeon_gates.py      -> assets/img/trans-gate-dungeon-<name>.png and -front.png

Its `base` (its row on the floor line) and `seam` for render.gd's GATES are printed.
"""
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from gate_front import front  # noqa: E402

SRC = ROOT / 'assets/src/transitions-082/portes'
OUT = ROOT / 'assets/img'
STAND = 296        # its row on the floor line must be at least this far down (as the old gates: above the screen)

GATES = {
    # floor: its floor line (row); runner: [col0, row0, col1, row1, dx, dy] the square, where to take its fill
    # from; front: the right post along its outline (gate_front.py, all right of it); seam: a column in the left post
    'gothique': {'floor': 274, 'runner': [[97, 248, 120, 275, 24, 0]], 'front': '0:157,100:162,258:157', 'seam': 45},
    'crypte': {'floor': 263, 'runner': [[24, 238, 53, 264, 0, -24]], 'front': '0:157', 'seam': 64},
}
RUN_MIN = 10       # a column is carried up only if it is solid this far down from its top (not a lone spike)
TOP_MAX = 45       # ... and if its top is this near the picture's (its sides, lower, keep their rocky outline)


def prep(name, G):
    im = np.array(Image.open(SRC / f'donjon-{name}.png').convert('RGBA'))
    for c0, r0, c1, r1, dx, dy in G['runner']:
        im[r0:r1, c0:c1] = im[r0 + dy:r1 + dy, c0 + dx:c1 + dx].copy()
    solid = im[:, :, 3] > 0
    top = int(np.argmax(solid.any(axis=1)))
    im = im[top:]
    solid = solid[top:]
    base = G['floor'] - top
    extra = max(0, STAND - base)
    h, w = im.shape[:2]
    out = np.zeros((h + extra, w, 4), np.uint8)
    out[extra:] = im
    ok = []
    for x in range(w):
        col = solid[:, x]
        t = int(np.argmax(col)) if col.any() else h
        ok.append(t <= TOP_MAX and col[t:t + RUN_MIN].all())
    best, at = (0, 0), None                      # only its widest stretch of such columns (no thin strips)
    for x in range(w + 1):
        if x < w and ok[x]:
            at = x if at is None else at
        elif at is not None:
            best = max(best, (x - at, at))
            at = None
    for x in range(best[1], best[1] + best[0]):
        col = solid[:, x]
        t = int(np.argmax(col))
        need = extra + t                         # rows to fill above its top
        run = int(np.argmin(col[t:])) if not col[t:].all() else h - t
        seg = im[t:t + run, x]
        up = np.pad(seg, ((need, 0), (0, 0)), mode='symmetric')   # mirrored, again and again (its stones go on up)
        out[:extra + t, x] = up[:need]
    pic = OUT / f'trans-gate-dungeon-{name}.png'
    Image.fromarray(out).save(pic)
    front(str(pic), str(OUT / f'trans-gate-dungeon-{name}-front.png'), G['front'])
    print(name, out.shape[1], 'x', out.shape[0], 'base', base + extra, 'seam', G['seam'])


if __name__ == '__main__':
    for n, g in GATES.items():
        prep(n, g)
