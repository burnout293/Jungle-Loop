"""Jungle Loop (0.78) — Pépito en esprit d'ombre : la variante 5 (assets/src/pepito/fantastiques/5-ombre.png,
PixelLab) découpée en pièces du jeu, et ses expressions.

  python tools/make_pepito.py            les pièces, le Vol, la Sphère, les yeux, meta.json (rig), les planches

Le jeu dessine Pépito en pièces libres (render.gd, draw_hero) : un corps, deux poings, deux chaussures.
  - le corps : la variante sans ses poings ni ses sandales (assets/img/hero-body.png) ;
  - un poing (8 × 8) et une sandale (12 × 9), redessinés au pixel près dans les couleurs de la variante : ses
    poings et ses sandales, penchés et brouillons, ne tournaient pas proprement ;
  - ses yeux : une bande de petites images (assets/img/hero-eyes.png), chacune la fenêtre de son visage (8 × 6)
    avec une expression ; le jeu la pose sur le corps (meta.json, rig.body.eyes), toujours, même pour l'expression
    de base, pour qu'elles se ressemblent toutes.
"""
import json
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'pepito' / 'fantastiques' / '5-ombre.png'
WORK = ROOT / 'assets' / 'src' / 'pepito' / 'ombre'
IMG = ROOT / 'assets' / 'img'

BODY_BOX = (2, 0, 38, 39)          # le corps dans la variante (x0, y0, x1, y1 exclus)
FAR_FIST = (0, 28, 17, 39)         # son poing du fond, collé au corps : retiré
CRYSTAL = (17.5, 20.0)             # le cristal de son sac (dans la variante) : la lueur de la relique
EYES_AT = (28, 15)                 # la fenêtre de ses yeux dans la variante (8 × 6, toute dans l'ombre du visage)
EYES_W, EYES_H = 8, 6
OLD_EYE = [(30, 17), (30, 18), (31, 18), (30, 19), (31, 19), (32, 19)]
FACE = (26, 29, 29)                # l'ombre du visage

PAL = {
    'O': (9, 10, 5), 'o': (2, 2, 2),
    'd': (38, 25, 17), 'm': (75, 49, 31), 'n': (52, 35, 23), 'l': (107, 70, 42), 'h': (146, 97, 57), 'H': (184, 132, 80),
    'k': (47, 74, 28), 'g': (60, 95, 34), 'G': (125, 158, 46), 'Y': (160, 187, 56),
    's': (23, 78, 84), 't': (32, 103, 111), 'T': (39, 131, 153),
    'W': (253, 253, 253), 'L': (190, 237, 247), 'M': (127, 207, 227), 'C': (61, 181, 213),
    'F': FACE, 'f': (16, 17, 17),
}

# un poing de bois, coiffé de mousse, les jointures marquées
FIST = ['..OOOO..',
        '.OgGYGO.',
        'OkgGGgkO',
        'OmdldldO',
        'OmlhhlmO',
        'OnmllmdO',
        '.OnmmdO.',
        '..OOOO..']

# une sandale de bois, la bande turquoise de son écharpe, une feuille dessus ; le bout vers la droite
SHOE = ['....OOO.....',
        '...OgYGO....',
        '..OkgGgOOO..',
        '.OmlTTTtmlO.',
        'OmlltTTtmmlO',
        'OnmmsttsmmdO',
        'OHhhhhhhhhhO',
        'OlllllllllnO',
        '.OOOOOOOOOO.']

# Les expressions : la fenêtre des yeux (8 × 6), son œil (colonnes 1 à 4) et l'œil du fond (6, 7), plus petit.
# « . » laisse l'ombre du visage.
EXPRESSIONS = {
    'determine': ['........',
                  '........',
                  '..C....C',
                  '..WM..MW',
                  '..LWM.WL',
                  '........'],
    'rieur': ['........',
              '........',
              '..WW..W.',
              '.M..M..M',
              '........',
              '........'],
    'clin': ['........',
             '........',
             '.......C',
             '.M..M.MW',
             '..MM..WL',
             '........'],
    'surpris': ['..LW....',
                '.LWWM..W',
                '.MWWL.WM',
                '..MC..C.',
                '........',
                '........'],
    'concentre': ['........',
                  '........',
                  '........',
                  '.MWWM.MW',
                  '........',
                  '........'],
    'inquiet': ['........',
                '....C.C.',
                '...MW.WM',
                '..MWL.L.',
                '........',
                '........'],
    'sonne': ['........',
              '.M.M.M.M',
              '..W...W.',
              '.M.M.M.M',
              '........',
              '........'],
    'ferme': ['........',
              '........',
              '........',
              '........',
              '.MWWM.WM',
              '........'],
}
NAMES = {'determine': 'Déterminé', 'rieur': 'Rieur', 'clin': "Clin d'œil", 'surpris': 'Surpris',
         'concentre': 'Concentré', 'inquiet': 'Inquiet', 'sonne': 'Sonné', 'ferme': 'Yeux fermés'}


