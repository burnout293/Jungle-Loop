"""Jungle Loop (0.78) — les émotions de P.I.F., dessinées sur l'écran de sa visière.

P.I.F. (assets/src/pif/H.png, PixelLab) a pour visage un petit écran de 7 × 4 pixels : chaque émotion y est une
expression d'écran, dessinée au pixel près, et le voyant orange du dessus prend la couleur de l'humeur. Le reste
du drone ne bouge pas : une émotion se pose sur n'importe quelle image de ses animations (même écran, même place).

  python tools/make_pif.py

Sorties : assets/src/pif/emotions/<émotion>.png (28 × 28) et assets/src/pif/emotions/planche.png ; ses
animations (plus bas) ; et pour le jeu, assets/img/pif.png, pif-faces.png et meta.json « pif » (game()).
"""
import pathlib

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'pif' / 'H.png'
OUT = ROOT / 'assets' / 'src' / 'pif' / 'emotions'

SCREEN = (12, 10, 7, 4)            # l'écran de la visière : x, y, largeur, hauteur
SCREEN_BG = (7, 35, 55)            # son fond (072337)
LIGHT = [(12, 5), (13, 5), (12, 6), (13, 6)]   # le voyant du dessus

# émotion : (dessin de l'écran, ligne par ligne : # vif, + atténué, . fond), couleur vive, couleur atténuée, voyant
EMOTIONS = {
    'blase': (None, None, None, None),                                    # l'original : les yeux en biais, l'ennui
    'agace': (['#.....#', '.##.##.', '.......', '..###..'], (255, 138, 61), (90, 42, 16), (255, 59, 48)),
    'sarcastique': (['.......', '###.###', '......#', '...##+.'], (9, 236, 244), (12, 65, 87), None),
    'inquiet': (['..#.#..', '.#...#.', '.......', '...#...'], (184, 246, 255), (58, 93, 106), (255, 211, 92)),
    'surpris': (['##...##', '##...##', '.......', '...#...'], (255, 255, 255), (106, 138, 154), (255, 255, 255)),
    'abattu': (['.......', '###.###', '.#...#.', '..###..'], (63, 143, 216), (18, 48, 74), (74, 106, 154)),
    'fier': (['.#...#.', '#.#.#.#', '.#...#.', '..###..'], (124, 255, 106), (29, 74, 42), (124, 255, 106)),
}
NAMES = {'blase': 'Blasé', 'agace': 'Agacé', 'sarcastique': 'Sarcastique', 'inquiet': 'Inquiet',
         'surpris': 'Surpris', 'abattu': 'Abattu', 'fier': 'Fier'}


def _light(px, col):
    """Le voyant repeint : la luminosité de chaque pixel reportée sur la couleur de l'humeur."""
    for x, y in LIGHT:
        r, g, b, a = px[x, y]
        l = max(r, g, b) / 255.0
        px[x, y] = (int(col[0] * l), int(col[1] * l), int(col[2] * l), a)


def face(base, name):
    pattern, bright, dim, light = EMOTIONS[name]
    im = base.copy()
    if pattern is None:
        return im
    px = im.load()
    x0, y0, w, h = SCREEN
    for j in range(h):
        for i in range(w):
            c = pattern[j][i]
            px[x0 + i, y0 + j] = (bright if c == '#' else (dim if c == '+' else SCREEN_BG)) + (255,)
    if light is not None:
        _light(px, light)
    return im


def main():
    base = Image.open(SRC).convert('RGBA')
    OUT.mkdir(parents=True, exist_ok=True)
    ims = []
    for name in EMOTIONS:
        im = face(base, name)
        im.save(OUT / (name + '.png'))
        ims.append((name, im))
    k = 8
    sheet = Image.new('RGBA', (len(ims) * (28 * k + 12) + 12, 28 * k + 40), (32, 38, 52, 255))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype('arialbd.ttf', 18)
    except OSError:
        font = None
    for i, (name, im) in enumerate(ims):
        x = 12 + i * (28 * k + 12)
        sheet.alpha_composite(im.resize((28 * k, 28 * k), Image.NEAREST), (x, 30))
        d.text((x + 4, 6), NAMES[name], fill=(255, 211, 92), font=font)
    sheet.save(OUT / 'planche.png')
    print('émotions :', ', '.join(n for n, _ in ims))


