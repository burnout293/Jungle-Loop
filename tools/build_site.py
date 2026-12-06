"""(0.70) Jungle Loop's web site, next to the game on GitHub Pages (the site\\ folder, branch main):
  infos.html             the portal: play, give your opinion, the changelog, the roadmap, the stores, the dev library
  journal.html           the full changelog (reglages/changements.txt)
  feuille-de-route.html  the roadmap (reglages/feuille-de-route.txt)
  dev/index.html         the dev library: every proposal, mock-up and picture of the game, by folder
  site.css               their look (retours.html, the feedback form, shares it)
Run from the game's folder:   python tools/build_site.py
                              python tools/build_site.py --dev   (0.81) the dev library only: the pictures of
                              work not yet published, the portal and the changelog left as the game online is
The dev library copies: ../Archives/Jungle-Loop/propositions/*, ../Archives/Jungle-Loop/boss2, the game's own
pictures (assets/img, top level). Never a password file, a .psd or a text file of the archive."""
import html
import pathlib
import re
import shutil

HERE = pathlib.Path(__file__).resolve().parent.parent
SITE = HERE / 'site'
ARCH = HERE.parent / 'Archives' / 'Jungle-Loop'
VERSION = next(l.split('"')[1] for l in (HERE / 'scripts' / 'main.gd').read_text(encoding='utf-8').splitlines() if l.startswith('const VERSION'))

CSS = '''@font-face { font-family: "Silkscreen"; src: url("fonts/Silkscreen-Regular.ttf") format("truetype"); font-display: swap; }
@font-face { font-family: "Silkscreen"; src: url("fonts/Silkscreen-Bold.ttf") format("truetype"); font-weight: 700; font-display: swap; }
:root { --bg: #0a0f14; --panel: #16201c; --panel2: #1d2a24; --ink: #fff8e6; --dim: #c9d6c3; --gold: #ffd35c;
  --leaf: #6cc22e; --relic: #5cf2e0; --edge: #2b3b2f; }
* { box-sizing: border-box; }
body { margin: 0; color: var(--ink); font: 16px/1.55 system-ui, -apple-system, "Segoe UI", sans-serif;
  background: radial-gradient(ellipse at 50% -10%, #1f3a2a 0%, var(--bg) 60%) fixed, var(--bg); min-height: 100vh; }
a { color: var(--gold); }
nav { display: flex; flex-wrap: wrap; gap: 6px; justify-content: center; padding: 12px 12px 0; }
nav a { font: 700 13px "Silkscreen", monospace; text-decoration: none; color: var(--dim); padding: 8px 10px;
  border: 2px solid #1a1024; border-radius: 6px; background: var(--panel); box-shadow: 0 0 0 1px var(--edge) inset; }
nav a.on, nav a:hover { color: #2a1a08; background: var(--gold); }
main { max-width: 860px; margin: 0 auto; padding: 22px 16px 56px; }
h1 { font: 700 30px/1.1 "Silkscreen", monospace; color: var(--gold); margin: 8px 0 6px; text-shadow: 0 3px 0 #1a1024; }
h2 { font: 700 19px "Silkscreen", monospace; color: var(--gold); margin: 30px 0 10px; }
h3 { font: 700 15px "Silkscreen", monospace; color: var(--relic); margin: 18px 0 6px; }
.sub { color: var(--dim); margin: 0 0 18px; }
.cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(230px, 1fr)); gap: 12px; }
.card { display: block; text-decoration: none; color: var(--ink); background: var(--panel); border: 2px solid #1a1024;
  border-radius: 8px; padding: 14px; box-shadow: 0 0 0 2px var(--edge) inset, 0 5px 0 #05070a; }
.card b { display: block; font: 700 15px "Silkscreen", monospace; color: var(--gold); margin-bottom: 4px; }
.card:hover { transform: translateY(-2px); }
.play { display: inline-block; margin: 6px 0 4px; padding: 14px 26px; border: 2px solid #1a1024; border-radius: 8px;
  background: linear-gradient(#ffe48a, var(--gold) 55%, #d9a92c); color: #2a1a08; text-decoration: none;
  font: 700 20px "Silkscreen", monospace; box-shadow: 0 4px 0 #8a6516; }
.soon { color: var(--dim); font-size: 13px; }
ul.notes { padding-left: 20px; margin: 6px 0; } ul.notes li { margin: 3px 0; }
.ver { background: var(--panel); border: 2px solid #1a1024; border-radius: 8px; padding: 10px 16px; margin: 12px 0;
  box-shadow: 0 0 0 2px var(--edge) inset; }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(120px, 1fr)); gap: 10px; }
.grid a { display: flex; flex-direction: column; align-items: center; gap: 4px; text-decoration: none; color: var(--dim);
  font-size: 11px; background: var(--panel2); border-radius: 6px; padding: 8px 6px; border: 1px solid var(--edge); word-break: break-all; }
.grid img { max-width: 100%; height: 90px; object-fit: contain; image-rendering: pixelated; }
footer { color: var(--dim); font-size: 13px; text-align: center; margin-top: 30px; }
'''