def drawn(rows):
    im = Image.new('RGBA', (len(rows[0]), len(rows)), (0, 0, 0, 0))
    px = im.load()
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != '.':
                px[x, y] = PAL[c] + (255,)
    return im


def variant():
    return Image.open(SRC).convert('RGBA')


def body(v):
    """Le corps : la variante sans son poing du fond, ni ses sandales, ni l'autre poing (hors de la boîte)."""
    im = v.copy()
    px = im.load()
    x0, y0, x1, y1 = FAR_FIST
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = (0, 0, 0, 0)
    im = im.crop(BODY_BOX)
    keep = largest(im)                 # (le haut des sandales et un bout de l'autre poing entrent dans la boîte)
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if (x, y) not in keep:
                px[x, y] = (0, 0, 0, 0)
    return im


def largest(im):
    """Les pixels du plus grand morceau d'un seul tenant (en comptant les diagonales)."""
    px = im.load()
    seen, best = set(), set()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] and (x, y) not in seen:
                part, todo = set(), [(x, y)]
                while todo:
                    a, b = todo.pop()
                    if (a, b) in seen or not (0 <= a < im.width and 0 <= b < im.height) or not px[a, b][3]:
                        continue
                    seen.add((a, b))
                    part.add((a, b))
                    todo += [(a + i, b + j) for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j]
                if len(part) > len(best):
                    best = part
    return best


def face_window(v, old_eye=OLD_EYE, face=FACE, at=EYES_AT):
    """La fenêtre des yeux, l'œil de l'image effacé (l'ombre du visage à sa place)."""
    im = v.copy()
    px = im.load()
    for x, y in old_eye:
        px[x, y] = face + (255,)
    x, y = at
    return im.crop((x, y, x + EYES_W, y + EYES_H))


def eyes(v, r=None):
    """Les yeux : une rangée par pose (0 le corps, 1 le Vol), une colonne par expression."""
    bases = [face_window(v)]
    if r is not None:
        bases.append(face_window(r, ROTOR_OLD_EYE, ROTOR_FACE, ROTOR_EYES_AT))
    sheet = Image.new('RGBA', (EYES_W * len(EXPRESSIONS), EYES_H * len(bases)), (0, 0, 0, 0))
    for j, base in enumerate(bases):
        for i, (name, rows) in enumerate(EXPRESSIONS.items()):
            f = base.copy()
            f.alpha_composite(drawn(rows))
            sheet.alpha_composite(f, (i * EYES_W, j * EYES_H))
    return sheet


def is_scarf(p):
    """Un pixel de son écharpe : turquoise, et sombre (le cristal et ses yeux, plus clairs, n'en sont pas)."""
    import colorsys
    h, sat, val = colorsys.rgb_to_hsv(*[c / 255 for c in p[:3]])
    return p[3] and 170 <= h * 360 <= 205 and sat > 0.4 and val <= 0.7


def scarf_path(b):
    """Le haut de son écharpe, colonne par colonne, de gauche à droite (le reflet de l'écharpe dorée y court)."""
    px = b.load()
    out = []
    for x in range(b.width):
        for y in range(b.height):
            if is_scarf(px[x, y]):
                out.append([x, y])
                break
    return out


def rig(b):
    bx, by = BODY_BOX[:2]
    return {
        'w': b.width, 'h': b.height,
        'tx': 22.0,                       # sa verticale (au-dessus de ses pieds), dans l'image du corps
        'hy': 18.0,                       # (les rangées du haut, jusqu'à hy - 6, ondulent au vent : ses feuilles)
        'pack': 0,                        # (aucune colonne gardée immobile : ses feuilles vont jusqu'à gauche)
        'hx': 20.0,
        'gx': CRYSTAL[0] - bx, 'gy': CRYSTAL[1] - by,
        'eyes': {'x': EYES_AT[0] - bx, 'y': EYES_AT[1] - by, 'w': EYES_W, 'h': EYES_H, 'row': 0, 'names': list(EXPRESSIONS)},
    }


# Le Vol : la pose de PixelLab (edit_image_pro_flash du corps, rotor-src.png) : ses feuilles à plat en pales.
ROTOR_BOX = (7, 9, 60, 46)
ROTOR_EYES_AT = (32, 23)            # sa fenêtre des yeux (8 × 6), dans rotor-src.png
ROTOR_OLD_EYE = [(35, 25), (35, 26), (36, 26), (35, 27), (36, 27), (37, 27)]
ROTOR_FACE = (31, 35, 34)
ROTOR_CRYSTAL = (25.5, 29.0)


