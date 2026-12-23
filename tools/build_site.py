"""(0.70) Jungle Loop's web site, next to the game on GitHub Pages (the site\\ folder, branch main):
  infos.html             the portal: play, give your opinion, the changelog, the roadmap, the stores, the dev library
                         (0.86: from web/portail/accueil.html, its pictures and three.js copied to portail/)
  journal.html           the full changelog (reglages/changements.txt)
  feuille-de-route.html  the roadmap (reglages/feuille-de-route.txt)
  dev/index.html         the dev library: every proposal, mock-up and picture of the game, by folder
  site.css               their look (retours.html, the feedback form, shares it)
  galerie.js             (0.86) the lightbox of the Dev-library's pictures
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

# (0.86) The look of the portal (« Relique », his choice of 06/12/2026: mock-up B in mock-up A's colours), shared by
# every page: the jungle behind, darkened, the page bar at the very top, glass panels.
CSS = """@font-face { font-family: "Silkscreen"; src: url("fonts/Silkscreen-Regular.ttf") format("truetype"); font-display: swap; }
@font-face { font-family: "Silkscreen"; src: url("fonts/Silkscreen-Bold.ttf") format("truetype"); font-weight: 700; font-display: swap; }
:root { --abyss: #061012; --moss: #1c3532; --mist: #a9c1bd; --ink: #eef3ea; --torch: #ffb547; --ember: #ff7a2a; --relic: #5cf2e0;
  --glass: rgba(8, 22, 22, .62); --bg: var(--abyss); --panel: var(--glass); --panel2: rgba(255,240,210,.05); --dim: var(--mist);
  --gold: var(--torch); --leaf: #6cc22e; --edge: rgba(255,240,210,.12); color-scheme: dark; }
* { box-sizing: border-box; }
html { overflow-x: clip; }
body { margin: 0; color: var(--ink); background: var(--abyss); font: 16px/1.6 "Segoe UI Variable Text", "Segoe UI", system-ui, sans-serif; min-height: 100vh; }
body::before { content: ""; position: fixed; inset: 0; z-index: -1; pointer-events: none;
  background: linear-gradient(180deg, rgba(6,16,18,.55), rgba(6,16,18,.8) 50%, rgba(6,16,18,.96)),
    url("portail/img/jungle-small.webp") 50% 35% / cover no-repeat;
  filter: sepia(.25); image-rendering: pixelated; }
a { color: var(--torch); }
:focus-visible { outline: 3px solid var(--relic); outline-offset: 3px; }

/* the site's pages, at the very top */
.pages { position: sticky; top: 0; z-index: 10; }
.pages nav { width: min(1180px, 92vw); margin: 0 auto; display: flex; align-items: center; gap: 4px; padding: 14px 0; overflow-x: auto; scrollbar-width: none; }
.pages::before { content: ""; position: absolute; inset: 0; z-index: -1; background: rgba(6,16,18,.72); backdrop-filter: blur(12px) saturate(1.2);
  -webkit-backdrop-filter: blur(12px) saturate(1.2); box-shadow: 0 1px 0 rgba(255,181,71,.25); }
.pages a { flex: none; font: 700 13px "Silkscreen", monospace; color: var(--mist); text-decoration: none; padding: 9px 12px; border-radius: 4px; position: relative; }
.pages a:hover { color: var(--ink); background: rgba(255,240,210,.08); }
.pages a[aria-current] { color: #fff1cf; }
.pages a[aria-current]::after { content: ""; position: absolute; left: 12px; right: 12px; bottom: 3px; height: 3px; background: var(--torch); box-shadow: 0 0 10px var(--torch); }
.pages .home { color: var(--torch); margin-right: auto; padding-left: 0; }
.pages .out { color: #ff8a8a; }
@media (max-width: 800px) { .pages .home { display: none; } }

main { max-width: 900px; margin: 0 auto; padding: 34px 16px 56px; }
h1 { font: 700 clamp(30px, 5vw, 46px)/1.05 "Silkscreen", monospace; color: #fff1cf; margin: 8px 0 8px; text-shadow: 0 4px 0 #1a0d05; }
h2 { font: 700 21px "Silkscreen", monospace; color: #fff1cf; margin: 38px 0 12px; text-shadow: 0 3px 0 #1a0d05; }
h3 { font: 700 15px "Silkscreen", monospace; color: var(--torch); margin: 4px 0 8px; }
.sub { color: var(--mist); margin: 0 0 22px; max-width: 62ch; }
.cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(230px, 1fr)); gap: 12px; margin-bottom: 14px; }
.card { display: block; text-decoration: none; color: var(--ink); background: var(--glass); border-radius: 14px; padding: 16px 18px;
  backdrop-filter: blur(8px); -webkit-backdrop-filter: blur(8px); box-shadow: 0 0 0 1px var(--edge) inset; transition: background .2s; }
.card b { display: block; font: 700 15px "Silkscreen", monospace; color: var(--torch); margin-bottom: 4px; }
a.card:hover { background: rgba(255,181,71,.16); }
.play { display: inline-block; font: 700 15px "Silkscreen", monospace; text-decoration: none; padding: 16px 22px; border-radius: 4px;
  color: #2a1407; background: linear-gradient(#ffe08a, var(--torch) 60%, #d9822c); box-shadow: 0 5px 0 #6b3510, 0 0 40px rgba(255,160,60,.35); }
.soon { color: var(--mist); font-size: 13px; }
ul.notes { padding-left: 20px; margin: 6px 0; } ul.notes li { margin: 4px 0; color: #dfe8e2; }
.ver { background: var(--glass); border-radius: 14px; padding: 14px 20px; margin: 14px 0; backdrop-filter: blur(10px); -webkit-backdrop-filter: blur(10px);
  box-shadow: 0 0 0 1px var(--edge) inset, 0 20px 50px rgba(0,0,0,.35); }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(132px, 1fr)); gap: 10px; }
.grid a { display: flex; flex-direction: column; align-items: center; gap: 6px; text-decoration: none; color: var(--mist); cursor: zoom-in;
  font-size: 11px; background: var(--glass); border-radius: 10px; padding: 10px 6px 8px; word-break: break-all; text-align: center;
  box-shadow: 0 0 0 1px var(--edge) inset; transition: background .2s, transform .2s; }
.grid a:hover { background: rgba(255,181,71,.16); transform: translateY(-2px); }
.grid img { max-width: 100%; height: 96px; object-fit: contain; image-rendering: pixelated; }
footer { color: var(--mist); font: 12px "Silkscreen", monospace; text-align: center; margin-top: 36px; opacity: .8; }
footer a { color: inherit; }

/* the lightbox (galerie.js): a picture in full, the previous and next ones of its group */
#lb { border: 0; padding: 0; background: transparent; overflow: visible; max-width: 96vw; color: var(--ink); }
#lb::backdrop { background: rgba(4,10,10,.86); backdrop-filter: blur(10px) saturate(.6); }
#lb .frame { display: grid; place-items: center; min-width: min(320px, 90vw); min-height: 200px; border-radius: 14px;
  background: repeating-conic-gradient(#0e1a1a 0 25%, #132322 0 50%) 0 0 / 16px 16px;
  box-shadow: 0 0 0 1px rgba(255,181,71,.5), 0 0 80px rgba(255,150,60,.22); }
#lb img { display: block; max-width: 94vw; max-height: 80vh; min-width: min(240px, 90vw); object-fit: contain; image-rendering: pixelated; }
#lb .bar { display: flex; justify-content: space-between; align-items: center; gap: 12px; margin-top: 12px; font: 12px "Silkscreen", monospace; }
#lb .bar span { text-align: center; word-break: break-all; }
#lb button, #lb .bar a { font: inherit; color: var(--ink); background: rgba(255,240,210,.1); border: 0; border-radius: 8px; padding: 10px 14px; cursor: pointer; text-decoration: none; flex: none; }
#lb button:hover, #lb .bar a:hover { background: rgba(255,181,71,.25); }
@media (prefers-reduced-motion: reduce) { *, *::before, *::after { transition: none !important; } }
"""

# (0.86) The lightbox of the galleries (the Dev-library): a click on a picture opens it in full above the page;
# arrows, keys ← → and swipes go through the pictures of the same version; Échap closes it.
GALLERY_JS = """(() => {
  const groups = [...document.querySelectorAll('.grid')].map(g => [...g.querySelectorAll('a')]);
  if (!groups.length || !HTMLElement.prototype.showPopover) return;
  const lb = document.createElement('div'); lb.id = 'lb'; lb.popover = 'auto'; lb.setAttribute('aria-label', 'Image en grand');
  lb.innerHTML = '<div class="frame"><img alt=""></div><div class="bar"><button type="button" data-d="-1" aria-label="Image précédente">‹</button>'
    + '<span></span><a target="_blank" rel="noopener">Ouvrir</a><button type="button" data-d="1" aria-label="Image suivante">›</button></div>';
  document.body.append(lb);
  const img = lb.querySelector('img'), cap = lb.querySelector('span'), raw = lb.querySelector('.bar a');
  let list = [], i = 0;
  function show(k) {
    i = (k + list.length) % list.length; const a = list[i];
    img.src = a.getAttribute('href'); raw.href = a.getAttribute('href');
    cap.textContent = a.textContent.trim() + '  ·  ' + (i + 1) + ' / ' + list.length;
  }
  groups.forEach(g => g.forEach((a, k) => a.addEventListener('click', e => {
    if (e.ctrlKey || e.metaKey || e.shiftKey || e.button) return;
    e.preventDefault(); list = g; show(k); lb.showPopover();
  })));
  lb.querySelectorAll('[data-d]').forEach(b => b.onclick = () => show(i + +b.dataset.d));
  addEventListener('keydown', e => { if (!lb.matches(':popover-open')) return;
    if (e.key === 'ArrowLeft') show(i - 1); if (e.key === 'ArrowRight') show(i + 1); });
  let x0 = null;
  lb.addEventListener('pointerdown', e => { x0 = e.clientX; });
  lb.addEventListener('pointerup', e => { if (x0 !== null && Math.abs(e.clientX - x0) > 50) show(i + (e.clientX < x0 ? 1 : -1)); x0 = null; });
})();
"""

NAV = [('infos.html', 'Accueil'), ('./', 'Jouer'), ('retours.html', 'Ton avis'), ('journal.html', 'Journal'),
       ('feuille-de-route.html', 'Feuille de route'), ('dev/index.html', 'Dev-library')]
ITCH = 'https://buly293.itch.io/jungle-loop'


def pages_bar(name, up=''):
    """(0.86) The bar of the site's pages, the same on every page (the portal's template takes it as {{PAGES}})."""
    links = ''.join(f'<a href="{up}{h}"{" aria-current=page" if h == name else ""}>{t}</a>' for h, t in NAV)
    return (f'<header class="pages"><nav aria-label="Pages du site"><a class="home" href="{up}infos.html">Jungle Loop</a>'
            f'{links}<a class="out" href="{ITCH}">itch.io</a></nav></header>')


def page(name, title, body, depth=0, gallery=False):
    up = '../' * depth
    script = f'<script src="{up}galerie.js" defer></script>' if gallery else ''
    return f'''<!doctype html>
<html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Jungle Loop — {html.escape(title)}</title><link rel="icon" href="{up}index.icon.png"><link rel="stylesheet" href="{up}site.css">{script}</head>
<body>{pages_bar(name, up)}<main>
{body}
<footer>Jungle Loop {VERSION} · <a href="{up}confidentialite.html">confidentialité</a></footer>
</main></body></html>
'''


def portal():
    """(0.86) The portal (infos.html) from its template, web/portail/accueil.html, and its pictures and three.js
    (web/portail/img, vendor) copied to site/portail."""
    src = HERE / 'web' / 'portail'
    for sub in ['img', 'vendor']:
        out = SITE / 'portail' / sub
        out.mkdir(parents=True, exist_ok=True)
        for f in (src / sub).iterdir():
            if f.is_file() and (not (out / f.name).exists() or (out / f.name).stat().st_size != f.stat().st_size):
                shutil.copy2(f, out / f.name)
    tpl = (src / 'accueil.html').read_text(encoding='utf-8')
    (SITE / 'infos.html').write_text(tpl.replace('{{PAGES}}', pages_bar('infos.html')).replace('{{VERSION}}', VERSION),
                                     encoding='utf-8', newline='\n')


def restyle_static():
    """(0.86) The pages written by hand (retours.html, confidentialite.html) get the same page bar."""
    for name in ['retours.html', 'confidentialite.html']:
        f = SITE / name
        if not f.exists():
            continue
        t = f.read_text(encoding='utf-8')
        bar = pages_bar(name)
        if '<header class="pages">' in t:
            t = re.sub(r'<header class="pages">.*?</header>', lambda m: bar, t, count=1, flags=re.S)
        elif re.search(r'<nav>.*?</nav>', t, flags=re.S):
            t = re.sub(r'<nav>.*?</nav>', lambda m: bar, t, count=1, flags=re.S)
        else:
            t = t.replace('<body>', '<body>\n' + bar, 1)
        if 'href="site.css"' not in t:
            t = t.replace('</head>', '<link rel="stylesheet" href="site.css">\n</head>', 1)
        f.write_text(t, encoding='utf-8', newline='\n')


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


# (19/12, his decision: « On passera en 0.86 ») the work of the lots 0.87 to 0.90 went out as 0.86
LOTS = {'0.87': '0.86', '0.88': '0.86', '0.89': '0.86', '0.90': '0.86'}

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
                if 'cartoon-50' in f.parts:                       # (23/12: refused)
                    continue
                if f.is_file() and f.suffix.lower() in PICS and 'mot-de-passe' not in f.name                         and 'img' not in f.relative_to(d).parts[:-1]:      # (0.85: img/ = what a web mock-up loads)
                    out.append((f, ver, 'archive-' + f.relative_to(d).as_posix().replace('/', '-')))
    for folder, ver in [('animations', '0.72'), ('boss2', '0.60')]:
        if (ARCH / folder).is_dir():
            for f in sorted((ARCH / folder).rglob('*')):
                if f.is_file() and f.suffix.lower() in PICS:
                    out.append((f, ver, folder + '-' + f.relative_to(ARCH / folder).as_posix().replace('/', '-')))
    return [((f, name.replace('archive-', f'archive-lot{ver}-', 1) if ver in LOTS else name), LOTS.get(ver, ver)) for f, ver, name in out]

def build(dev_only=False):
    (SITE / 'site.css').write_text(CSS, encoding='utf-8')
    (SITE / 'galerie.js').write_text(GALLERY_JS, encoding='utf-8')
    portal()                                   # (its pictures: site.css paints the jungle with one of them)
    if dev_only:
        build_dev()
        return
    restyle_static()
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
    for old in dev.iterdir():                                                       # (a version merged into another)
        if old.is_dir() and old.name not in by_version:
            shutil.rmtree(old)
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
    (dev / 'index.html').write_text(page('dev/index.html', 'dev-library', body, depth=1, gallery=True), encoding='utf-8')
    print('site :', VERSION, '·', len(galleries), 'versions dans dev/')


if __name__ == '__main__':
    import sys
    build(dev_only='--dev' in sys.argv)
