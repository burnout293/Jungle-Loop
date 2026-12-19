"""The forest's carnivorous plant (0.90), on the ground of its sections: five of PixelLab's tries, from half open to
shut, turned to face him. assets/src/foret-090/plante/ -> assets/img/snapper.png (5 frames on one foot line):
0 half open, 1 open, 2 wide open, 3 closing, 4 shut."""
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/src/foret-090/plante"
W, H = 30, 30
sheet = Image.new("RGBA", (W * 5, H), (0, 0, 0, 0))
for i, name in enumerate(("p8", "p2", "p25", "p22", "p63")):
    im = Image.open(SRC / (name + ".png")).convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a > 127 else 0))
    im = ImageOps.mirror(im.crop(im.getbbox()))
    sheet.paste(im, (W * i + (W - im.width) // 2, H - im.height))
sheet.save(ROOT / "assets/img/snapper.png")
print("snapper", sheet.size)