# ---------- les animations : toutes partent de la même image et y reviennent (elles s'enchaînent) ----------
# Une image de 48 × 48, P.I.F. posé en (10, 10). « se retourne » et « sursaute » viennent de PixelLab
# (animate_image, assets/src/pif/anim-src/<nom>/f0-f8.png, la première et la dernière épinglées sur la pose de
# départ) ; « fonce » est faite ici, au pixel près. Sorties : assets/src/pif/anim/<nom>.png (9 images côte à
# côte, la dernière identique à la première) et <nom>.gif pour les voir.

ANIM_SRC = ROOT / 'assets' / 'src' / 'pif' / 'anim-src'
ANIM_OUT = ROOT / 'assets' / 'src' / 'pif' / 'anim'
FRAME = 48
AT = (10, 10)
INK = (26, 16, 36, 255)
GOLD = (255, 211, 92, 255)


def _base(h):
    im = Image.new('RGBA', (FRAME, FRAME), (0, 0, 0, 0))
    im.alpha_composite(h, AT)
    return im


def _shear(im, k):
    """Penché : chaque rangée décalée de k pixels par rangée au-dessus du milieu (en avant si k > 0)."""
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    box = im.getbbox()
    mid = (box[1] + box[3]) / 2.0
    for y in range(im.height):
        dx = round((mid - y) * k)
        out.paste(im.crop((0, y, im.width, y + 1)), (dx, y))
    return out


def _shift(im, dx, dy):
    """La même image décalée de (dx, dy), le reste transparent."""
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    out.paste(im, (dx, dy), im)
    return out


def _ghost(im, a):
    g = im.copy()
    px = g.load()
    for y in range(g.height):
        for x in range(g.width):
            r, gg, b, al = px[x, y]
            if al:
                px[x, y] = (126, 232, 255, int(al * a))
    return g


