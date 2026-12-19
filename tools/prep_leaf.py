"""The shield's leaf (0.90): four of PixelLab's tries, lying, leaning, upright, leaning the other way: one turn.
assets/src/foret-090/feuille/ -> assets/img/leaf.png (4 frames, each centred in its square)."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/src/foret-090/feuille"
SIDE = 16
sheet = Image.new("RGBA", (SIDE * 4, SIDE), (0, 0, 0, 0))
for i, name in enumerate(("f10", "f0", "f9", "f8")):
    im = Image.open(SRC / (name + ".png")).convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a > 127 else 0))
    im = im.crop(im.getbbox())
    sheet.paste(im, (SIDE * i + (SIDE - im.width) // 2, (SIDE - im.height) // 2))
sheet.save(ROOT / "assets/img/leaf.png")
print("leaf", sheet.size)
