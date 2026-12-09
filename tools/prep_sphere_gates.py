"""0.87: the pictures of the dungeon's two new ways of play (his request of 07/12: « une nouvelle idée pour le
lvl 3 », two of them to try, each needing the Sphère), drawn pixel by pixel in the dungeon's own palette (its
outline #1a1024, its blue-grey stones, its rusty iron with rivets, its moss), at the game's art scale:

  dungeon-spikes.png   a bed of iron spikes on a riveted rusty bar: [left end 5][middle 24, repeated][right end 5]
                       (meta.json "gates" -> "spikes": cap, mid, h). Drawn points up on the floor, points down under
                       the vault (Voûte).
  dungeon-breach.png   a cracked wall from the floor up to the vault, amber light in its cracks (the amber head's
                       Sphère breaks it: Brèches); "breach": w, h, glow spots (the cracks' middles, for the glow).
                       "stones": each stone's box [x, y, w, h] in it (07/12: when it breaks, it flies apart into
                       its own stones, each thrown from its place, not into specks of another colour).

Deterministic (a fixed seed): run it again and the same pictures come out.
    python tools/prep_sphere_gates.py
"""
import json
import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / 'assets' / 'img'
R = random.Random(87)

INK = (26, 16, 36, 255)
MORTAR = (22, 18, 38, 255)
STONE = [(38, 44, 62), (48, 55, 76), (58, 66, 89), (72, 81, 106), (92, 102, 128)]   # dark to light
MOSS = [(46, 70, 34), (72, 104, 46), (104, 140, 62)]
RUST = [(58, 26, 20), (107, 47, 28), (138, 69, 36), (176, 96, 47)]
STEEL = [(44, 42, 58), (92, 90, 108), (154, 152, 170), (206, 204, 220)]
AMBER = [(150, 60, 10), (255, 138, 31), (255, 179, 71), (255, 224, 138)]


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c if len(c) == 4 else c + (255,))


