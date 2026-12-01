"""Jungle Loop (0.81) — l'Oiseau Tempête, le boss du niveau 2 (à la place de l'aigle).

Son choix du 01/12 : la proposition B4 (assets/src/boss2-tempete/propositions/b4.png, 160 px), environ 1,5 fois
plus grande. Pas agrandie (ses pixels seraient plus gros que ceux du reste du jeu) : redessinée à 240 px par
PixelLab (image_to_pixelart, fidèle), fond magenta retiré (assets/src/boss2-tempete/b4-240/b4-240.png), puis
animée par PixelLab (animate_image, 8 images, la dernière épinglée sur la première : vol sur place, un battement
d'ailes, les éclairs qui crépitent) : b4-240/vol/f0-f8.png. Le jeu lit assets/img/storm-fly.png : f0 à f7 côte à
côte (240 × 240 chacune).

    python tools/make_storm_bird.py
"""
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'boss2-tempete' / 'b4-240' / 'vol'
F = 240
N = 8


def solid(im):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 128 else (0, 0, 0, 0)
    return im


frames = [solid(Image.open(SRC / f'f{i}.png').convert('RGBA')) for i in range(N)]
out = Image.new('RGBA', (F * N, F), (0, 0, 0, 0))
for i, f in enumerate(frames):
    out.alpha_composite(f, (i * F, 0))
out.save(ROOT / 'assets' / 'img' / 'storm-fly.png')
bg = [Image.alpha_composite(Image.new('RGBA', (F, F), (40, 46, 60, 255)), f).resize((F * 2, F * 2), Image.NEAREST) for f in frames]
bg[0].save(SRC.parent / 'vol.gif', save_all=True, append_images=bg[1:], duration=125, loop=0)
print('storm-fly.png :', N, 'images de', F)