def rotor_src():
    return Image.open(WORK / 'rotor-src.png').convert('RGBA')


def rotor_rig(r):
    bx, by = ROTOR_BOX[:2]
    return {
        'w': r.width, 'h': r.height,
        'blade': 11,                      # les rangées des pales, serrées et desserrées : elles tournent
        'hx': 33.5 - bx,                  # leur moyeu
        'tx': 30.5 - bx,                  # sa verticale (son tronc)
        'hy': 25.0 - by,
        'gx': ROTOR_CRYSTAL[0] - bx, 'gy': ROTOR_CRYSTAL[1] - by,
        'eyes': {'x': ROTOR_EYES_AT[0] - bx, 'y': ROTOR_EYES_AT[1] - by, 'w': EYES_W, 'h': EYES_H, 'row': 1},
    }


# La Sphère : l'ancienne boule de feuilles (ball-ancien.png) aux couleurs de l'esprit d'ombre, ses yeux redessinés.
LEAF_RAMP = [(26, 41, 16), (32, 56, 22), (47, 74, 28), (60, 95, 34), (91, 128, 41), (125, 158, 46), (160, 187, 56)]
TEAL_RAMP = [(14, 51, 54), (23, 78, 84), (32, 103, 111), (39, 131, 153)]
FACE_RAMP = [(9, 10, 9), (16, 17, 17), (26, 29, 29)]
BALL_FACE = (7, 8, 14, 11)          # l'ombre de son visage dans la boule (x0, y0, x1, y1 exclus)
BALL_EYES = ['C....C.',             # les yeux « déterminé », en plus serré
             'WM..MW.',
             'LWM.WL.']


def _ramp(px, pick, ramp, w, h):
    import colorsys
    pts = [(x, y) for y in range(h) for x in range(w) if px[x, y][3] and pick(*colorsys.rgb_to_hsv(*[c / 255 for c in px[x, y][:3]]))]
    if not pts:
        return set()
    lum = lambda p: 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]
    ls = [lum(px[x, y]) for x, y in pts]
    lo, hi = min(ls), max(ls)
    for (x, y), l in zip(pts, ls):
        t = 0 if hi == lo else (l - lo) / (hi - lo)
        px[x, y] = ramp[min(len(ramp) - 1, int(t * len(ramp)))] + (255,)
    return set(pts)


def ball():
    im = Image.open(WORK / 'ball-ancien.png').convert('RGBA')
    px = im.load()
    w, h = im.size
    src = im.copy().load()
    done = set()
    done |= _ramp(px, lambda hh, s, v: v < 0.24, FACE_RAMP + [(2, 2, 2)][:0], w, h)          # l'ombre et le contour
    done |= _ramp(px, lambda hh, s, v: v >= 0.24 and 0.42 <= hh < 0.62 and s > 0.35, TEAL_RAMP, w, h)   # l'écharpe, les yeux
    done |= _ramp(px, lambda hh, s, v: v >= 0.24 and 0.12 < hh < 0.42, LEAF_RAMP, w, h)     # les feuilles
    x0, y0, x1, y1 = BALL_FACE
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = FACE_RAMP[2] + (255,)
    for j, row in enumerate(BALL_EYES):
        for i, c in enumerate(row):
            if c != '.':
                px[x0 + i, y0 + 1 + j] = PAL[c] + (255,)
    for y in range(h):                                   # le contour, partout le même
        for x in range(w):
            q = src[x, y]
            purple = q[0] > q[1] + 12 and q[2] > q[1] + 12        # (l'ancien contour violet)
            if q[3] and (max(q[:3]) < 40 or purple) and not (x0 <= x < x1 and y0 <= y < y1):
                px[x, y] = PAL['O'] + (255,)
    return im


def font(size):
    try:
        return ImageFont.truetype('arialbd.ttf', size)
    except OSError:
        return None