def rect(im, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(im, xx, yy, c)


# ---------------- the spikes ----------------
SP_H = 22          # the whole picture
BAR = 7            # the bar's height, at the bottom
CAP = 5
MID = 24


def spike(im, x0, top, w, h):
    """One spike: a narrow triangle from (x0 .. x0+w-1) at the bar up to its point, lit on its left."""
    cx = x0 + (w - 1) / 2
    for y in range(top, top + h):
        k = (y - top + 1) / h                        # 0 at the point, 1 at the bar
        half = max(0.5, k * (w / 2))
        for x in range(x0, x0 + w):
            d = x - cx
            if abs(d) <= half:
                edge = abs(d) > half - 1.0
                if edge:
                    put(im, x, y, INK)
                elif abs(d + half * 0.35) < 0.6 and y - top < h * 0.7:
                    put(im, x, y, STEEL[3])          # its gleam
                elif d < 0:
                    put(im, x, y, STEEL[2])
                else:
                    put(im, x, y, STEEL[1])
    put(im, int(round(cx)), top, INK)


def bar(im, x0, w, left_end, right_end):
    y0 = SP_H - BAR
    rect(im, x0, y0, w, BAR, INK)
    rect(im, x0 + (1 if left_end else 0), y0 + 1, w - (1 if left_end else 0) - (1 if right_end else 0), BAR - 2, RUST[1])
    rect(im, x0 + (1 if left_end else 0), y0 + 1, w - (1 if left_end else 0) - (1 if right_end else 0), 1, RUST[3])
    rect(im, x0 + (1 if left_end else 0), y0 + 2, w - (1 if left_end else 0) - (1 if right_end else 0), 1, RUST[2])
    rect(im, x0 + (1 if left_end else 0), y0 + BAR - 2, w - (1 if left_end else 0) - (1 if right_end else 0), 1, RUST[0])


def spikes_picture():
    W = CAP + MID + CAP
    im = Image.new('RGBA', (W, SP_H), (0, 0, 0, 0))
    for k in range(3):                               # three heavy spikes in the middle piece, 8 pixels apart
        spike(im, CAP + k * 8, 0 + 2 * (k % 2), 8, SP_H - BAR + 1 - 2 * (k % 2))
    spike(im, 0, 5, 6, SP_H - BAR - 4)               # a shorter one on each end piece
    spike(im, W - 6, 5, 6, SP_H - BAR - 4)
    bar(im, 0, CAP, True, False)
    bar(im, CAP, MID, False, False)
    bar(im, CAP + MID, CAP, False, True)
    for x in [2, CAP + 3, CAP + 15, W - 3]:          # rivets
        put(im, x, SP_H - BAR + 3, RUST[3])
        put(im, x + 1, SP_H - BAR + 3, RUST[0])
        put(im, x, SP_H - BAR + 4, RUST[0])
    return im


# ---------------- the cracked wall ----------------
BW, BH = 32, 166   # 155 art pixels between the floor and the vault's underside, a few more hidden at each end


# (its stones lighter and warmer than the dungeon's walls behind, a thick outline: it stands out from the
# pillars; one crack runs top to bottom, three across, amber, their light on the stones round them; a few
# stones pushed out of line: it is about to give)
WALL = [(64, 62, 80), (86, 82, 98), (108, 102, 116), (132, 124, 134), (158, 150, 156)]   # dark to light


def mix(c, d, k):
    return tuple(round(c[i] * (1 - k) + d[i] * k) for i in range(3))


def wall_picture():
    im = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
    rect(im, 0, 0, BW, BH, INK)
    rect(im, 2, 0, BW - 4, BH, MORTAR)
    stones = []
    y = 0
    row = 0
    while y < BH:                                    # courses of stones, offset every other course
        h = R.choice([9, 10, 11, 12])
        widths = [R.choice([13, 14, 15]), None] if row % 2 == 0 else [R.choice([6, 7]), R.choice([13, 14]), None]
        x = 2
        push = R.random() < 0.22                     # a stone pushed out of line (one side or the other)
        for i, w in enumerate(widths):
            w = (BW - 2) - x if w is None else w
            if w <= 1:
                break
            shade = R.choice([1, 2, 2, 3, 3])
            dx = 0
            if push and ((i == 0 and R.random() < 0.5) or (widths[i] is None and R.random() < 0.5)):
                dx = -1 if i == 0 else 1
            base = WALL[shade]
            rect(im, x + 1 + dx, y + 1, w - 1, h - 1, base)
            rect(im, x + 1 + dx, y + 1, w - 1, 1, WALL[min(4, shade + 1)])          # lit top
            rect(im, x + 1 + dx, y + 1, 1, h - 2, WALL[min(4, shade + 1)])          # lit left
            rect(im, x + 1 + dx, y + h - 1, w - 1, 1, WALL[max(0, shade - 1)])      # shade at the bottom
            rect(im, x + w - 1 + dx, y + 2, 1, h - 3, WALL[max(0, shade - 1)])      # shade on the right
            if dx:
                rect(im, (x + dx) if dx < 0 else (x + w + dx - 1), y, 1, h, INK)   # its outline, out of line
            bx = max(0, x + dx)
            stones.append([bx, y, min(BW, x + w + dx + 1) - bx, min(BH, y + h + 1) - y])   # with its mortar round it
            for _ in range(w * h // 16):                                       # grain
                put(im, x + 2 + dx + R.randrange(max(1, w - 3)), y + 2 + R.randrange(max(1, h - 3)), WALL[max(0, shade - 1)] if R.random() < 0.6 else WALL[min(4, shade + 1)])
            x += w
        y += h
        row += 1
    for y in range(BH):                              # the outline down both sides, two pixels
        for x in (0, BW - 1):
            put(im, x, y, INK)
    # chips knocked off its edges
    for y0 in R.sample(range(8, BH - 8), 7):
        x = 1 if R.random() < 0.5 else BW - 2
        for k in range(R.randrange(2, 4)):
            put(im, x, y0 + k, (0, 0, 0, 0))
            put(im, x + (1 if x == 1 else -1), y0 + k, INK)
    # the cracks: one from top to bottom, three across from it, amber, their light on the stones round them
    hot = set()
    x = BW // 2 + R.choice([-2, 2])
    spine = []
    for y in range(BH):
        spine.append((x, y))
        if R.random() < 0.38:
            x = max(9, min(BW - 10, x + R.choice([-1, 1])))
    glows = []
    for y0 in [30, 72, 112, 146]:
        sx, sy = spine[y0]
        for d in (-1, 1):                            # out to both sides
            x, y = sx, sy
            while 2 < x < BW - 3:
                x += d
                if R.random() < 0.45:
                    y += R.choice([-1, 1])
                hot.add((x, y))
        glows.append([sx, y0])
    hot.update(spine)
    for (x, y) in list(hot):                         # the light, round them
        for ddx in range(-3, 4):
            for ddy in range(-3, 4):
                d = abs(ddx) + abs(ddy)
                qx, qy = x + ddx, y + ddy
                if d == 0 or d > 3 or not (2 <= qx < BW - 2) or not (0 <= qy < BH):
                    continue
                c = im.getpixel((qx, qy))
                if c[3] == 0 or c[:3] == INK[:3] or (qx, qy) in hot:
                    continue
                put(im, qx, qy, mix(c[:3], AMBER[1], 0.34 / d))
    for (x, y) in hot:                               # the cracks themselves: dark rims, hot middles
        if (x, y - 1) not in hot:
            put(im, x, y - 1, INK)
    for (x, y) in hot:
        edge = x <= 3 or x >= BW - 4
        put(im, x, y, AMBER[0] if edge else (AMBER[3] if R.random() < 0.3 else AMBER[2]))
    return im, glows, stones


# ---------------- the portcullis (08/12) ----------------
# « faut rajouter des murs/obstacles qui obligent en plus des pics à switch rapidement de sens »: in the Voûte, iron
# grates from the vault down or out of the floor, all but a slit for the ball on the other side. Iron, not stone (no
# crack, no amber: nothing breaks it), the grate's holes letting the dungeon show through, sharpened teeth at its
# free end. Two pictures side by side: hanging (teeth down), then rising out of the floor (teeth up); both lit from
# the top left, like everything in the game.
HW, HH = 27, 118   # 100 art pixels in sight at most (the corridor less the slit), the rest behind the slab or the floor
BARS = [1, 8, 15, 22]   # each bar 4 pixels wide: its outline, its lit side, its body, its outline
SPEAR = [0.5, 0.5, 1.5, 1.5, 2.5, 2.5, 2.5, 2.5, 1.5]   # a spearhead's half width, from its tip: a diamond (of four
TEETH = len(SPEAR)                                      # tried, the one that reads best at the game's scale)
CROSS = 15         # a crossbar every so many pixels, from the teeth


def herse_picture(teeth_down):
    im = Image.new('RGBA', (HW, HH), (0, 0, 0, 0))
    yy = (lambda d: HH - 1 - d) if teeth_down else (lambda d: d)     # d: pixels from the teeth's tips
    for bx in BARS:                                  # the bars, from the collars to the far end
        for d in range(TEETH, HH):
            y = yy(d)
            put(im, bx, y, INK)
            put(im, bx + 1, y, STEEL[2])
            put(im, bx + 2, y, STEEL[1])
            put(im, bx + 3, y, INK)
        mid = bx + 2.0
        for d, half in enumerate(SPEAR):             # its spearhead: wider than the bar, sharp, its gleam on the left
            for x in range(bx - 1, bx + 5):
                dd = x + 0.5 - mid
                if abs(dd) > half:
                    continue
                if abs(dd) > half - 1.0:
                    put(im, x, yy(d), INK)
                elif dd < 0:
                    put(im, x, yy(d), STEEL[3] if abs(dd + half - 1.5) < 0.6 else STEEL[2])
                else:
                    put(im, x, yy(d), STEEL[1])
    d = TEETH + 4
    while d + 4 < HH:                                # the crossbars, rusty, riveted where they meet a bar
        top = min(yy(d), yy(d + 3))
        rect(im, 0, top, HW, 4, INK)
        rect(im, 0, top + 1, HW, 1, RUST[3])
        rect(im, 0, top + 2, HW, 1, RUST[1])
        for bx in BARS:
            put(im, bx + 1, top + 1, STEEL[3])
            put(im, bx + 2, top + 2, RUST[0])
        for x in range(HW):                          # rust running from it (down: gravity, whichever way it hangs)
            if R.random() < 0.18 and x not in [b for b in BARS] and x not in [b + 3 for b in BARS]:
                for k in range(R.randrange(1, 4)):
                    q = (x, top + 4 + k)
                    if 0 <= q[1] < HH and im.getpixel(q)[3] > 0 and im.getpixel(q)[:3] != INK[:3]:
                        put(im, q[0], q[1], RUST[2] if k == 0 else RUST[1])
        d += CROSS
    return im


if __name__ == '__main__':
    sp = spikes_picture()
    sp.save(OUT / 'dungeon-spikes.png')
    wall, glows, stones = wall_picture()
    wall.save(OUT / 'dungeon-breach.png')
    hz = Image.new('RGBA', (HW * 2, HH), (0, 0, 0, 0))
    hz.paste(herse_picture(True), (0, 0))
    hz.paste(herse_picture(False), (HW, 0))
    hz.save(OUT / 'dungeon-herse.png')
    meta_p = OUT / 'meta.json'
    meta = json.loads(meta_p.read_text(encoding='utf-8'))
    meta["gates"] = {"spikes": {"cap": CAP, "mid": MID, "h": SP_H, "bar": BAR},
                     "breach": {"w": BW, "h": BH, "glow": glows, "stones": stones},
                     "herse": {"w": HW, "h": HH, "teeth": TEETH}}
    meta_p.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + chr(10), encoding='utf-8')
    print('dungeon-spikes', sp.size, 'dungeon-breach', wall.size, 'dungeon-herse', hz.size, 'glows', glows, 'stones', len(stones))
