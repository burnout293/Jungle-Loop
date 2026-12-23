"""Level 3, the Gulf (scripts/gulf.gd): its scenery, made only of the game's own pictures.
gulf-bg    what lies under the heights' clouds (fall-pinnacles), beside its mirror: it loops
gulf-mid   the forest's great waterfall and a pinnacle of the heights, hazy, standing apart
gulf-mist  the heights' mist, in the shade
"""
import pathlib
import numpy as np
from PIL import Image, ImageOps
D = pathlib.Path(__file__).resolve().parent.parent / 'assets/img'
op = lambda n: Image.open(D / f'{n}.png').convert('RGBA')

def veil(im, col, k):
    a = np.asarray(im).astype(float); a[..., :3] = a[..., :3] * (1 - k) + np.array(col) * k
    return Image.fromarray(a.round().clip(0, 255).astype('uint8'))

p = op('fall-pinnacles').crop((0, 22, 688, 342))
bg = Image.new('RGBA', (1376, 320)); bg.paste(p, (0, 0)); bg.paste(ImageOps.mirror(p), (688, 0))
# a far pinnacle where the two halves meet, or their mirror shows
def far(k):
    a = np.asarray(veil(op('pano-heights-piton'), (126, 160, 158), k)).astype(float).copy()
    a[..., 3] *= np.clip((270 - np.arange(a.shape[0])) / 90.0, 0, 1)[:, None]
    return Image.fromarray(a.round().astype('uint8'))
bg.alpha_composite(far(.74).crop((0, 0, 337, 290)), (498, 30))
bg.save(D / 'gulf-bg.png')

mid = Image.new('RGBA', (1420, 320))
falls = op('forest-falls'); fw = falls.width // 8 if falls.width % 8 == 0 else 317
import json
meta = json.loads((D / 'meta.json').read_text(encoding='utf-8')) if (D / 'meta.json').exists() else {}
fr = falls.crop((0, 0, fw, falls.height))
pit = op('pano-heights-piton')
for im, x in ((fr, 60), (pit, 560), (ImageOps.mirror(fr), 1010)):
    top = 20 if im is pit else 34
    v = np.asarray(veil(im, (92, 132, 130), .30)).astype(float).copy()
    rows = np.arange(v.shape[0]) + top                                     # its foot melts into the haze: nothing cut
    v[..., 3] *= np.clip((286 - rows) / 56.0, 0, 1)[:, None]
    mid.alpha_composite(Image.fromarray(v.round().astype('uint8')), (x, top), (0, 0, im.width, min(im.height, 300)))
mid.save(D / 'gulf-mid.png')
veil(op('heights-mist'), (58, 104, 104), .45).save(D / 'gulf-mist.png')
print(fw, bg.size, mid.size)
