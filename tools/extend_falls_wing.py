"""(0.83) The trees beside the forest's great waterfall (forest-falls-wing.png, 8 pictures side by side) were cut
straight at the picture's top: in the game their top showed under the screen's (his remark of 05/12, « l'asset
qui suit la cascade est coupé trop tôt en haut, on voit la fin de l'asset »).

Each picture is carried up EXTRA rows: every column that touches the top goes on up, its own leaves mirrored
(again and again); on the crown's left side, where its columns start to touch the top, the carried part grows
over RAMP columns with an uneven leafy edge (never a straight cut).

The original is kept in assets/src/forest-falls-wing-0.82.png; run again from it:

  python tools/extend_falls_wing.py   -> assets/img/forest-falls-wing.png (EXTRA rows taller)
"""
import math
import pathlib
import shutil

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets/src/forest-falls-wing-0.82.png'
OUT = ROOT / 'assets/img/forest-falls-wing.png'
FRAMES = 8
EXTRA = 48          # rows added on top (the gap seen was about 9; the floor's height may push it further)
RAMP = 34           # columns over which the carried part grows on the crown's left side
SEG = 40            # how many of its own top rows are mirrored up


def h01(i, s):
    x = math.sin(i * 127.1 + s * 311.7) * 43758.5453
    return x - math.floor(x)


def main():
    if not SRC.exists():
        SRC.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(OUT, SRC)
    im = np.array(Image.open(SRC).convert('RGBA'))
    h, W = im.shape[:2]
    fw = W // FRAMES
    out = np.zeros((h + EXTRA, W, 4), np.uint8)
    out[EXTRA:] = im
    for f in range(FRAMES):
        fr = im[:, f * fw:(f + 1) * fw]
        touch = [fr[0, x, 3] > 0 for x in range(fw)]
        first = next((x for x in range(fw) if touch[x]), None)
        if first is None:
            continue
        for x in range(first, fw):
            if not touch[x]:
                continue
            k = min(1.0, (x - first + 1) / RAMP)
            jag = h01(x // 3, 17) * 10 * (1 - k * 0.6)      # leafy, uneven
            up = int(round(EXTRA * k * k * (3 - 2 * k) - jag)) if k < 1 else int(round(EXTRA - h01(x // 4, 23) * 3))
            up = max(0, min(EXTRA, up))
            if up == 0:
                continue
            col = fr[:SEG, x]
            col = col[: int(np.argmin(col[:, 3] > 0))] if not (col[:, 3] > 0).all() else col
            if len(col) == 0:
                continue
            ext = np.pad(col, ((up, 0), (0, 0)), mode='symmetric')[:up]
            out[EXTRA - up:EXTRA, f * fw + x] = ext
    Image.fromarray(out).save(OUT)
    print(OUT.name, out.shape[1], 'x', out.shape[0], '(+%d rows)' % EXTRA)


if __name__ == '__main__':
    main()
