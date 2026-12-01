"""(0.83) Placeholder pictures for the ways of going from one scenery to the next, filmed for him to pick one
(his wish of 01/12: no more tiles turning). Drawn here by script, nothing generated with PixelLab: once he has
picked, the one kept gets real pictures. (The « borne » needs none: it is the forest's great waterfall.)

  trans-fog.png       a column of mist rising from the floor to above the screen, 12 pictures side by side (it
                      rises, looping); its middle opaque all the way up (where the sceneries meet), its sides
                      thinning out in a dither
  trans-fog-low.png   mist lying on the path (in front of the floor, behind him), 12 pictures (drifting, looping)
  trans-spray.png     the waterfall's spray on the path where the floors meet (« borne »), 8 pictures
                      (both lie on the floor line at FLOOR_ROW and thin out in a dither on every side: his rule
                      of 01/12, never anything cut straight in sight)
  trans-mountain.png  a mountain the path goes through (« passage »): rock above the screen down to an arch over
                      the way, its two flanks; the way itself left empty (the game darkens it)

The mist is drawn the pixel-art way: no soft alpha, only opaque pixels thinned out in an ordered dither. Its
colours are the heights' (heights-mist.png), tinted by the game; the rock's are the waterfall cliff's.
"""
import math
import pathlib
import random

import numpy as np
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'img'

MIST = ['#5a8b86', '#6da29a', '#95c4bc', '#b3e1d9', '#dfeeea']          # thinnest .. thickest
ROCK = ['#01050a', '#25333b', '#2d434b', '#344c53', '#3f5a5d', '#557373', '#5a7b7c']
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