def sheets(b, fist, shoe, eye_sheet):
    """Les planches pour voir : les expressions sur son visage, et lui monté comme le jeu le monte."""
    n = len(EXPRESSIONS)
    k = 8
    crop = (12, 4, 36, 28)                # son visage et ses feuilles, dans l'image du corps
    cw, ch = (crop[2] - crop[0]) * k, (crop[3] - crop[1]) * k
    sheet = Image.new('RGBA', (n * (cw + 12) + 12, ch + 44), (32, 38, 52, 255))
    d = ImageDraw.Draw(sheet)
    ex, ey = EYES_AT[0] - BODY_BOX[0], EYES_AT[1] - BODY_BOX[1]
    for i, name in enumerate(EXPRESSIONS):
        f = b.copy()
        f.alpha_composite(eye_sheet.crop((i * EYES_W, 0, (i + 1) * EYES_W, EYES_H)), (ex, ey))
        cell = Image.new('RGBA', f.size, (58, 74, 48, 255))
        cell.alpha_composite(f)
        x = 12 + i * (cw + 12)
        sheet.alpha_composite(cell.crop(crop).resize((cw, ch), Image.NEAREST), (x, 34))
        d.text((x + 4, 8), NAMES[name], fill=(255, 211, 92), font=font(18))
    sheet.save(WORK / 'expressions.png')
    # lui, monté : corps, poings, sandales (la pose de course du jeu, en gros)
    W, H = 64, 64
    feet = (32, 58)
    im = Image.new('RGBA', (W, H), (58, 74, 48, 255))
    far = lambda p: Image.alpha_composite(p, Image.new('RGBA', p.size, (16, 12, 40, 0)))
    R = rig(b)
    def put(p, cx, cy, dim=False):
        q = p.copy()
        if dim:
            px = q.load()
            for yy in range(q.height):
                for xx in range(q.width):
                    r, g, bb, a = px[xx, yy]
                    if a:
                        px[xx, yy] = (int(r * 0.62 + 16 * 0.38), int(g * 0.62 + 12 * 0.38), int(bb * 0.62 + 40 * 0.38), a)
        im.alpha_composite(q, (round(feet[0] + cx - q.width / 2), round(feet[1] + cy - q.height / 2)))
    put(shoe, -8, -5, True)
    put(fist, -5, -21, True)
    bx0 = feet[0] - 1 - R['tx']
    by0 = feet[1] - 11 - R['h']
    f = b.copy()
    f.alpha_composite(eye_sheet.crop((0, 0, EYES_W, EYES_H)), (R['eyes']['x'], R['eyes']['y']))
    im.alpha_composite(f, (round(bx0), round(by0)))
    put(shoe, 7, -5)
    put(fist, 9, -21)
    big = im.resize((W * 6, H * 6), Image.NEAREST)
    old = Image.open(ROOT / 'assets' / 'src' / 'pepito' / 'actuel.png').convert('RGBA')
    oc = Image.new('RGBA', (W, H), (58, 74, 48, 255))
    oc.alpha_composite(old, ((W - old.width) // 2, H - old.height - 6))
    pair = Image.new('RGBA', (W * 12 + 30, H * 6 + 40), (32, 38, 52, 255))
    pair.alpha_composite(oc.resize((W * 6, H * 6), Image.NEAREST), (10, 30))
    pair.alpha_composite(big, (W * 6 + 20, 30))
    d = ImageDraw.Draw(pair)
    d.text((14, 6), 'Avant', fill=(255, 211, 92), font=font(18))
    d.text((W * 6 + 24, 6), 'Esprit d\'ombre, monté comme en jeu', fill=(255, 211, 92), font=font(18))
    pair.save(WORK / 'monte.png')


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    v = variant()
    b = body(v)
    fist, shoe = drawn(FIST), drawn(SHOE)
    r = rotor_src().crop(ROTOR_BOX)
    eye_sheet = eyes(v, rotor_src())
    # l'expression de base peinte dans les images (les vignettes, l'avatar les montrent ainsi)
    E, RE = rig(b)['eyes'], rotor_rig(r)['eyes']
    b.alpha_composite(eye_sheet.crop((0, 0, EYES_W, EYES_H)), (E['x'], E['y']))
    r.alpha_composite(eye_sheet.crop((0, EYES_H, EYES_W, 2 * EYES_H)), (RE['x'], RE['y']))
    b.save(IMG / 'hero-body.png')
    r.save(IMG / 'hero-rotor.png')
    fist.save(IMG / 'hero-fist.png')
    shoe.save(IMG / 'hero-shoe.png')
    eye_sheet.save(IMG / 'hero-eyes.png')
    meta_path = IMG / 'meta.json'
    meta = json.loads(meta_path.read_text(encoding='utf-8'))
    old = meta['rig']['body']
    meta['rig']['body'] = rig(b)
    meta['rig']['body']['scarf'] = scarf_path(b)
    meta['rig']['rotor'] = rotor_rig(r)
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    sheets(b, fist, shoe, eye_sheet)
    bl = ball()
    bl.save(IMG / 'hero-ball.png')
    bl.resize((bl.width * 10, bl.height * 10), Image.NEAREST).save(WORK / 'ball-apercu.png')
    print('corps', b.size, '(avant', old['w'], 'x', old['h'], ')', 'poing', fist.size, 'sandale', shoe.size,
          'yeux', len(EXPRESSIONS))


if __name__ == '__main__':
    main()
