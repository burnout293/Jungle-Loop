"""Jungle Loop (0.76) — la grande cascade de la forêt, animée sans génération.

Entrées (PixelLab, dans assets/src/falls/) :
  cliff.png  la falaise et sa cascade, de profil, base plate ;
  wing.png   la végétation de gauche, haute contre la falaise, qui diminue jusqu'à rien.
Sorties (assets/img/) :
  forest-falls.png       la falaise en 8 images côte à côte : l'eau coule (des bandes de lumière descendent
                         dans ses pixels, la forme ne change pas) ;
  forest-falls-wing.png  la végétation en 8 images : le haut des arbres se balance d'un pixel ;
  forest-falls-birds.png les oiseaux de la falaise (une rangée de 8 images par groupe, BIRDS) : seuls les pixels
                         qui changent, posés par-dessus la falaise de temps en temps (render.gd, FALLS_BIRDS).
Les oiseaux : animate_image de PixelLab sur un carré de 48 de la falaise (assets/src/falls/birds/<nom>/f0-f8.png,
f0 l'entrée, f8 revenu à elle).
Le jeu (render.gd, draw_falls) pose la falaise, la végétation à gauche et la même retournée à droite.

  python tools/make_falls.py
"""
import math
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'falls'
OUT = ROOT / 'assets' / 'img'
N = 8                     # images par boucle
BAND = 11.0               # hauteur d'une bande de lumière dans l'eau (pixels)


def is_water(c):
    r, g, b, a = c
    if a < 200:
        return False
    hi = max(r, g, b)
    lo = min(r, g, b)
    return (b >= r + 18 and b >= g - 6 and hi >= 150) or (lo >= 190)


def water_mask(im):
    """Les pixels d'eau : clairs et bleutés, et seulement la plus grande zone d'un seul tenant (le filet d'eau et
    son écume), pour ne pas faire scintiller le ventre blanc d'un toucan."""
    w, h = im.size
    px = im.load()
    cand = {(x, y) for y in range(h) for x in range(w) if is_water(px[x, y])}
    best = set()
    seen = set()
    for p in cand:
        if p in seen:
            continue
        zone = set()
        todo = [p]
        seen.add(p)
        while todo:
            x, y = todo.pop()
            zone.add((x, y))
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in cand and q not in seen:
                        seen.add(q)
                        todo.append(q)
        if len(zone) > len(best):
            best = zone
    return best


def falls(cliff):
    w, h = cliff.size
    px = cliff.load()
    mask = water_mask(cliff)
    cols = sorted({px[x, y] for (x, y) in mask}, key=lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2])
    rank = {c: i for i, c in enumerate(cols)}
    k = len(cols) - 1
    strip = Image.new('RGBA', (w * N, h), (0, 0, 0, 0))
    for f in range(N):
        fr = cliff.copy()
        fp = fr.load()
        for (x, y) in mask:
            ph = (y / BAND - f / N + 0.37 * math.sin(x * 1.7)) * 2 * math.pi
            d = round(1.15 * math.sin(ph))
            i = max(0, min(k, rank[px[x, y]] + d * max(1, k // 6)))
            fp[x, y] = cols[i]
        strip.paste(fr, (f * w, 0))
    return strip, len(mask)


def sway(wing):
    """Le haut se balance (un pixel au plus), le pied ne bouge pas."""
    w, h = wing.size
    strip = Image.new('RGBA', (w * N, h), (0, 0, 0, 0))
    for f in range(N):
        fr = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        for y in range(h):
            up = 1.0 - y / h
            s = round(1.2 * up * up * math.sin(2 * math.pi * f / N + y * 0.05))
            row = wing.crop((0, y, w, y + 1))
            fr.paste(row, (s, y))
        strip.paste(fr, (f * w, 0))
    return strip


# leur carré dans la falaise rognée, et la zone de l'oiseau dans ce carré (x0, y0, x1, y1) : ce qui est hors zone
# (le bord de la cascade près des perroquets, les feuilles sous le petit toucan) n'est jamais repris, l'animation
# l'ayant redessiné.
BIRDS = [('parrots', 121, 65, (4, 4, 39, 45)), ('toucan1', 178, 75, (4, 4, 44, 37)), ('toucan2', 191, 154, (4, 4, 44, 30))]
SPECK = 5                                                 # un groupe de moins de pixels : du bruit, enlevé


def birds(cliff):
    """Pour chaque groupe, ses images 1 à 8, réduites aux pixels qui diffèrent de la falaise."""
    have = [b for b in BIRDS if (SRC / 'birds' / b[0] / 'f8.png').exists()]
    if not have:
        return None
    size = 48
    strip = Image.new('RGBA', (size * N, size * len(have)), (0, 0, 0, 0))
    cp = cliff.load()
    for row, (name, bx, by, zone) in enumerate(have):
        for k in range(N):
            fr = Image.open(SRC / 'birds' / name / ('f%d.png' % (k + 1))).convert('RGBA')
            fp = fr.load()
            out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
            op = out.load()
            keep = set()
            for y in range(zone[1], zone[3]):
                for x in range(zone[0], zone[2]):
                    o = cp[bx + x, by + y]
                    c = fp[x, y]
                    if sum(abs(o[i] - c[i]) for i in range(3)) > 40:
                        keep.add((x, y))
            for (x, y) in _no_specks(keep):
                c = fp[x, y]
                op[x, y] = (c[0], c[1], c[2], 255)
            strip.paste(out, (k * size, row * size))
    return strip, [b[0] for b in have]


def _no_specks(pts):
    out = set()
    seen = set()
    for p in pts:
        if p in seen:
            continue
        zone = []
        todo = [p]
        seen.add(p)
        while todo:
            x, y = todo.pop()
            zone.append((x, y))
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in pts and q not in seen:
                        seen.add(q)
                        todo.append(q)
        if len(zone) >= SPECK:
            out.update(zone)
    return out


def trim(im):
    return im.crop(im.getbbox())                          # (sa base posée sur le sol : la dernière rangée pleine)


if __name__ == '__main__':
    cliff = trim(Image.open(SRC / 'cliff.png').convert('RGBA'))
    s, n = falls(cliff)
    s.save(OUT / 'forest-falls.png')
    print('forest-falls', cliff.size, 'eau', n, 'pixels')
    b = birds(cliff)
    if b is not None:
        b[0].save(OUT / 'forest-falls-birds.png')
        print('forest-falls-birds', b[1])
    if (SRC / 'wing.png').exists():
        wing = trim(Image.open(SRC / 'wing.png').convert('RGBA'))
        sway(wing).save(OUT / 'forest-falls-wing.png')
        print('forest-falls-wing', wing.size)