def fonce(h):
    """Il fonce : recule d'un rien, part en avant penché, traînées et images fantômes derrière, freine, revient."""
    base = _base(h)
    dxs = [0, -2, 2, 6, 9, 9, 6, 3, 0]
    lean = [0, -0.06, 0.15, 0.18, 0.18, 0.12, 0.0, -0.06, 0]
    lines = [None, None, (0.6, 10), (1.0, 14), (1.0, 14), (0.7, 10), (0.35, 6), None, None]
    frames = []
    box = base.getbbox()
    for i in range(9):
        f = Image.new('RGBA', base.size, (0, 0, 0, 0))
        if 2 <= i <= 5:                              # images fantômes, aux places d'avant
            for back, a in ((1, 0.35), (2, 0.18)):
                j = max(0, i - back)
                f.alpha_composite(_ghost(_shift(_shear(base, lean[j]), dxs[j], 0), a))
        if lines[i] is not None:                     # traînées de vitesse derrière lui
            a, n = lines[i]
            d = ImageDraw.Draw(f)
            left = box[0] + dxs[i] - 2
            for row, extra in ((box[1] + 5, 0), (box[1] + 10, 4), (box[1] + 15, 1), (box[1] + 20, 3)):
                length = n - extra
                x0 = max(0, left - length)
                d.line([(x0, row), (left - 1, row)], fill=(126, 232, 255, int(150 * a)))
                d.line([(max(0, left - length // 2), row), (left - 1, row)], fill=(255, 255, 255, int(230 * a)))
        f.alpha_composite(_shift(_shear(base, lean[i]), dxs[i], 0))
        frames.append(f)
    frames[-1] = base
    return frames


def _bang(f, x, y):
    """Un « ! » doré bordé d'encre."""
    px = f.load()
    for (cx, cy) in [(x, y + k) for k in range(4)] + [(x, y + 5)]:
        for (ox, oy) in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            if 0 <= cx + ox < f.width and 0 <= cy + oy < f.height and px[cx + ox, cy + oy][3] == 0:
                px[cx + ox, cy + oy] = INK
    for (cx, cy) in [(x, y + k) for k in range(4)] + [(x, y + 5)]:
        px[cx, cy] = GOLD


def sursaute(h):
    """Il sursaute : les images de PixelLab (rotors qui s'affolent), le saut amplifié, un « ! »."""
    base = _base(h)
    dys = [0, 1, -5, -9, -8, -5, -2, -1, 0]
    frames = []
    for i in range(9):
        src = Image.open(ANIM_SRC / 'sursaute' / ('f%d.png' % i)).convert('RGBA')
        f = _shift(src, 0, dys[i])
        if 2 <= i <= 5:
            _bang(f, 41, 3)
        frames.append(f)
    frames[0] = base
    frames[-1] = base
    return frames


def retourne(h):
    """Il se retourne : face à nous, vers la gauche, puis revient (PixelLab tel quel)."""
    base = _base(h)
    frames = [Image.open(ANIM_SRC / 'retourne' / ('f%d.png' % i)).convert('RGBA') for i in range(9)]
    frames[0] = base
    frames[-1] = base
    return frames


def anims():
    h = Image.open(SRC).convert('RGBA')
    ANIM_OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, fn in (('fonce', fonce), ('sursaute', sursaute), ('retourne', retourne)):
        frames = fn(h)
        strip = Image.new('RGBA', (FRAME * len(frames), FRAME), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.alpha_composite(f, (i * FRAME, 0))
        strip.save(ANIM_OUT / (name + '.png'))
        bg = [Image.alpha_composite(Image.new('RGBA', f.size, (58, 74, 48, 255)), f).resize((FRAME * 4, FRAME * 4), Image.NEAREST)
              for f in frames[:-1]]                  # (la boucle : la dernière image est la première)
        hold = [Image.alpha_composite(Image.new('RGBA', frames[0].size, (58, 74, 48, 255)), frames[0]).resize((FRAME * 4, FRAME * 4), Image.NEAREST)] * 4
        (bg + hold)[0].save(ANIM_OUT / (name + '.gif'), save_all=True, append_images=(bg + hold)[1:], duration=85, loop=0)
        rows.append((name, frames))
    k = 4
    sheet = Image.new('RGBA', (9 * (FRAME * k + 6) + 140, len(rows) * (FRAME * k + 10) + 10), (32, 38, 52, 255))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype('arialbd.ttf', 20)
    except OSError:
        font = None
    for r, (name, frames) in enumerate(rows):
        y = 10 + r * (FRAME * k + 10)
        d.text((8, y + FRAME * k // 2 - 10), {'fonce': 'Fonce', 'sursaute': 'Sursaute', 'retourne': 'Se retourne'}[name],
               fill=(255, 211, 92), font=font)
        for i, f in enumerate(frames):
            x = 140 + i * (FRAME * k + 6)
            cell = Image.alpha_composite(Image.new('RGBA', f.size, (58, 74, 48, 255)), f)
            sheet.alpha_composite(cell.resize((FRAME * k, FRAME * k), Image.NEAREST), (x, y))
    sheet.save(ANIM_OUT / 'planche.png')
    print('animations :', ', '.join(n for n, _ in rows))


# ---------- pour le jeu (0.78) : assets/img/pif.png, pif-faces.png, meta.json « pif » ----------
# pif.png : des images de 48 × 48 côte à côte, la n° 0 immobile, puis les 7 du milieu de chaque animation (la
# première et la dernière de chacune sont l'image immobile). pif-faces.png : la visière (écran et voyant, 7 × 9)
# de chaque humeur, que le jeu pose sur l'image immobile (render.gd, _draw_pif).
GAME_ANIMS = (('fonce', fonce), ('sursaute', sursaute), ('retourne', retourne))
FACE_BOX = (12, 5, 19, 14)          # dans H.png : le voyant (en haut) jusqu'au bas de l'écran


def game():
    import json
    h = Image.open(SRC).convert('RGBA')
    frames = [_base(h)]
    spans = {}
    for name, fn in GAME_ANIMS:
        mid = fn(h)[1:-1]
        spans[name] = [len(frames), len(frames) + len(mid) - 1]
        frames += mid
    sheet = Image.new('RGBA', (FRAME * len(frames), FRAME), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.alpha_composite(f, (i * FRAME, 0))
    img = ROOT / 'assets' / 'img'
    sheet.save(img / 'pif.png')
    x0, y0, x1, y1 = FACE_BOX
    w, hh = x1 - x0, y1 - y0
    faces = Image.new('RGBA', (w * len(EMOTIONS), hh), (0, 0, 0, 0))
    for i, name in enumerate(EMOTIONS):
        faces.alpha_composite(face(h, name).crop(FACE_BOX), (i * w, 0))
    faces.save(img / 'pif-faces.png')
    meta_path = img / 'meta.json'
    meta = json.loads(meta_path.read_text(encoding='utf-8'))
    meta['pif'] = {'frame': FRAME, 'anims': spans, 'face': [AT[0] + x0, AT[1] + y0, w, hh], 'faces': list(EMOTIONS)}
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=1) + chr(10), encoding='utf-8')
    print('jeu :', len(frames), 'images', spans)


if __name__ == '__main__':
    main()
    anims()
    game()
