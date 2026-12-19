"""(0.86, 19/12/2026: « refais le gorille pour que les animations soient correctes ») The gorilla's three sheets, from
the four clips PixelLab drew on our skeletons (../Archives/Jungle-Loop/propositions/0.86/gorille-refait: squelettes.py
makes the poses, galop-1, air-1, lianeA-1 and lianeB-1 are its pictures):

  mount-gorilla.png            14 pictures of its gallop (a stride of 128 art px), 14 of its leap: 0-5 in the air, 6-9
                               its landing, 10-11 up to the vines, 12-13 letting go; then its near arm alone on 10-12
  mount-gorilla-brachiate.png  26 pictures hand over hand (280 art px for two holds), then its near arm alone on each
  mount-gorilla-hang.png       4 pictures hanging by one hand (waiting on the road)

and their numbers in meta.json["mounts"]. A seat is where the rider sits: on its leaf cape, off the line from its neck to
its hips, so that he leans and rises with its back.

    python tools/prep_gorilla.py
"""
import json
import math
import pathlib

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent.parent
SRC = HERE.parent / 'Archives' / 'Jungle-Loop' / 'propositions' / '0.86' / 'gorille-refait'
OUT = HERE / 'assets' / 'img'
N = 14
GROUND = 176                        # the ground's row in the gallop's and the leap's pictures
STRIDE = 128                        # art px a gallop (squelettes.py)
SEAT_AT = 0.40                      # the rider along its back, from its neck (0) to its hips (1)...
SEAT_UP = 25.0                      # ... and off it (art px), the thickness of its back there
SEAT_UP_VINE = 15.0                 # (hanging, its back is stretched: thinner)
VINE_STEP, VINE_HOLD = 10.0, 9      # art px a picture, pictures with a hand on the hold (squelettes.py)
VINE_CX = 118.0                     # its body's column in those pictures, the hold taken 40 px ahead
GRIP_AHEAD = 40.0
BEND = 74                           # from this row up its arms bend, to keep the fist on its hold


def clip(name):
    ims = [np.array(Image.open(SRC / (name + '-1') / ('%d.png' % i)).convert('RGBA')) for i in range(N)]
    h, w = ims[0].shape[:2]
    sk = [{p['label']: (p['x'] * w, p['y'] * h) for p in f} for f in json.loads((SRC / (name + '.json')).read_text())]
    for a in ims:                                    # all or nothing, like the rest of the game's pixel art
        a[a[..., 3] < 128] = 0
        a[a[..., 3] >= 128, 3] = 255
    return ims, sk


def seat(k, up=SEAT_UP):
    """On its back: a point of the line from its neck to its hips, off it by its back's thickness."""
    nx, ny = k['NECK']
    hx = (k['RIGHT HIP'][0] + k['LEFT HIP'][0]) / 2
    hy = (k['RIGHT HIP'][1] + k['LEFT HIP'][1]) / 2
    dx, dy = hx - nx, hy - ny
    d = math.hypot(dx, dy)
    ux, uy = -dy / d, dx / d                         # square to its back; up (its back, never its belly)
    if uy > 0 or (abs(uy) < 1e-6 and ux > 0):
        ux, uy = -ux, -uy
    return (nx + dx * SEAT_AT + ux * up, ny + dy * SEAT_AT + uy * up)


def near_arm(a, k, above):
    """Its near arm alone (11 px about its bones and its fist), from a third of the way to its elbow on."""
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    P = np.stack([xx.ravel(), yy.ravel()], 1).astype(float)

    def seg(A, B):
        A, B = np.array(A), np.array(B)
        AB = B - A
        t = np.clip(((P - A) @ AB) / (AB @ AB), 0, 1)
        return np.linalg.norm(P - (A + t[:, None] * AB), axis=1)

    sh, el, wr = (np.array(k[q]) for q in ('RIGHT SHOULDER', 'RIGHT ELBOW', 'RIGHT ARM'))
    d = (wr - el) / np.linalg.norm(wr - el)
    dist = np.minimum(np.minimum(seg(sh + (el - sh) * 0.5, el), seg(el, wr)), seg(wr, wr + d * 11)).reshape(a.shape[:2])
    m = (dist < 13) & (a[..., 3] > 0)
    if above:
        m &= yy < sh[1] - 4
    out = np.zeros_like(a)
    out[m] = a[m]
    return out


