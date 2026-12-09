"""(0.88) The gorilla under the vines, hand over hand, as PixelLab drew it (08/12/2026: « il utilise 2 mains pour
se balancer maintenant [...] faut refaire l'animation avec pixellab »): 14 pictures (animate_with_skeleton_v3 from
f8 of lianes, on 14 skeletons of tools' making: Archives/Jungle-Loop/propositions/0.88/gorille/squelettes.py),
both hands up at the support in turn. The first 7 hang by its far hand, the 7 others by its near one: the hand that
holds slides back 60 art px across them (as the world goes by under a body that stays put), the other comes
forward just under the support and takes the next hold.

    python tools/prep_brachiate.py   -> assets/img/mount-gorilla-brachiate.png, meta.json["mounts"]["gorilla-brachiate"]

The sheet: its 14 pictures (7 a row), then its near arm alone on each (drawn again over the rider: it is on our
side of him). The meta: for each picture, where its holding fist is (x) and where along its 120 art px cycle that
fist is exactly on its hold (u), and where the rider sits (on its leaf cape, rising and sinking with its body).
render.gd draw_brachiate picks the picture whose u is nearest and bends the top of its arms by what is left, so
that the holding fist stays on its hold to the pixel while the body goes on smoothly.
"""
import json
import pathlib

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent.parent
SRC = HERE.parent / 'Archives' / 'Jungle-Loop' / 'propositions' / '0.88' / 'gorille'
OUT = HERE / 'assets' / 'img'

N = 14
HALF = 7                   # pictures on one hand
STRIDE = 60.0              # art px from one hold to the next (squelettes.py: 2 x A)
CATCH = 128.0              # where a hand takes its hold, in the pictures (squelettes.py: XC + A)
SHOULDER = 98              # the body's column, in the pictures: where the game puts its shoulder
GRIP = 20                  # the middle of a holding fist, in the pictures (its top on row 13 to 15)
BEND = 60                  # from this row up, its arms bend to keep the fist on its hold (the head is lower)
SEAT = (64.0, 86.0)        # the rider, in picture 4 (on its leaf cape, its back's top 3 px under him)
SEAT_K = 1.2               # how much he rises and sinks with its body's middle


def holding_fist(a, i):
    """The middle (x) of the fist that holds, on picture i: its knuckles, near where its skeleton put it."""
    exp = CATCH - STRIDE * (i % HALF) / HALF
    x0 = int(exp - 14)
    ys, xs = np.nonzero(a[12:22, x0:int(exp + 15), 3] > 128)
    return float(xs.mean()) + x0


def near_arm(a, k):
    """Its near arm alone (the skeleton's right arm, 11 px about its bones and its fist), above its shoulder."""
    W = a.shape[1]
    yy, xx = np.mgrid[0:a.shape[0], 0:W]
    P = np.stack([xx.ravel(), yy.ravel()], 1).astype(float)

    def seg(A, B):
        A, B = np.array(A), np.array(B)
        AB = B - A
        t = np.clip(((P - A) @ AB) / (AB @ AB), 0, 1)
        return np.linalg.norm(P - (A + t[:, None] * AB), axis=1)

    sh, el, wr = k['RIGHT SHOULDER'], k['RIGHT ELBOW'], k['RIGHT ARM']
    d = np.array(wr) - np.array(el)
    d = d / np.linalg.norm(d)
    fist = (wr[0] + d[0] * 9, wr[1] + d[1] * 9)
    dist = np.minimum(np.minimum(seg(sh, el), seg(el, wr)), seg(wr, fist)).reshape(a.shape[:2])
    m = (dist < 11) & (a[..., 3] > 128) & (yy < sh[1] - 6)
    out = np.zeros_like(a)
    out[m] = a[m]
    return out


def main():
    frames = [np.array(Image.open(SRC / 'C' / ('c%02d.png' % i)).convert('RGBA')) for i in range(N)]
    W0 = frames[0].shape[1]
    sk = json.loads((SRC / 'squelettes-C.json').read_text(encoding='utf-8'))
    on = np.any([f[..., 3] > 0 for f in frames], axis=0)
    ys, xs = np.nonzero(on)
    x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1
    w, h = x1 - x0, y1 - y0
    sheet = np.zeros((h * 4, w * HALF, 4), np.uint8)
    hold, u, seat = [], [], []
    mids = []
    for i, f in enumerate(frames):
        k = {p['label']: (p['x'] * W0, p['y'] * W0) for p in sk[i]}
        r, c = divmod(i, HALF)
        sheet[r * h:(r + 1) * h, c * w:(c + 1) * w] = f[y0:y1, x0:x1]
        arm = near_arm(f, k)
        sheet[(2 + r) * h:(3 + r) * h, c * w:(c + 1) * w] = arm[y0:y1, x0:x1]
        hx = holding_fist(f, i)
        hold.append(round(hx - x0, 1))
        u.append(round((CATCH - hx) + STRIDE * (i // HALF), 1))
        by, bx = np.nonzero(f[70:, :, 3] > 128)
        mids.append((float(bx.mean()), float(by.mean()) + 70))
    m4 = mids[4]
    for mx, my in mids:
        seat.append([round(SEAT[0] + (mx - m4[0]) - x0, 1), round(SEAT[1] + SEAT_K * (my - m4[1]) - y0, 1)])
    Image.fromarray(sheet).save(OUT / 'mount-gorilla-brachiate.png')
    info = {"n": N, "cols": HALF, "w": w, "h": h, "front": 2 * h, "cycle": 2 * STRIDE, "sx": SHOULDER - x0,
            "grip": GRIP - y0, "bend": BEND - y0, "u": u, "hold": hold, "seat": seat}
    meta_p = OUT / 'meta.json'
    meta = json.loads(meta_p.read_text(encoding='utf-8'))
    meta["mounts"]["gorilla-brachiate"] = info
    meta_p.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + chr(10), encoding='utf-8')
    print('sheet', sheet.shape[1], 'x', sheet.shape[0], 'crop', (x0, y0, x1, y1))
    print('u', u)
    print('seat', seat)


if __name__ == '__main__':
    main()
