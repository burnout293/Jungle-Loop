"""Jungle Loop (0.81) — l'Oiseau Tempête, le boss du niveau 2 (à la place de l'aigle).

Son choix du 01/12 : la proposition B4 (assets/src/boss2-tempete/propositions/b4.png, 160 px), environ 1,5 fois
plus grande. Pas agrandie (ses pixels seraient plus gros que ceux du reste du jeu) : redessinée à 240 px par
PixelLab (image_to_pixelart, fidèle), fond magenta retiré (assets/src/boss2-tempete/b4-240/b4-240.png), puis
animée par PixelLab (animate_image, 8 images ; index 0 = l'image donnée). Ses gestes :
    vol      b4-240/vol       sur place, un battement d'ailes, éclairs qui crépitent (boucle : f0-f7)
    charge   b4-160/charge    ailes repliées, il fonce (à 160 px : à 240 il couvrirait les trois lignes ; f0-f8)
    ailes    b4-240/ailes     ailes levées, éclairs qui s'amassent (f1-f7), puis rabattues (f8)
    cri      b4-240/cri       le bec grand ouvert pendant la tempête (boucle : f0-f7)
    foudroye b4-240/foudroye  frappé par la foudre, puis il s'affaisse et tombe (f0-f8)
Le jeu lit assets/img/storm-<geste>.png : les images côte à côte, carrées (leur côté = la hauteur de la bande).

    python tools/make_storm_bird.py
"""
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets' / 'src' / 'boss2-tempete'
MOVES = {                      # le geste : (son dossier, ses images)
    'fly': ('b4-240/vol', range(8)),
    'charge': ('b4-160/charge', range(9)),
    'wings': ('b4-240/ailes', range(9)),
    'roar': ('b4-240/cri', range(8)),
    'struck': ('b4-240/foudroye', range(9)),
}


def solid(im):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 128 else (0, 0, 0, 0)
    return im


for move, (folder, idx) in MOVES.items():
    d = SRC / folder
    frames = [solid(Image.open(d / f'f{i}.png').convert('RGBA')) for i in idx]
    F = frames[0].height
    out = Image.new('RGBA', (F * len(frames), F), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * F, 0))
    out.save(ROOT / 'assets' / 'img' / f'storm-{move}.png')
    bg = [Image.alpha_composite(Image.new('RGBA', (F, F), (40, 46, 60, 255)), f).resize((F * 2, F * 2), Image.NEAREST) for f in frames]
    bg[0].save(d.parent / f'{d.name}.gif', save_all=True, append_images=bg[1:], duration=125, loop=0)
    print(f'storm-{move}.png :', len(frames), 'images de', F)