NAV = [('infos.html', 'Accueil'), ('./', 'Jouer'), ('retours.html', 'Ton avis'), ('journal.html', 'Journal'),
       ('feuille-de-route.html', 'Feuille de route'), ('dev/index.html', 'Dev-library')]


def page(name, title, body, depth=0):
    up = '../' * depth
    nav = ''.join(f'<a href="{up}{h}"{" class=on" if h == name else ""}>{t}</a>' for h, t in NAV)
    return f'''<!doctype html>
<html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Jungle Loop — {html.escape(title)}</title><link rel="icon" href="{up}index.icon.png"><link rel="stylesheet" href="{up}site.css"></head>
<body><nav>{nav}</nav><main>
{body}
<footer>Jungle Loop {VERSION} · <a href="{up}confidentialite.html">confidentialité</a></footer>
</main></body></html>
'''


def sections(path, opener):
    out = []
    for raw in path.read_text(encoding='utf-8').splitlines():
        line = raw.strip()
        if not line or line.startswith('#'):
            continue
        if opener(line):
            out.append([line, []])
        elif out:
            out[-1][1].append(line)
    return out



PICS = ('.png', '.gif', '.jpg', '.webp')          # (0.82: the films, animated WebP)


def _minor(v):
    return '.'.join(v.split('.')[:2])


def dev_files():
    """[(file, version)]: the game's pictures and their sources (assets/img, assets/src: the version that shipped
    them, from git), the archive's proposals (their folder's version). Named after their folder, so that two
    « planche.png » do not meet."""
    import re
    import subprocess
    out = []
    ver_of_commit = {}
    def commit_version(h, subject):
        m = re.match(r'(?:Godot )?(\d+\.\d+)', subject)
        if m:
            return m.group(1)
        if h not in ver_of_commit:
            txt = subprocess.run(['git', 'show', f'{h}:scripts/main.gd'], cwd=HERE, capture_output=True, text=True, encoding='utf-8').stdout
            v = next((l.split('"')[1] for l in txt.splitlines() if l.startswith('const VERSION')), VERSION)
            major, minor = v.split('.')[:2]
            ver_of_commit[h] = f'{major}.{int(minor) + 1}'          # (work between two versions: the next one)
        return ver_of_commit[h]
    added = {}
    log = subprocess.run(['git', 'log', '--diff-filter=A', '--name-only', '--format=@@%H %s', '--', 'assets/img', 'assets/src'],
                         cwd=HERE, capture_output=True, text=True, encoding='utf-8').stdout
    cur = None
    for line in log.splitlines():
        if line.startswith('@@'):
            h, _, subj = line[2:].partition(' ')
            cur = commit_version(h, subj)
        elif line.strip():
            added[line.strip()] = cur                 # (oldest last: the first addition wins)
    for root in ['assets/img', 'assets/src']:
        for f in sorted((HERE / root).rglob('*')):
            if not f.is_file() or f.suffix.lower() not in PICS:
                continue
            rel = f.relative_to(HERE).as_posix()
            ver = added.get(rel, _minor(VERSION))
            name = rel.replace('assets/img/', 'jeu-').replace('assets/src/', '').replace('/', '-')
            out.append((f, ver, name))
    if (ARCH / 'propositions').is_dir():
        for d in (ARCH / 'propositions').iterdir():
            ver = d.name if re.match(r'\d+\.\d+$', d.name) else '0.58'     # (« skins » : the 0.58 urns)
            for f in sorted(d.rglob('*')):
                if f.is_file() and f.suffix.lower() in PICS and 'mot-de-passe' not in f.name                         and 'img' not in f.relative_to(d).parts[:-1]:      # (0.85: img/ = what a web mock-up loads)
                    out.append((f, ver, 'archive-' + f.relative_to(d).as_posix().replace('/', '-')))
    for folder, ver in [('animations', '0.72'), ('boss2', '0.60')]:
        if (ARCH / folder).is_dir():
            for f in sorted((ARCH / folder).rglob('*')):
                if f.is_file() and f.suffix.lower() in PICS:
                    out.append((f, ver, folder + '-' + f.relative_to(ARCH / folder).as_posix().replace('/', '-')))
    return [((f, name), ver) for f, ver, name in out]

