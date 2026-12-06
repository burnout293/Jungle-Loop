"""The itch.io page theme: Background, Banner and Embed BG, made from the game's own pictures, each at one
whole pixel size so every picture stays the game's pixel for pixel.

    python tools/make_itch_theme.py      writes store/images/itch-*.png

- Background (itch-background.png): the misty jungle at dusk (fall-canopy) at x4, its foot fading into the
  page colour PAGE. Set on itch: Align « Center » (the page's top is its top).
- Banner (itch-banner.png) and Embed BG (itch-embed.png): cut out of that same picture where the column lies
  over it, so they melt into the page (06/12: the daylight ruins stood out as boxes). The title on the banner,
  the relic shining on the right of the game's frame so the « Run game » button covers nothing.
"""
import math
import pathlib
import sys

from PIL import Image

here = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(here / 'tools'))
from make_cover import img, tint, rays, aura, outline, vignette, OUT  # noqa: E402
from make_store_images import title  # noqa: E402

PAGE = (14, 34, 38)          # the page colour (itch « BG »), the jungle's darkest teal
COLUMN = (22, 52, 56)        # the column colour (itch « BG 2 »)


def fade_to(c, col, start, end):
    """Rows from `start` to `end` blended towards col in flat steps, everything below `end` col."""
    lay = Image.new('RGBA', c.size)
    px = lay.load()
    for y in range(c.height):
        t = 0 if y < start else min(1.0, (y - start) / (end - start))
        t = round(t * 6) / 6
        if t:
            for x in range(c.width):
                px[x, y] = col + (round(255 * t),)
    c.alpha_composite(lay)


K = 4
COL_W = 1280                 # the column's width on the page
BANNER_H, GAP, EMBED_H = 360, 20, 720   # itch leaves GAP px of column colour between the banner and the game


def jungle():
    """The background picture at the game's pixel size (x1): the misty jungle, its foot melting into PAGE."""
    c = img('fall-canopy')                               # 688 x 384, misty jungle, the ruins' heads below
    c = tint(c, PAGE, 0.25)
    big = Image.new('RGBA', (c.width, c.height + 40), PAGE + (255,))
    big.alpha_composite(c)
    fade_to(big, PAGE, c.height - 90, c.height)
    return big


def glow_rays(size, cx, cy, n, col, alpha, width, reach):
    """rays() of make_cover, but fading out at `reach` so they stay inside the game's frame."""
    lay = rays(size, cx, cy, n, col, alpha, width, 0.1)
    px = lay.load()
    for y in range(size[1]):
        for x in range(size[0]):
            r, g, b, a = px[x, y]
            if a:
                f = max(0.0, 1 - math.hypot(x - cx, y - cy) / reach)
                px[x, y] = (r, g, b, round(a * round(f * 3) / 3))
    return lay


def build():
    """The background, and the banner and the Embed BG cut out of the very same picture where the column
    covers it (page and column both centred, both from the page's top), so nothing shows where they sit."""
    bg = jungle()
    save(bg.resize((bg.width * K, bg.height * K), Image.NEAREST), 'itch-background.png')
    x0 = (bg.width - COL_W // K) // 2
    cw, bh, gap, eh = COL_W // K, BANNER_H // K, GAP // K, EMBED_H // K
    c = bg.crop((x0, 0, x0 + cw, bh + gap + eh))
    relic = img('relic/relique-complete')
    rx = round(cw * 0.70) - relic.width // 2             # on the right, the « Run game » button stays clear
    ry = bh + gap + (eh - relic.height) // 2 - 4
    hx, hy = rx + 43, ry + 56
    c.alpha_composite(glow_rays(c.size, hx, hy, 18, (255, 226, 150), 0.32, 0.45, 86))
    c.alpha_composite(aura(c.size, hx, hy, [(64, 26), (50, 36)], (255, 226, 160)))
    c.alpha_composite(outline(relic, (255, 246, 210), 2), (rx - 2, ry - 2))
    c.alpha_composite(relic, (rx, ry))
    out = c.resize((c.width * K, c.height * K), Image.NEAREST)
    top = out.crop((0, 0, COL_W, BANNER_H))
    t = title(750)
    top.alpha_composite(t, ((COL_W - t.width) // 2, (BANNER_H - t.height) // 2))
    save(top, 'itch-banner.png')
    save(out.crop((0, BANNER_H + GAP, COL_W, BANNER_H + GAP + EMBED_H)), 'itch-embed.png')


def save(im, name):
    OUT.mkdir(parents=True, exist_ok=True)
    im.convert('RGB').save(OUT / name)
    print(name, im.size)


if __name__ == '__main__':
    build()
