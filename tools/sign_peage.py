"""(0.83) The city's toll gate (PixelLab) said « TOLL » on its neon sign: « PÉAGE » drawn in its place, in the
sign's own colours (light tube, a darker glow under it). Its front (the near pylon): tools/gate_front.py.

  python tools/sign_peage.py <in.png> <out.png>
"""
import sys

import numpy as np
from PIL import Image

BOX = (97, 71, 136, 88)          # the sign's inside (its light frame round it is kept)
BG, BG_EDGE = '#431d60', '#5e1b75'
TUBE, GLOW = '#e868ef', '#821b90'
LETTERS = {
    'P': ["#####.", "######", "##..##", "##..##", "######", "#####.", "##....", "##....", "##....", "##...."],
    'E': ["######", "######", "##....", "##....", "#####.", "#####.", "##....", "##....", "######", "######"],
    'A': [".####.", "######", "##..##", "##..##", "######", "######", "##..##", "##..##", "##..##", "##..##"],
    'G': [".#####", "######", "##....", "##....", "##.###", "##.###", "##..##", "##..##", "######", ".####."],
}
ACCENT = ["...##.", "..##.."]   # over the É, two rows above it, a row apart


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def main(src, out):
    im = np.array(Image.open(src).convert('RGBA'))
    x0, y0, x1, y1 = BOX
    im[y0:y1 + 1, x0:x1 + 1, :3] = rgb(BG_EDGE)
    im[y0 + 1:y1, x0 + 1:x1, :3] = rgb(BG)
    ink = np.zeros(im.shape[:2], bool)
    x = 98
    top = 76
    for i, ch in enumerate('PEAGE'):
        rows = LETTERS[ch]
        for r, line in enumerate(rows):
            for c, v in enumerate(line):
                if v == '#':
                    ink[top + r, x + c] = True
        if i == 1:                                   # É
            for r, line in enumerate(ACCENT):
                for c, v in enumerate(line):
                    if v == '#':
                        ink[top - 3 + r, x + c] = True
        x += 8
    glow = (np.roll(ink, 1, 0) | np.roll(ink, 1, 1)) & ~ink
    glow[:y0 + 1, :] = False
    glow[y1:, :] = False
    im[glow, :3] = rgb(GLOW)
    im[ink, :3] = rgb(TUBE)
    Image.fromarray(im).save(out)
    print('ok')


if __name__ == '__main__':
    main(*sys.argv[1:3])
