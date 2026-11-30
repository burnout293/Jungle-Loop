"""Jungle Loop (0.79) — les petits boutons un peu moins hauts : 27 pixels au lieu de 30.

Sa demande du 30/11 (Réglages sur téléphone) : « élargis un petit peu les boutons et rétrécis un tout petit peu
leur hauteur ». Chaque btn-<état>-30.png (pierre : assets/img/ui-v2, bois : assets/img/ui-v2/wood) perd 3 rangées
au milieu, là où la planche est unie : ses bords, ses embouts et sa mousse restent entiers.

    python tools/make_short_buttons.py      (écrit btn-<état>-27.png à côté)
"""
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIRS = [ROOT / 'assets' / 'img' / 'ui-v2', ROOT / 'assets' / 'img' / 'ui-v2' / 'wood']
STATES = ['normal', 'hover', 'pressed', 'disabled']
DROP = [14, 15, 16]                  # les rangées retirées (au milieu des 30)

for d in DIRS:
    for st in STATES:
        src = Image.open(d / f'btn-{st}-30.png').convert('RGBA')
        keep = [y for y in range(src.height) if y not in DROP]
        out = Image.new('RGBA', (src.width, len(keep)), (0, 0, 0, 0))
        for i, y in enumerate(keep):
            out.paste(src.crop((0, y, src.width, y + 1)), (0, i))
        out.save(d / f'btn-{st}-27.png')
    print(d.name, 'fait')