def bounds(ims):
    on = np.any([f[..., 3] > 0 for f in ims], axis=0)
    ys, xs = np.nonzero(on)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def sheet(ims, cols):
    h, w = ims[0].shape[:2]
    out = np.zeros((h * -(-len(ims) // cols), w * cols, 4), np.uint8)
    for i, a in enumerate(ims):
        r, c = divmod(i, cols)
        out[r * h:(r + 1) * h, c * w:(c + 1) * w] = a
    return Image.fromarray(out, 'RGBA')


def r1(v):
    return [round(float(v[0]), 1), round(float(v[1]), 1)]


def main():
    run, srun = clip('galop')
    air, sair = clip('air')
    ims, sk = run + air, srun + sair
    x0, y0, x1, _ = bounds(ims)
    y1 = GROUND + 1
    seats = [seat(k) for k in sk]
    fronts = [10, 11, 12]                            # (both arms up: the near one is on our side of the rider)
    cells = [a[y0:y1, x0:x1] for a in ims] + [near_arm(air[i], sair[i], True)[y0:y1, x0:x1] for i in fronts]
    sheet(cells, 8).save(OUT / 'mount-gorilla.png')
    sx = sum(s[0] for s in seats[:N]) / N - x0       # the rider's mean column over its gallop: the hero's own
    gorilla = {"frames": len(cells), "cols": 8, "w": x1 - x0, "h": y1 - y0, "run": N, "stride": STRIDE, "air": N,
               "fronts": {str(N + f): 2 * N + i for i, f in enumerate(fronts)},
               "seatX": round(sx), "seatY": round(seats[0][1] - y0), "seats": [r1((s[0] - x0, s[1] - y0)) for s in seats]}

    A, sA = clip('lianeA')
    B, sB = clip('lianeB')
    # (A1 lost its cape and B0 took no hold: their neighbours, 10 px away, stand in: the arms bend by what is missing)
    use = [(A, sA, i, 0) for i in range(N) if i != 1] + [(B, sB, i, 1) for i in range(N) if i != 0]
    x0, y0, x1, y1 = bounds([q[0][q[2]] for q in use])
    body, front, u, held, st = [], [], [], [], []
    tops = []
    for ims, sk, i, half in use:
        a, k = ims[i], sk[i]
        body.append(a[y0:y1, x0:x1])
        # (low, in front of its belly, it never crosses the rider)
        low = half == 0 and i < 9
        front.append(np.zeros((y1 - y0, x1 - x0, 4), np.uint8) if low else near_arm(a, k, False)[y0:y1, x0:x1])
        at = half * N * VINE_STEP + i * VINE_STEP
        hold = i < VINE_HOLD
        if hold:                                     # where its fist really is, against where the hold is
            want = VINE_CX + GRIP_AHEAD - VINE_STEP * i
            ys, xs = np.nonzero(a[:34, int(want) - 16:int(want) + 17, 3] > 0)
            fx = float(xs.mean()) + int(want) - 16
            tops.append(int(ys.min()))
            at += want - fx
        u.append(round(at, 1))
        held.append(1 if hold else 0)
        st.append(seat(k, SEAT_UP_VINE))
    cols = 7
    n = len(body)
    pad = [np.zeros_like(body[0])] * (-n % cols)
    sheet(body + pad + front, cols).save(OUT / 'mount-gorilla-brachiate.png')
    h = y1 - y0
    brach = {"n": n, "cols": cols, "w": x1 - x0, "h": h, "front": h * ((n + len(pad)) // cols), "cycle": 2 * N * VINE_STEP,
             "sx": round(VINE_CX - x0, 1), "grip": round(float(np.median(tops)) + 8 - y0), "bend": BEND - y0, "u": u, "held": held,
             "seat": [r1((s[0] - x0, s[1] - y0)) for s in st]}

    idle = [(A, sA, 3), (A, sA, 4), (A, sA, 5), (A, sA, 4)]   # hanging by its far hand, swinging a little
    grip = [VINE_CX + GRIP_AHEAD - VINE_STEP * i for _, _, i in idle]
    moved = []
    for (ims, _, i), g in zip(idle, grip):           # its fist on the same spot in the four
        b = np.zeros_like(ims[i])
        s = int(round(g - grip[1]))
        if s >= 0:
            b[:, :b.shape[1] - s] = ims[i][:, s:]
        else:
            b[:, -s:] = ims[i][:, :s]
        moved.append(b)
    x0, y0, x1, y1 = bounds(moved)
    sheet([m[y0:y1, x0:x1] for m in moved], 4).save(OUT / 'mount-gorilla-hang.png')
    hang = {"frames": 4, "seatX": round(grip[1] - x0), "seats": [r1((seat(s[i], SEAT_UP_VINE)[0] - (g - grip[1]) - x0, seat(s[i], SEAT_UP_VINE)[1] - y0)) for (_, s, i), g in zip(idle, grip)]}

    meta_p = OUT / 'meta.json'
    meta = json.loads(meta_p.read_text(encoding='utf-8'))
    meta["mounts"]["gorilla"] = gorilla
    meta["mounts"]["gorilla-hang"] = hang
    meta["mounts"]["gorilla-brachiate"] = brach
    meta_p.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + chr(10), encoding='utf-8')
    for k, v in (('gorilla', gorilla), ('hang', hang), ('brachiate', brach)):
        print(k, v)


if __name__ == '__main__':
    main()
