"""Jungle Loop (0.77) — le kit d'interface, découpé en 9 (reglages/plan-interface.md, méthode B).

Chaque pièce source (PixelLab, assets/src/ui-kit/<matière>/<pièce>.png) a ses quatre marges : les coins sont
gardés tels quels, les bords et le centre seront répétés par Godot (StyleBoxTexture, mode « tile »). Pour que la
répétition ne montre pas de couture, l'outil raccourcit le milieu de chaque axe à la longueur dont la dernière
colonne (ou rangée) ressemble le plus à la première, et qui se raccorde au coin d'en face.

Sorties : assets/img/ui-kit/<matière>/<pièce>.png, et assets/img/ui-kit/<matière>/kit.json (les marges de chaque
pièce, en pixels d'art), lus par scripts/ui_kit.gd.

  python tools/make_ui_kit.py
"""
import json
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'ui-kit'
OUT = ROOT / 'assets' / 'img' / 'ui-kit'

# pièce : (gauche, droite, haut, bas) gardés entiers, et la plus courte longueur répétée tolérée (x, y)
PIECES = {
    'wood': {
        'frame': ((18, 18, 27, 18), (8, 8)),
        'card': ((6, 6, 6, 6), (8, 6)), 'card-sel': ((6, 6, 6, 6), (8, 6)),
        'inset': ((6, 6, 6, 6), (8, 6)), 'inset-on': ((6, 6, 6, 6), (8, 6)),
        'tab': ((6, 6, 5, 8), (8, 4)), 'tab-hover': ((6, 6, 5, 8), (8, 4)), 'tab-sel': ((6, 6, 5, 8), (8, 4)),
        'tag-gold': ((5, 5, 5, 5), (6, 4)), 'tag-blue': ((5, 5, 5, 5), (6, 4)), 'tag-red': ((5, 5, 5, 5), (6, 4)),
    },
}
GOLD = (255, 211, 92)
TEAL = (126, 232, 255)


# ---------- les pièces tirées de la carte (une seule matière : aucune nouvelle génération) ----------