# the mountain's measures, shared with render.gd (PASS_*)
MOUNT_W = 600
MOUNT_H = 360
MOUNT_FLOOR = 330          # the floor line's row
MOUTH_IN = 92              # the way: from this column ...
MOUTH_OUT = MOUNT_W - 92   # ... to this one
MOUTH_LOW = 150            # the arch's height over the floor at the mouths
MOUTH_HIGH = 232           # ... and in the middle


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def value_noise(w, h, cell, rnd, wrap_x=False, wrap_y=False):
    """Smooth noise in 0..1, `cell` pixels between its random values (tileable if asked)."""
    gw = int(math.ceil(w / cell)) + 2
    gh = int(math.ceil(h / cell)) + 2
    g = np.array([[rnd.random() for _ in range(gw)] for _ in range(gh)])
    if wrap_x:
        nx = w // cell
        g[:, nx:] = g[:, :gw - nx]
    if wrap_y:
        ny = h // cell
        g[ny:, :] = g[:gh - ny, :]
    yy, xx = np.mgrid[0:h, 0:w] / float(cell)
    x0 = np.floor(xx).astype(int)
    y0 = np.floor(yy).astype(int)
    fx = xx - x0
    fy = yy - y0
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    a = g[y0, x0] * (1 - fx) + g[y0, x0 + 1] * fx
    b = g[y0 + 1, x0] * (1 - fx) + g[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def fbm(w, h, cells, seed, wrap_x=False, wrap_y=False):
    rnd = random.Random(seed)
    out = np.zeros((h, w))
    amp = 1.0
    tot = 0.0
    for c in cells:
        out += amp * value_noise(w, h, c, rnd, wrap_x, wrap_y)
        tot += amp
        amp *= 0.5
    return out / tot


def mist_picture(dens, palette=MIST):
    """Density 0..1 -> pixels: thin parts dithered in the dark tones, thick parts solid and light."""
    h, w = dens.shape
    img = np.zeros((h, w, 4), np.uint8)
    th = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    levels = [(0.16, 0.42, 0), (0.30, 0.62, 1), (0.46, 1.0, 2), (0.62, 1.0, 3), (0.80, 1.0, 4)]
    for lo, cover, tone in levels:
        m = dens >= lo
        if cover < 1.0:                      # only some of its pixels: the dither
            m &= th < cover * np.clip((dens - lo) / 0.14, 0.3, 1.0)
        img[m, :3] = rgb(palette[tone])
        img[m, 3] = 255
    return img


def fog_column(w=300, h=380, frames=12, seed=7):
    period = 190                             # the noise repeats upwards every `period` rows: the rise loops
    noise = fbm(w, period, [38, 19, 10], seed, wrap_y=True)
    big = np.concatenate([noise] * 4, axis=0)
    xs = np.arange(w)[None, :]
    pics = []
    for f in range(frames):
        off = int(round(period * f / frames))
        n = big[period - off: period - off + h]                  # rising: the noise moves up
        ys = np.arange(h)[:, None] + off
        mid = w / 2 + 16 * np.sin(ys * 2 * math.pi / period) + 8 * np.sin(ys * 4 * math.pi / period + 1)   # it sways
        dx = np.abs(xs - mid)
        core = np.clip(1 - (dx - 58) / 84.0, 0, 1)               # full in the middle, nothing past ~140
        dens = core * (0.40 + 0.78 * n)
        dens = np.where(dx < 44, np.maximum(dens, 0.50 + 0.45 * n), dens)   # its heart: opaque all the way up
        foot = np.clip((np.arange(h)[:, None] - (h - 46)) / 46.0, 0, 1)    # thicker at its foot
        dens = dens + 0.25 * foot * core
        pics.append(mist_picture(np.clip(dens, 0, 1)))
    return np.concatenate(pics, axis=1)


FLOOR_ROW = 52        # trans-fog-low.png and trans-spray.png: the floor line's row (shared with render.gd)


def lying(w, h, frames, seed, up, down, palette, drift, body=(0.40, 0.85), peak=1.0):
    """Something lying on the path (mist, the waterfall's spray), thickest on the floor line (FLOOR_ROW),
    thinning out in a dither upwards (`up` rows), downwards over the floor (`down` rows) and at both ends:
    no straight edge anywhere. Drifts sideways, looping."""
    noise = fbm(w, h, [40, 20, 10], seed, wrap_x=True)
    xs = np.arange(w)
    ends = np.clip(np.minimum(xs, w - 1 - xs) / (w * 0.22), 0, 1)
    ys = np.arange(h).astype(float)
    above = np.clip(1 - (FLOOR_ROW - ys) / up, 0, 1)
    below = np.clip(1 - (ys - FLOOR_ROW) / down, 0, 1)
    vert = np.where(ys <= FLOOR_ROW, above ** 1.2, below ** 0.9)
    pics = []
    for f in range(frames):
        n = np.roll(noise, int(round(w * f / frames * drift)), axis=1)
        dens = (ends[None, :] ** 0.8) * vert[:, None] * (body[0] + body[1] * n)
        pics.append(mist_picture(np.clip(dens, 0, peak), palette))
    return np.concatenate(pics, axis=1)


def fog_floor(w=560, h=76, frames=12, seed=11):
    return lying(w, h, frames, seed, up=48, down=22, palette=MIST, drift=0.25)


SPRAY = ['#5d8fa8', '#8cc3d8', '#b9e3f0', '#d2eff9', '#f4feff']   # the waterfall's foam (forest-falls.png)


def spray(w=240, h=76, frames=8, seed=23):      # (its width a multiple of the noise's cells: it loops without a seam)
    return lying(w, h, frames, seed, up=34, down=20, palette=SPRAY, drift=0.5, body=(0.10, 1.05), peak=0.78)


def stones(w, h, seed, cell=26):
    """Rock: stones (each cell of a jittered grid one), each lit the pixel-art way: a light crescent on its
    top left, a dark one on its bottom right, a dark joint around it. Returns tone indices into ROCK."""
    rnd = random.Random(seed)
    pts = []
    for gy in range(-1, h // cell + 2):
        for gx in range(-1, w // cell + 2):
            pts.append((gx * cell + rnd.uniform(3, cell - 3), gy * cell * 0.75 + rnd.uniform(3, cell * 0.75 - 3)))
    pts = np.array(pts)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    d = np.full((h, w), 1e9)
    d2 = np.full((h, w), 1e9)
    idx = np.zeros((h, w), int)
    for i, (px, py) in enumerate(pts):
        dd = np.hypot(xx - px, (yy - py) * 1.3)
        closer = dd < d
        d2 = np.where(closer, d, np.minimum(d2, dd))
        idx = np.where(closer, i, idx)
        d = np.where(closer, dd, d)
    gap = d2 - d                              # how far inside its stone a pixel is
    cx = pts[idx, 0]
    cy = pts[idx, 1]
    base = np.array([rnd.choice([3, 3, 3, 2, 4]) for _ in range(len(pts))])[idx]
    tone = base.copy()
    lx = (xx - cx) / cell
    ly = (yy - cy) / cell
    lit = (lx + ly * 1.3 < -0.35) & (gap > 3)
    shade = (lx + ly * 1.3 > 0.3) & (gap < 6)
    tone = np.where(lit, np.minimum(base + 2, 6), tone)
    tone = np.where(lit & (gap > 6) & (lx + ly * 1.3 < -0.5), np.minimum(base + 3, 6), tone)
    tone = np.where(shade, np.maximum(base - 1, 1), tone)
    tone = np.where(gap < 1.7, 1, tone)       # the joints
    return tone


def mountain(seed=5):
    w, h, fl = MOUNT_W, MOUNT_H, MOUNT_FLOOR
    rnd = random.Random(seed)
    tone = stones(w, h, seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    # the way through: an arch, low at the mouths, high in the middle
    LIP = 26                                 # each mouth's lip: this wide at the mouth's height, then the arch rises
    k = np.clip((xx - MOUTH_IN - LIP) / (MOUTH_OUT - MOUTH_IN - 2 * LIP), 0, 1)
    arch_h = MOUTH_LOW + (MOUTH_HIGH - MOUTH_LOW) * np.sin(k * math.pi) ** 0.45
    wob = np.array([3 * math.sin(x / 9.0) + 2 * math.sin(x / 4.0 + 1) for x in range(w)])[None, :]
    way = (xx > MOUTH_IN) & (xx < MOUTH_OUT) & (yy > fl - arch_h + wob)
    # its faces: from the mouth's top (nothing under it outside the way: he runs straight in) up and a little
    # outwards to above the screen, ragged
    mouth_y = fl - MOUTH_LOW
    left = np.array([MOUTH_IN - 4 - 0.32 * max(0.0, mouth_y - y) + 4 * math.sin(y / 11.0) + 2 * math.sin(y / 4.0) for y in range(h)])
    left = np.clip(left, 2, None)[:, None]
    right = w - left
    rock = (xx >= left) & (xx <= right) & ~way & (yy <= mouth_y + 3 + np.where((xx > MOUTH_IN) & (xx < MOUTH_OUT), h, 0))
    # the rock darkens towards the way (the light comes from outside), and at its foot
    near = np.zeros((h, w), bool)
    for dy in range(1, 9):
        near |= np.roll(way, -dy, axis=0)
    tone = np.where(near & rock, np.minimum(tone, 2), tone)
    edge = np.zeros((h, w), bool)
    for dy in range(1, 4):
        edge |= np.roll(way, -dy, axis=0)
    for dx in (-2, -1, 1, 2):
        edge |= np.roll(way, dx, axis=1)
    tone = np.where(edge & rock, 1, tone)
    img = np.zeros((h, w, 4), np.uint8)
    for t_ in range(len(ROCK)):
        m = rock & (tone == t_)
        img[m, :3] = rgb(ROCK[t_])
        img[m, 3] = 255
    a = img[:, :, 3] > 0                      # its outline
    out = a & ~(np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1))
    img[out, :3] = rgb(ROCK[0])
    # moss on its flanks' tops (where the rock faces up)
    green = ['#1d4440', '#2f6a4a', '#4f8f3a']
    up = a & ~np.roll(a, 1, 0)
    for y, x in zip(*np.nonzero(up)):
        if y > 4 and rnd.random() < 0.9:
            for k_ in range(rnd.randint(1, 3)):
                if y + k_ < h and a[y + k_, x]:
                    img[y + k_, x, :3] = rgb(green[min(2, k_)][:7]) if k_ == 0 else rgb(green[0])
    return img


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(fog_column()).save(OUT / 'trans-fog.png')
    Image.fromarray(fog_floor()).save(OUT / 'trans-fog-low.png')
    Image.fromarray(spray()).save(OUT / 'trans-spray.png')
    Image.fromarray(mountain()).save(OUT / 'trans-mountain.png')
    print('ok')
