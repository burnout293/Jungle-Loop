"""The itch.io page theme: Background, Banner and Embed BG, made from the game's own pictures, each at one
whole pixel size so every picture stays the game's pixel for pixel.

    python tools/make_itch_theme.py      writes store/images/itch-*.png

- Background (itch-background.png): the misty jungle at dusk (fall-canopy) at x4, its foot fading into the
  page colour PAGE, so the page can be longer than the picture. Set it « no repeat », « top center ».
- Banner (itch-banner.png): the ruins in daylight (bg-far) with the title plaque, the column's width (1280).
- Embed BG (itch-embed.png): the relic shining over the ruins, 1280 x 720 like the game's frame; the relic on
  the right so the « Run game » button in the middle covers nothing.
"""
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


def background():
    k = 4
    c = img('fall-canopy')                               # 688 x 384, misty jungle, the ruins' heads below
    c = tint(c, PAGE, 0.25)
    h = c.height + 40                                    # room under it to melt into the page colour
    big = Image.new('RGBA', (c.width, h), PAGE + (255,))
    big.alpha_composite(c)
    fade_to(big, PAGE, c.height - 90, c.height)
    out = big.resize((big.width * k, big.height * k), Image.NEAREST)
    save(out, 'itch-background.png')


def banner_and_embed(w=1280, bh=360, eh=720, k=4, x0=250):
    """One scene cut in two: the banner is its sky, the Embed BG right under it its ruins, so the two meet
    without a seam when itch puts them one above the other (and still each stands alone)."""
    relic = img('relic/relique-complete')
    cw, bch, ech = w // k, bh // k, eh // k
    bg = img('bg-far')                                   # 768 x 320, the ruins in daylight
    c = bg.crop((x0, 0, x0 + cw, bch + ech))
    c = tint(c, (255, 190, 110), 0.18)
    rx = round(cw * 0.72) - relic.width // 2             # on the right, the « Run game » button stays clear
    ry = bch + (ech - relic.height) // 2 - 6
    hx, hy = rx + 43, ry + 56
    c.alpha_composite(rays(c.size, hx, hy, 18, (255, 236, 160), 0.3, 0.45, 0.1))
    c.alpha_composite(aura(c.size, hx, hy, [(70, 30), (56, 40)], (255, 236, 180)))
    c.alpha_composite(outline(relic, (255, 246, 210), 2), (rx - 2, ry - 2))
    c.alpha_composite(relic, (rx, ry))
    vignette(c, (30, 16, 10), 0.3)
    out = c.resize((w, bh + eh), Image.NEAREST)
    top = out.crop((0, 0, w, bh))
    t = title(750)
    top.alpha_composite(t, ((w - t.width) // 2, (bh - t.height) // 2 + 4))
    save(top, 'itch-banner.png')
    save(out.crop((0, bh, w, bh + eh)), 'itch-embed.png')


def save(im, name):
    OUT.mkdir(parents=True, exist_ok=True)
    im.convert('RGB').save(OUT / name)
    print(name, im.size)


if __name__ == '__main__':
    background()
    banner_and_embed()
