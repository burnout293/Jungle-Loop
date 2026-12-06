"""(0.85) Puts the web export on itch.io (https://buly293.itch.io/jungle-loop) with butler, itch.io's own tool.
Called by tools/publish_web.py at each publication, so the two pages always carry the same version.

    python tools/publish_itch.py            (after the export; publish_web.py calls it by itself)
    python tools/publish_itch.py --dry      (builds export/itch only, pushes nothing)

What is pushed: export/web/* plus what publish_web.py puts beside the game on the site (version.txt,
nouveautes.txt, web/*.js), gathered in export/itch, to the channel « html5 » with the version as
--userversion. butler only sends what changed.

butler: on the PATH, or tools/butler/butler.exe (not in git), or the itch app's own copy. Its key: `butler login`
once (a page of itch.io opens, accept), or BUTLER_API_KEY in the environment. Without butler, it says so and
stops without failing the site's publication.
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys

TARGET = 'buly293/jungle-loop:html5'

here = pathlib.Path(__file__).resolve().parent.parent
web = here / 'export' / 'web'
stage = here / 'export' / 'itch'


def find_butler():
    found = shutil.which('butler')
    if found:
        return found
    for p in [here / 'tools' / 'butler' / 'butler.exe',
              pathlib.Path(os.environ.get('APPDATA', '')) / 'itch' / 'broth' / 'butler' / 'versions']:
        if p.is_file():
            return str(p)
        if p.is_dir():                                   # the itch app keeps one folder per version
            exes = sorted(p.glob('*/butler.exe'))
            if exes:
                return str(exes[-1])
    return None


def main():
    version = re.search(r'const VERSION := "([\d.]+)"', (here / 'scripts' / 'main.gd').read_text(encoding='utf-8')).group(1)
    if not (web / 'index.pck').exists():
        sys.exit('export/web est vide : fais l\'export d\'abord.')
    if stage.exists():
        shutil.rmtree(stage)
    shutil.copytree(web, stage)
    (stage / 'version.txt').write_text(version + '\n', encoding='utf-8', newline='\n')
    notes = here / 'reglages' / 'nouveautes.txt'
    if notes.exists():
        shutil.copy2(notes, stage / 'nouveautes.txt')
    for f in (here / 'web').glob('*.js'):
        shutil.copy2(f, stage / f.name)
    if '--dry' in sys.argv:
        print(f'itch.io : {version} prête dans {stage} (rien envoyé, --dry)')
        return 0
    butler = find_butler()
    if not butler:
        print('itch.io : butler introuvable, rien envoyé. Voir README « Publier » (tools/butler/butler.exe, puis butler login).')
        return 2
    r = subprocess.run([butler, 'push', str(stage), TARGET, '--userversion', version, '--if-changed'])
    if r.returncode != 0:
        print('itch.io : butler a échoué (clé ? « butler login » une fois).')
        return r.returncode
    print(f'itch.io : {version} envoyée sur {TARGET}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