def build(dev_only=False):
    (SITE / 'site.css').write_text(CSS, encoding='utf-8')
    if dev_only:
        build_dev()
        return
    # the portal
    body = f'''<h1>Jungle Loop</h1>
<p class="sub">Une course infinie en pixel art : Pépito a volé la relique du temple, et toute la jungle lui court après.</p>
<a class="play" href="./">JOUER</a>
<h2>Le jeu</h2>
<div class="cards">
<a class="card" href="retours.html"><b>Ton avis</b>Un bug, une idée : écris-le, l'auteur le reçoit tout de suite.</a>
<a class="card" href="journal.html"><b>Journal</b>Tous les changements, version par version (aujourd'hui {VERSION}).</a>
<a class="card" href="feuille-de-route.html"><b>Feuille de route</b>Ce qui est en cours, ce qui est prévu, les idées.</a>
<a class="card" href="dev/index.html"><b>Dev-library</b>Toutes les propositions, maquettes et images du jeu.</a>
</div>
<h2>Magasins</h2>
<div class="cards">
<div class="card"><b>Steam</b><span class="soon">Bientôt.</span></div>
<div class="card"><b>Google Play</b><span class="soon">Bientôt.</span></div>
</div>'''
    (SITE / 'infos.html').write_text(page('infos.html', 'le portail', body), encoding='utf-8')
    # the changelog
    parts = sections(HERE / 'reglages' / 'changements.txt', lambda l: l.startswith('='))
    body = '<h1>Journal</h1><p class="sub">Tous les changements, la version la plus récente en premier.</p>'
    for head, lines in parts:
        items = ''.join(f'<li>{html.escape(l)}</li>' for l in lines)
        body += f'<div class="ver"><h3>Version {html.escape(head[1:].strip())}</h3><ul class="notes">{items}</ul></div>'
    (SITE / 'journal.html').write_text(page('journal.html', 'journal', body), encoding='utf-8')
    # the roadmap
    parts = sections(HERE / 'reglages' / 'feuille-de-route.txt', lambda l: l.startswith('[') and l.endswith(']'))
    body = '<h1>Feuille de route</h1><p class="sub">Où va le jeu. Tes idées comptent : <a href="retours.html">donne ton avis</a>.</p>'
    for head, lines in parts:
        items = ''.join(f'<li>{html.escape(l)}</li>' for l in lines)
        body += f'<div class="ver"><h3>{html.escape(head[1:-1])}</h3><ul class="notes">{items}</ul></div>'
    (SITE / 'feuille-de-route.html').write_text(page('feuille-de-route.html', 'feuille de route', body), encoding='utf-8')
    build_dev()


def web_mockups():
    """(0.85) The web mock-ups: a proposal folder holding .html pages is copied whole (pages and their img/), so they
    open from the library as they are. Returns {version: [(folder, [page names])]}."""
    found = {}
    if (ARCH / 'propositions').is_dir():
        for d in (ARCH / 'propositions').iterdir():
            if not re.match(r'\d+\.\d+$', d.name):
                continue
            for sub in sorted(p for p in d.iterdir() if p.is_dir()):
                pages = sorted(f.name for f in sub.glob('*.html'))
                if pages:
                    found.setdefault(d.name, []).append((sub, pages))
    return found


def build_dev():
    """The dev library (0.79, his demand: every picture made, tests too, sorted by version number only)."""
    dev = SITE / 'dev'
    mockups = web_mockups()
    for old in ['animations', 'assets', 'boss2', 'maquettes', 'propositions']:      # (the old galleries by folder)
        if (dev / old).is_dir():
            shutil.rmtree(dev / old)
    by_version = {}
    for src, ver in dev_files():
        by_version.setdefault(ver, []).append(src)
    galleries = []
    for ver in sorted(by_version, key=lambda v: tuple(int(x) for x in v.split('.')), reverse=True):
        out = dev / ver
        out.mkdir(parents=True, exist_ok=True)
        cells = ''
        for f, name in sorted(by_version[ver], key=lambda fn: fn[1]):
            if not (out / name).exists() or (out / name).stat().st_size != f.stat().st_size:
                shutil.copy2(f, out / name)
            n = html.escape(name)
            cells += f'<a href="{ver}/{n}"><img src="{ver}/{n}" alt="" loading="lazy">{n}</a>'
        pages = ''
        for sub, names in mockups.get(ver, []):
            dest = out / ('maquettes-' + sub.name)
            if dest.exists():
                shutil.rmtree(dest)
            shutil.copytree(sub, dest, ignore=lambda at, names: [n for n in names if pathlib.Path(at) == sub and n.startswith('capture-')])   # (their pictures are already in the grid)
            for n in names:
                link = html.escape(f'{ver}/{dest.name}/{n}')
                pages += f'<a class="card" href="{link}"><b>{html.escape(n[:-5])}</b>Maquette web : ouvre-la et essaie-la.</a>'
        if pages:
            pages = f'<div class="cards">{pages}</div>'
        galleries.append(f'<h2>Version {ver}</h2>{pages}<div class="grid">{cells}</div>')
    body = ('<h1>Dev-library</h1><p class="sub">Toutes les images faites pour le jeu, essais compris, rangées par version. '
            'Touche une image pour la voir en grand.</p>' + ''.join(galleries))
    (dev / 'index.html').write_text(page('dev/index.html', 'dev-library', body, depth=1), encoding='utf-8')
    print('site :', VERSION, '·', len(galleries), 'versions dans dev/')


if __name__ == '__main__':
    import sys
    build(dev_only='--dev' in sys.argv)
