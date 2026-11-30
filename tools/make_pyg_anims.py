"""Jungle Loop (0.79) — les pygmées au repos : calumet, dormir, aiguiser sa lance, tambour, moustiques.

Ses choix du 30/11 (« anime les 5 ») : chaque proposition fixe (assets/src/pygmies/propositions/<n>-<nom>.png,
PixelLab edit_image_pro_flash) animée par PixelLab (animate_image, 8 images, la dernière épinglée sur la
première : elle boucle). Les images brutes : assets/src/pygmies/anim-src/<nom>/f0-f8.png (f0 = l'image donnée).
Le jeu lit assets/img/scene-pyg-<nom>.png : 8 images de 64 × 64 côte à côte (f0 à f7 ; f8 revient à f0).

    python tools/make_pyg_anims.py <nom> <job_id>     télécharge les images d'un travail PixelLab, puis la bande
    python tools/make_pyg_anims.py                    refait toutes les bandes et leur planche (GIF compris)
"""
import pathlib
import sys
import urllib.request

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'pygmies' / 'anim-src'
IMG = ROOT / 'assets' / 'img'
NAMES = ['calumet', 'dort', 'aiguise', 'tambour', 'moustiques']
F = 64


def fetch(name, job):
    import time
    import urllib.error
    d = SRC / name
    d.mkdir(parents=True, exist_ok=True)
    for _ in range(60):                  # (423 while PixelLab is still at it)
        try:
            urllib.request.urlopen(f'https://api.pixellab.ai/mcp/images/{job}/download?index=0')
            break
        except urllib.error.HTTPError as e:
            if e.code != 423:
                raise
            time.sleep(10)
    for i in range(9):
        url = f'https://api.pixellab.ai/mcp/images/{job}/download?index={i}'
        urllib.request.urlretrieve(url, d / f'f{i}.png')
    print(name, '9 images')


def solid(im):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 128 else (0, 0, 0, 0)
    return im


def strip(name):
    d = SRC / name
    frames = [solid(Image.open(d / f'f{i}.png').convert('RGBA')) for i in range(8)]
    out = Image.new('RGBA', (F * 8, F), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * F, 0))
    out.save(IMG / f'scene-pyg-{name}.png')
    bg = [Image.alpha_composite(Image.new('RGBA', (F, F), (40, 46, 60, 255)), f).resize((F * 4, F * 4), Image.NEAREST) for f in frames]
    bg[0].save(d.parent / f'{name}.gif', save_all=True, append_images=bg[1:], duration=140, loop=0)


if __name__ == '__main__':
    if len(sys.argv) == 3:
        fetch(sys.argv[1], sys.argv[2])
        strip(sys.argv[1])
    else:
        for n in NAMES:
            if (SRC / n).is_dir():
                strip(n)
        print('bandes refaites')
