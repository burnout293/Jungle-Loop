"""The game's cover: the whole relic shown big, made from the
game's own pictures, every one at the same pixel size (x4), so the relic is the game's pixel for pixel.

    python tools/make_cover.py      writes store/images/cover-*.png

Kept (06/12): the light one, the relic like a sun over the ruins in daylight, no one running, in four sizes
(SIZES). The dark « sanctuaire » and the run below (sanctuary(), escape()) are the first proposals.
"""
import math
import pathlib
import sys

from PIL import Image

here = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(here / 'tools'))
from make_store_images import title  # noqa: E402

IMG = here / 'assets' / 'img'
OUT = here / 'store' / 'images'
K = 4
W, H = 600 // K, 900 // K          # 150 x 225, the canvas in the game's pixels


def img(n):
    return Image.open(IMG / f'{n}.png').convert('RGBA')


def tint(im, col, k):
    """Every pixel mixed towards col by k (alpha kept)."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (round(r + (col[0] - r) * k), round(g + (col[1] - g) * k), round(b + (col[2] - b) * k), a)
    return im


def rays(size, cx, cy, n, col, alpha, width=0.5, rot=0.0):
    """Light rays from (cx, cy), hard-edged like the game's pixel art."""
    lay = Image.new('RGBA', size)
    px = lay.load()
    for y in range(size[1]):
        for x in range(size[0]):
            a = math.atan2(y - cy, x - cx) + rot
            t = (a / (2 * math.pi) * n) % 1
            if t < width:
                d = math.hypot(x - cx, y - cy)
                fade = max(0.0, 1 - d / 170)
                v = alpha * fade
                v = round(v * 3) / 3                      # three steps, no smooth gradient
                if v > 0:
                    px[x, y] = col + (round(255 * v),)
    return lay


def aura(size, cx, cy, radii, col):
    """Rings of glow around (cx, cy), each a flat step lighter towards the middle."""
    lay = Image.new('RGBA', size)
    px = lay.load()
    for y in range(size[1]):
        for x in range(size[0]):
            d = math.hypot((x - cx), (y - cy) * 0.9)
            a = sum(s for r, s in radii if d < r)
            if a:
                px[x, y] = col + (min(255, a),)
    return lay


def outline(im, col, grow=1):
    """A ring `grow` pixels wide around the picture's shape."""
    a = im.getchannel('A').point(lambda v: 255 if v else 0)
    ring = Image.new('RGBA', (im.width + 2 * grow, im.height + 2 * grow))
    m = Image.new('L', ring.size)
    for dx in range(-grow, grow + 1):
        for dy in range(-grow, grow + 1):
            if abs(dx) + abs(dy) <= grow:
                m.paste(255, (grow + dx, grow + dy), a)
    ring.paste(Image.new('RGBA', ring.size, col + (255,)), (0, 0), m)
    return ring


def vignette(c, col, k):
    lay = Image.new('RGBA', c.size)
    px = lay.load()
    for y in range(c.height):
        for x in range(c.width):
            d = math.hypot((x - c.width / 2) / (c.width / 2), (y - c.height / 2) / (c.height / 2))
            v = max(0.0, d - 0.55) / 0.6
            v = round(min(1.0, v) * 4) / 4 * k
            if v:
                px[x, y] = col + (round(255 * v),)
    c.alpha_composite(lay)


def pepito():
    """Pépito as the game puts him together running: far shoe and fist darker, body, near shoe and fist."""
    body, fist, shoe = img('hero-body'), img('hero-fist'), img('hero-shoe')
    eyes = img('hero-eyes').crop((0, 0, 8, 6))
    im = Image.new('RGBA', (48, 54))
    fx, fy = 24, 52                                     # his feet
    dim = lambda p: tint(p, (16, 12, 40), 0.38)
    put = lambda p, cx, cy: im.alpha_composite(p, (round(fx + cx - p.width / 2), round(fy + cy - p.height / 2)))
    put(dim(shoe.rotate(-30, expand=True)), -9, -5)
    put(dim(fist), -6, -21)
    b = body.copy()
    if b.width >= 34:
        b.alpha_composite(eyes, (26, 15))
    im.alpha_composite(b, (fx - 1 - 22 + 6, fy - 11 - b.height + 2))
    put(shoe.rotate(25, expand=True), 7, -4)
    put(fist, 10, -22)
    return im.crop(im.getbbox())


