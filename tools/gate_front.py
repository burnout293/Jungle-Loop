"""(0.83) A gate's near post, cut out of the whole gate: drawn again in front of him, it makes him go IN through
the gate (behind that post, in front of the rest), his wish of 05/12.

  python tools/gate_front.py <gate.png> <gate-front.png> <row:column,row:column,...> [--left]

Each « row:column »: from that row down (until the next one), the near post is everything from that column to
the right (with --left: everything left of that column). Cut along the post's own side (a straight edge of the
building), never through a picture's middle.

  trans-gate-city:    0:66,95:67,250:70 --left    (the left pylon, nearer: 05/12, « on passe derrière la
                                                   mauvaise partie », the right one was the wrong one)
"""
import sys

import numpy as np
from PIL import Image


def front(src, out, spec, left=False):
    im = np.array(Image.open(src).convert('RGBA'))
    h = im.shape[0]
    cuts = sorted((int(a), int(b)) for a, b in (p.split(':') for p in spec.split(',')))
    for i, (row, col) in enumerate(cuts):
        end = cuts[i + 1][0] if i + 1 < len(cuts) else h
        if left:
            im[row:end, col:, 3] = 0
        else:
            im[row:end, :col, 3] = 0
    Image.fromarray(im).save(out)
    print(out, 'opaque', round(float((im[:, :, 3] > 0).mean()), 3))


if __name__ == '__main__':
    front(*sys.argv[1:4], left='--left' in sys.argv[4:])
