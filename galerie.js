(() => {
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