def _scale(im, k, hue=None):
    """Chaque pixel assombri (ou éclairci) de k ; avec hue (r, g, b), sa luminosité reportée sur cette teinte."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if hue is not None:
                l = (0.3 * r + 0.59 * g + 0.11 * b) / 255.0
                r, g, b = (hue[0] * l * 1.6, hue[1] * l * 1.6, hue[2] * l * 1.6)
            px[x, y] = (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)), a)
    return out


def _rim(im, col):
    """Le contour extérieur (les pixels qui touchent le vide) dans la couleur col : le liseré d'un état."""
    out = im.copy()
    src = im.load()
    px = out.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                continue
            edge = x == 0 or y == 0 or x == w - 1 or y == h - 1 or any(
                src[x + dx, y + dy][3] == 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if edge:
                px[x, y] = col + (255,)
    return out


def _thick(im, rows, k):
    """Une épaisseur sous la pièce : ses dernières rangées répétées plus bas, assombries (le relief d'un bouton)."""
    w, h = im.size
    out = Image.new('RGBA', (w, h + rows), (0, 0, 0, 0))
    base = _scale(im.crop((0, h - 1, w, h)), k)
    for i in range(rows):
        out.paste(base, (0, h - 1 + i + 1))
    out.alpha_composite(im, (0, 0))
    return out


def derive_wood():
    """La carte (PixelLab, assets/src/ui-kit/wood/card-src.png) donne la carte, l'encart, l'onglet et les
    étiquettes ; le bouton en bois donne la gemme posée sur les cadres."""
    d = SRC / 'wood'
    src = d / 'card-src.png'
    if not src.exists():
        return
    base = Image.open(src).convert('RGBA')
    base = base.crop(base.getbbox())
    card = _scale(base, 0.6)                                  # juste un peu plus claire que le fond d'un cadre
    card.save(d / 'card.png')
    _rim(card, GOLD).save(d / 'card-sel.png')
    inset = _scale(base, 0.4).transpose(Image.FLIP_TOP_BOTTOM)   # plus sombre, l'éclairage en bas : creusé
    inset.save(d / 'inset.png')
    _rim(inset, TEAL).save(d / 'inset-on.png')
    tab = _thick(_scale(base, 0.68), 2, 0.5)                  # une épaisseur en bas : en relief
    tab.save(d / 'tab.png')
    _thick(_scale(base, 0.8), 2, 0.5).save(d / 'tab-hover.png')
    _rim(_thick(_scale(base, 0.86), 2, 0.5), GOLD).save(d / 'tab-sel.png')
    for name, hue in (('gold', (255, 200, 60)), ('blue', (60, 130, 200)), ('red', (190, 60, 60))):   # (or : franc, pas brun)
        _scale(base, 1.15 if name == 'gold' else 1.0, hue).save(d / ('tag-%s.png' % name))
    btn = ROOT / 'assets' / 'img' / 'ui-v2' / 'wood' / 'btn-normal-50.png'
    if btn.exists():
        (OUT / 'wood').mkdir(parents=True, exist_ok=True)
        Image.open(btn).convert('RGBA').crop((12, 21, 21, 31)).save(OUT / 'wood' / 'gem.png')


def _line(px, w, h, axis, i):
    if axis == 'x':
        return [px[i, y] for y in range(h)]
    return [px[x, i] for x in range(w)]


def _d(a, b):
    n = 0
    for p, q in zip(a, b):
        if p[3] < 128 and q[3] < 128:
            continue
        n += sum(abs(p[k] - q[k]) for k in range(3)) + abs(p[3] - q[3])
    return n


def seamless(im, axis, m0, m1, min_len):
    """Le milieu [m0, m0 + L) le plus court qui se répète sans couture et se raccorde au coin d'en face ; l'image
    refaite : premier coin, ce milieu, dernier coin."""
    w, h = im.size
    size = w if axis == 'x' else h
    px = im.load()
    best = None
    first = _line(px, w, h, axis, m0)
    corner = _line(px, w, h, axis, size - m1)
    for L in range(min_len, size - m0 - m1 + 1):
        nxt = _line(px, w, h, axis, m0 + L) if m0 + L < size else corner
        cost = _d(nxt, first) + _d(nxt, corner)
        if best is None or cost < best[0]:
            best = (cost, L)
    L = best[1]
    if axis == 'x':
        out = Image.new('RGBA', (m0 + L + m1, h))
        out.paste(im.crop((0, 0, m0 + L, h)), (0, 0))
        out.paste(im.crop((w - m1, 0, w, h)), (m0 + L, 0))
    else:
        out = Image.new('RGBA', (w, m0 + L + m1))
        out.paste(im.crop((0, 0, w, m0 + L)), (0, 0))
        out.paste(im.crop((0, h - m1, w, h)), (0, m0 + L))
    return out, L, best[0]


def build(mat):
    meta = {}
    (OUT / mat).mkdir(parents=True, exist_ok=True)
    for name, ((l, r, t, b), (mx, my)) in PIECES[mat].items():
        src = SRC / mat / (name + '.png')
        if not src.exists():
            continue
        im = Image.open(src).convert('RGBA')
        im = im.crop(im.getbbox())
        im, lx, cx = seamless(im, 'x', l, r, mx)
        im, ly, cy = seamless(im, 'y', t, b, my)
        im.save(OUT / mat / (name + '.png'))
        meta[name] = {'margins': [l, r, t, b], 'size': list(im.size), 'tile': [lx, ly]}
        print(mat, name, im.size, 'milieu', lx, 'x', ly, 'couture', cx, cy)
    (OUT / mat / 'kit.json').write_text(json.dumps(meta, indent=1), encoding='utf-8')


if __name__ == '__main__':
    derive_wood()
    for mat in PIECES:
        build(mat)