def finish(c, name, logo_y):
    out = c.resize((W * K, H * K), Image.NEAREST)
    t = title(500)
    out.alpha_composite(t, ((out.width - t.width) // 2, logo_y))
    OUT.mkdir(parents=True, exist_ok=True)
    out.convert('RGB').save(OUT / name)
    print(name, out.size)


def sanctuary():
    relic = img('relic/relique-complete')
    bg = img('fall-canopy')                              # 688 x 384, misty jungle
    c = bg.crop((260, 40, 260 + W, 40 + H))
    c = tint(c, (8, 22, 26), 0.55)
    rx, ry = (W - relic.width) // 2, 44
    hx, hy = rx + 43, ry + 38                            # the heart
    c.alpha_composite(rays(c.size, hx, hy, 14, (120, 255, 230), 0.34, 0.4))
    c.alpha_composite(aura(c.size, hx, hy + 12, [(78, 30), (62, 30), (48, 35)], (90, 240, 210)))
    # the altar: a broken slab on two pillars
    slab = img('ruins-slab').crop((60, 0, 160, 30))
    for x in (rx + 4, rx + relic.width - 4 - 34):
        p = tint(img('ruins-pillar'), (8, 22, 26), 0.6)
        c.alpha_composite(p, (x, H - 66))
    c.alpha_composite(tint(slab, (8, 22, 26), 0.5), ((W - slab.width) // 2, H - 72))
    # hanging vines on both sides, the near ground's silhouettes
    v = img('vine-hang')
    c.alpha_composite(v, (-14, 0))
    c.alpha_composite(v.transpose(Image.FLIP_LEFT_RIGHT), (W - 56, -10))
    c.alpha_composite(outline(relic, (200, 255, 240), 1), (rx - 1, ry - 1))
    c.alpha_composite(relic, (rx, ry))
    fore = img('fore')
    c.alpha_composite(fore.crop((330, 0, 330 + W, fore.height)), (0, H - fore.height + 12))
    vignette(c, (4, 10, 14), 0.9)
    # fireflies
    for x, y in [(18, 120), (130, 98), (24, 168), (122, 150), (40, 58), (112, 44), (70, 186), (96, 172)]:
        c.putpixel((x, y), (190, 255, 180, 255))
    finish(c, 'cover-a-sanctuaire.png', 14)


def escape():
    relic = img('relic/relique-complete')
    bg = img('bg-far')                                   # 768 x 320, the ruins in daylight
    c = bg.crop((300, 30, 300 + W, 30 + H))
    c = tint(c, (255, 190, 110), 0.18)
    rx, ry = (W - relic.width) // 2, 40
    hx, hy = rx + 43, ry + 56
    c.alpha_composite(rays(c.size, hx, hy, 18, (255, 236, 160), 0.3, 0.45, 0.1))
    c.alpha_composite(aura(c.size, hx, hy, [(70, 30), (56, 40)], (255, 236, 180)))
    c.alpha_composite(outline(relic, (255, 246, 210), 2), (rx - 2, ry - 2))
    c.alpha_composite(relic, (rx, ry))
    # the run below: ground, a guard on Pépito's heels
    g = img('ground')
    gy = H - 30
    c.alpha_composite(g.crop((40, 0, 40 + W, g.height)), (0, gy))
    guard = img('guard-spear').crop((0, 0, 64, 64))
    c.alpha_composite(guard, (2, gy - 58))
    p = pepito()
    c.alpha_composite(p, (88, gy - p.height + 4))
    fore = img('fore')
    c.alpha_composite(fore.crop((200, 0, 200 + W, fore.height)), (0, H - fore.height + 30))
    vignette(c, (30, 16, 10), 0.6)
    finish(c, 'cover-b-fuite.png', 14)


# The light cover (B without the run), in every size the stores ask for: (file, width, height, pixel size,
# logo width (a whole number of the plaque's 250 px), logo beside the relic instead of above it).
SIZES = [
    ('cover-600x600.png', 600, 600, 3, 500, False),
    ('cover-600x900.png', 600, 900, 4, 500, False),
    ('cover-itchio-630x500.png', 630, 500, 3, 500, False),
    ('cover-1920x1080.png', 1920, 1080, 6, 750, True),
]


def light(name, w, h, k, logo_w, side):
    relic = img('relic/relique-complete')
    cw, ch = -(-w // k), -(-h // k)
    bg = img('bg-far')                                   # 768 x 320, the ruins in daylight
    x0 = max(0, min(bg.width - cw, 380 - cw // 2))
    c = bg.crop((x0, max(0, bg.height - ch - 10), x0 + cw, max(0, bg.height - ch - 10) + ch))
    c = tint(c, (255, 190, 110), 0.18)
    t = title(logo_w)
    pad = round(h * 0.03)
    if side:                                             # relic on the right third, logo on the left
        rx = cw * 2 // 3 - relic.width // 2
        ry = (ch - relic.height) // 2 - 4
        lx, ly = (w * 2 // 3 - relic.width * k // 2 - t.width) // 2 + 10, (h - t.height) // 2
    else:                                                # logo on top, relic in the room left under it
        lx, ly = (w - t.width) // 2, pad
        top = (ly + t.height) / k
        rx = (cw - relic.width) // 2
        ry = round(top + (ch - top - relic.height) / 2) - 2
    hx, hy = rx + 43, ry + 56
    c.alpha_composite(rays(c.size, hx, hy, 18, (255, 236, 160), 0.3, 0.45, 0.1))
    c.alpha_composite(aura(c.size, hx, hy, [(70, 30), (56, 40)], (255, 236, 180)))
    fore = img('fore')
    f = Image.new('RGBA', (cw, fore.height))
    for x in range(0, cw, fore.width):
        f.alpha_composite(fore, (x, 0))
    c.alpha_composite(f, (0, ch - fore.height + 44))     # only the leaves' tops, not their flat foot
    c.alpha_composite(outline(relic, (255, 246, 210), 2), (rx - 2, ry - 2))
    c.alpha_composite(relic, (rx, ry))
    vignette(c, (30, 16, 10), 0.6)
    out = c.resize((cw * k, ch * k), Image.NEAREST).crop((0, 0, w, h))
    out.alpha_composite(t, (lx, ly))
    OUT.mkdir(parents=True, exist_ok=True)
    out.convert('RGB').save(OUT / name)
    print(name, out.size)


if __name__ == '__main__':
    for size in SIZES:
        light(*size)
