"""(0.83) The dungeon in two: its deck was floating (his remark of 05/12). Variant « piliers »: the dungeon's
skull pillar (dungeon-pillar.png) made tall enough to reach the floor from the deck: its base on the floor,
then courses of stones (its own colours, two half stones over one whole, in turn), then its skull panel and its
cap, which go under the deck. The game shows its bottom part, as tall as the room under the deck.

  python tools/make_deck_pillar.py      -> assets/img/dungeon-pillar-tall.png
"""
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets/img/dungeon-pillar.png'
OUT = ROOT / 'assets/img/dungeon-pillar-tall.png'
HEIGHT = 220
TOP = 62          # rows 0..TOP: cap and skull panel; TOP.. its base (kept at the bottom)
COURSE = 9        # a course of stones, rows
SHAFT = (4, 34)   # the shaft's columns (as wide as the skull panel's frame)


def main():
    src = np.array(Image.open(SRC).convert('RGBA'))
    h, w = src.shape[:2]
    top, base = src[:TOP], src[TOP:]
    shaft_h = HEIGHT - h
    # colours from its base stones: outline, shadow, face, light
    ink = src[70, 0, :3]
    face = np.median(base[4:12, 6:16, :3].reshape(-1, 3), axis=0).astype(np.uint8)
    lit = np.clip(face.astype(int) + 22, 0, 255).astype(np.uint8)
    dark = np.clip(face.astype(int) - 18, 0, 255).astype(np.uint8)
    shaft = np.zeros((shaft_h, w, 4), np.uint8)
    x0, x1 = SHAFT
    y = 0
    k = 0
    while y < shaft_h:
        cuts = [x0, x1] if k % 2 == 0 else [x0, (x0 + x1) // 2, x1]
        for a, b in zip(cuts, cuts[1:]):
            for yy in range(y, min(shaft_h, y + COURSE)):
                for xx in range(a, b):
                    edge = yy == y or xx == a or xx == b - 1 or yy == y + COURSE - 1
                    if edge:
                        col = ink
                    elif yy == y + 1:
                        col = lit
                    elif yy >= y + COURSE - 3 or xx == b - 2:
                        col = dark
                    else:
                        col = face
                    shaft[yy, xx, :3] = col
                    shaft[yy, xx, 3] = 255
        y += COURSE - 1
        k += 1
    out = np.concatenate([top, shaft, base], axis=0)
    Image.fromarray(out).save(OUT)
    print(OUT.name, out.shape[1], 'x', out.shape[0])


if __name__ == '__main__':
    main()
