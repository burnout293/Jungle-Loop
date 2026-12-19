// Road lab: reads a road written by dump_road.gd (--record) and measures what it asks of a player.
//   node tools/road_lab/lab.mjs out/story1.record.jsonl [...] [--from=70] [--to=1400] [--plan=up|low] [--out=FILE]
// The hero's jump is redone frame by frame with the game's own sums. A backward pass over every press (each
// frame, six lengths) tells from which places he can still reach the end unhurt ("good"). From there:
//   - stuck: stretches nobody can pass (must be 0);
//   - ask: how long he may run without touching anything before he has to (the waiting);
//   - floors: the share of the time where two or three floors are open to him;
//   - windows: how long each press may last and still work, in ms;
//   - players: two simulated players (timing error, reaction), their blows and near misses.
// (19/12) The dungeon's ball (the Sphère): a state of its own, on the floors (BALL + floor) or on a vault's rail
// (RAIL); rolling up or back, sending it up or down are choices like a press. It goes 160 u/s faster: its time is
// counted shorter, so that the road's frames still serve.
// --plan writes a 0/1 per frame for dump_road.gd --replay and for the bench (--replay): the proof in the game.
import fs from 'node:fs';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';

const args = isMainThread ? process.argv.slice(2) : workerData.args;
const opt = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const i = a.indexOf('='); return i < 0 ? [a.slice(2), '1'] : [a.slice(2, i), a.slice(i + 1)]; }));
const files = args.filter(a => !a.startsWith('--'));
const FROM = +(opt.from ?? 70), TO = +(opt.to ?? 1400);
const HOLDS = [2, 5, 9, 15, 22, 31];          // frames the button stays down (5: a plain tap, 31: a full press)
const GRAZE = 28;
const BALL = 50000, RAIL = 99000, BALL_H = 50, BALL_HALF = 20, BALL_PLUS = 160, PUSH = 300, LIP = 12;
const ROLL = 100, FLIP = 101;                 // (instead of a press's length)

function load(file) {
  const L = fs.readFileSync(file, 'utf8').split('\n').filter(Boolean).map(s => JSON.parse(s));
  const head = L[0], end = L.at(-1), fr = L.slice(1, -1);
  return { head, end, fr };
}

function study(file) {
  const { head, end, fr } = load(file);
  const C = head.c, HALF = C.HERO_HALF, N = fr.length, SPHERE = (head.lvl?.sphere ?? 0) > 0;
  // what matters in each frame
  const F = fr.map(r => {
    const hit = [], pl = [], hitB = []; let vault = null;
    for (const b of r.bx) if (b[6]) hit.push(b);
    for (const b of r.bx) if (b[1] !== 'wall' && !/waiting/.test(b[1]) && (b[7] === 'o' ? !(b[2] > r.px + BALL_HALF || b[3] < r.px - BALL_HALF) : b[6])) hitB.push(b);
    for (const p of r.pl) if (p[6] && r.px >= p[1] && r.px <= p[1] + p[2]) vault = p[3] + p[5];   // (its underside)
    for (const p of r.pl) if (r.px > p[1] - HALF && r.px < p[1] + p[2] + HALF) {
      const k = Math.min(1, Math.max(0, (r.px - p[1]) / p[2]));
      pl.push({ id: p[0], top: p[3] + p[4] * k, sl: Math.abs(p[4]), t: p[5], v: p[6], in: r.px > p[1] && r.px < p[1] + p[2] });
    }
    return { px: r.px, d: r.d, fl: r.fl, hit, hitB, vault, pl, sh: r.sh, dist: r.dist, sp: r.sp, ph: r.ph, t: r.t, all: r.bx, quiet: r.talk || r.eat || r.boss || !r.ph, fm: r.fm };
  });
  const blow = (f, y, ball) => { for (const b of ball ? f.hitB : f.hit) if (!(b[4] > y - 2 || b[5] < y - (ball ? BALL_H : C.HERO_H) + 6)) return b; return null; };
  const roofed = i => { for (let k = i; k < Math.min(N, i + 70); k += 5) if (F[k].vault !== null || F[k].fm) return true; return false; };   // (a ball only for the vaults and the walls of wisps: elsewhere, the road must be fair on foot)
  const isB = s => s >= BALL - 1, base = s => s >= BALL - 1 && s < RAIL ? s - BALL : s;   // (the ground: -1)
  // near misses: the smallest distance to a box while it is level with him
  const near = (f, y, m) => { for (const b of f.hit) { const dy = Math.max(b[4] - (y - 2), (y - C.HERO_H + 6) - b[5], 0); if (dy < (m.get(b[0]) ?? 1e9)) m.set(b[0], dy); } };

  const cap = (f, y) => { if (f.sh) for (const m of f.sh) if (y > m[1] + 4 && y < m[2] + 30) return m; return null; };   // a mushroom under his feet
  // one flight from frame i (included) with the speed vy at height y; held frames left h. -> landing
  function fly(i, y, vy, h, trace, ball) {
    const tall = ball ? BALL_H : C.HERO_H;
    for (; i < N; i++) {
      const f = F[i], d = ball ? f.d * f.sp / (f.sp + BALL_PLUS) : f.d; let before = y;
      vy += ((h > 0 && vy < 0) ? C.JUMP_HELD : C.JUMP_GRAVITY) * d;
      h--;
      y += vy * d;
      for (const p of f.pl) {
        const under = p.top + p.t;
        if (!(p.t > 0) || !p.in || y - tall >= under) continue;
        if (p.v && y > p.top && y < under + LIP && before > p.top) { y = p.top; vy = Math.max(vy, 1); before = p.top; }
        else if (y > under + tall * 0.6 || (p.v && y > p.top)) { y = under + tall; if (vy < 0) vy = 0; }
      }
      let s = null;
      if (y >= f.fl) { s = -1; }
      let ly = f.fl;
      if (vy > 0) for (const p of f.pl) if (before <= p.top + p.sl * 0.05 && y >= p.top) { s = p.id; ly = p.top; break; }
      if (s !== null) y = ly;
      if (!ball && (vy >= 0 || s !== null)) { const m = cap(f, y); if (m) { y = Math.min(y, m[1] + 8); vy = -C.SHROOM_V; h = 0; s = null; } }
      if (trace) trace(i, y);
      const b = blow(f, y, ball);
      if (b) return { i, s: null, hit: b };
      if (s !== null) return { i, s: ball ? s + BALL : s, y };
    }
    return { i: N - 1, s: -1, y, end: true };
  }
  // (the dungeon) the ball sent up to the rail, its weight the other way; the vault ends on the way: down he falls
  function rise(i, y, trace) {
    let vy = -PUSH;
    for (; i < N; i++) {
      const f = F[i], d = f.d * f.sp / (f.sp + BALL_PLUS);
      if (f.vault === null) return fly(i, y, 0, 0, trace, true);
      vy -= C.JUMP_GRAVITY * d; y += vy * d;
      const there = y - BALL_H <= f.vault; if (there) y = f.vault + BALL_H;
      if (trace) trace(i, y, true);
      const b = blow(f, y, true);
      if (b) return { i, s: null, hit: b };
      if (there) return { i, s: RAIL, y };
    }
    return { i: N - 1, s: -1, y, end: true };
  }
  // where he stands at the end of frame i on surface s (null: no such surface there)
  const stand = (i, s) => s === RAIL ? (F[i].vault === null ? null : F[i].vault + BALL_H) : base(s) === -1 ? F[i].fl : (F[i].pl.find(p => p.id === base(s))?.top ?? null);
  // one frame of running from (i, s)
  function run(i, s) {
    const j = i + 1;
    if (j >= N) return { end: true };
    const f = F[j], ball = isB(s);
    if (ball) {
      const y = base(s) === -1 && f.fl - F[i].fl > 40 ? null : stand(j, s);
      if (y === null) return { off: true, y: stand(i, s), ball };
      const b = blow(f, y, true);
      return b ? { hit: b } : { i: j, s };
    }
    { const y = s === -1 ? f.fl : stand(j, s), m = y !== null && cap(f, y); if (m) return { spring: true, y: Math.min(y, m[1] + 8) }; }
    if (s === -1) {
      if (f.fl - F[i].fl > 40) return { off: true, y: F[i].fl };
      return blow(f, f.fl) ? { hit: blow(f, f.fl) } : { i: j, s };
    }
    const y = stand(j, s);
    if (y === null) return { off: true, y: stand(i, s) };
    return blow(f, y) ? { hit: blow(f, y) } : { i: j, s };
  }
  // every way on from (i, s): presses now, or (run off an edge) falls and late jumps
  const memo = new Map();
  const key = (i, s) => i * 100000 + s + 1;
  function ways(i, s) {
    const k = key(i, s);
    let w = memo.get(k);
    if (w) return w;
    w = { press: [], next: null };
    if (i + 1 < N) {
      const y = stand(i, s), ball = isB(s);
      if (s === RAIL) w.press.push({ at: i + 1, h: FLIP, ...fly(i + 1, y, PUSH, 0, null, true) });
      else if (ball && F[i + 1].vault !== null && y > F[i + 1].vault) w.press.push({ at: i + 1, h: FLIP, ...rise(i + 1, y) });
      else for (const h of HOLDS) w.press.push({ at: i + 1, h, ...fly(i + 1, y, -C.JUMP_V, h, null, ball) });
      if (SPHERE && s !== RAIL && y !== null && (ball || roofed(i))) { const t = ball ? base(s) : s + BALL, r = run(i, t); if (r.i && r.s !== undefined) w.press.push({ at: i + 1, h: ROLL, i: r.i, s: r.s }); }
      const r = run(i, s);
      if (r.spring) w.next = { fall: true, spring: true, ...fly(i + 2, r.y, -C.SHROOM_V, 0) };
      else if (r.off) {
        const r1 = fly(i + 1, r.y, 0, 0, null, ball);
        w.next = { fall: true, ...r1 };
        let yy = r.y, vy = 0;
        for (let c = 1; c <= 5 && !ball; c++) {        // (the coyote time: a jump just after the edge)
          vy += C.JUMP_GRAVITY * F[i + c]?.d || 0; yy += vy / 60;
          if (i + c + 1 >= N || r1.i <= i + c + 1) break;
          if (blow(F[i + c], yy)) break;
          for (const h of HOLDS) w.press.push({ at: i + c + 1, h, coy: c, ...fly(i + c + 1, yy, -C.JUMP_V, h) });
        }
      } else if (r.hit) w.next = { i: i + 1, s: null, hit: r.hit };
      else if (!r.end) w.next = { i: r.i, s: r.s };
    }
    memo.set(k, w);
    return w;
  }
  // backward: from where can the end still be reached unhurt
  const good = new Map();
  const surfs = F.map(f => { const o = [-1, ...f.pl.map(p => p.id)]; return SPHERE ? [...o, ...o.map(s => s + BALL), ...(f.vault === null ? [] : [RAIL])] : o; });
  const walls = []; let none = 0;
  for (let i = N - 1; i >= 0; i--) {
    let some = false;
    for (const s of surfs[i]) {
      if (i >= N - 2) { good.set(key(i, s), true); some = true; continue; }
      const w = ways(i, s);
      if (s !== RAIL && blow(F[i], stand(i, s), isB(s))) { good.set(key(i, s), false); continue; }
      let ok = w.next && w.next.s !== null && (w.next.end || good.get(key(w.next.i, w.next.s)));
      if (!ok) for (const p of w.press) if (p.s !== null && (p.end || good.get(key(p.i, p.s)))) { ok = true; break; }
      good.set(key(i, s), !!ok);
      if (ok) some = true;
    }
    none = some ? 0 : none + 1;
    if (none > 75) {                          // a wall: nobody goes on from here. Noted, then the pass starts again
      const at = F[Math.min(N - 1, i + 75)];
      walls.push([+at.dist.toFixed(0), at.all.filter(b => b[2] < at.px + 700 && b[3] > at.px - 200).map(b => b[1] + '@' + Math.round(b[2] - at.px) + ',' + Math.round(C.GROUND - b[5])).join(' ')]);
      for (const s of surfs[i]) good.set(key(i, s), true);
      none = 0;
    }
  }
  const isGood = (i, s) => good.get(key(i, s)) === true;
  const floorOf = (i, s) => { if (base(s) === -1) return 0; if (s === RAIL) return 1; const h = F[i].fl - stand(i, s); return h < 60 ? 0 : h < 205 ? 1 : 2; };
  // forward: the places reached unhurt from the start
  const i0 = F.findIndex(f => f.dist >= FROM && !f.quiet), i1 = (() => { const k = F.findIndex(f => f.dist >= TO || f.boss); return k < 0 ? N - 1 : k; })();
  const reach = new Set(); const st = []; let stuck = [];
  let a = i0; while (a < i1 && !isGood(a, -1)) a++;
  if (a > i0 + 30) stuck.push(F[i0].dist);
  st.push([a, -1]); reach.add(key(a, -1));
  const open = new Array(N).fill(0);           // a bit per floor open at each moment
  while (st.length) {
    const [i, s] = st.pop();
    open[i] |= 1 << floorOf(i, s);
    if (i >= N - 2) continue;
    const w = ways(i, s), go = [];
    if (w.next) go.push(w.next);
    for (const p of w.press) go.push(p);
    for (const g of go) if (g.s !== null && !g.end && isGood(g.i, g.s) && !reach.has(key(g.i, g.s))) { reach.add(key(g.i, g.s)); st.push([g.i, g.s]); }
  }
  let secs = 0, two = 0, three = 0, jointly = 0;
  const win = [0, 0];
  for (let i = i0; i < i1; i++) {
    if (F[i].fm || F[i].quiet) continue;
    secs += F[i].d;
    let o = 0; for (let k = Math.max(i0, i - 20); k <= Math.min(i1, i + 20); k++) o |= open[k];
    const n = (o & 1) + ((o >> 1) & 1) + ((o >> 2) & 1);
    if (n >= 2) two += F[i].d; if (n >= 3) three += F[i].d;
  }

  // traps: standing somewhere, running on, with no way left, long before the blow
  const traps = [];
  for (const lane of [0]) { let k0 = -1; for (let i = i0; i < i1; i++) { const lost = !isGood(i, -1) && !blow(F[i], F[i].fl) && !(SPHERE && isGood(i, -1 + BALL)); if (lost && k0 < 0) k0 = i; if (!lost && k0 >= 0) { if ((i - k0) / 60 > 0.55) traps.push([+F[k0].dist.toFixed(0), +((i - k0) / 60).toFixed(2)]); k0 = -1; } } }
  const trons = end.secs ?? [];
  const pxAt = d => { let lo = 0, hi = N - 1; while (lo < hi) { const m = (lo + hi) >> 1; if (F[m].dist < d) lo = m + 1; else hi = m; } return F[lo].px; };
  const secAt = d => { const x = pxAt(d); const q = trons.find(q => x >= q.x0 - 60 && x <= q.x1 + 120); return q ? q.name : '-'; };

  // The choices of one who stands at (i, s): windows of presses (same length, same landing surface, frame after
  // frame), over the time he may go on running, up to `ahead` frames.
  function choices(i, s, ahead) {
    const out = []; let c = { i, s }, live = new Map(), must = null;
    for (let k = 0; k < ahead; k++) {
      const w = ways(c.i, c.s);
      const seen = new Set();
      for (const p of w.press) {
        if (p.coy) continue;
        const ok = p.s !== null && (p.end || isGood(p.i, p.s));
        const kk = p.h + '|' + p.s;
        if (!ok) continue;
        seen.add(kk);
        if (live.has(kk)) live.get(kk).b = p.at; else { const o = { h: p.h, s: p.s, a: p.at, b: p.at, from: c.s, li: p.i }; live.set(kk, o); out.push(o); }
      }
      for (const kk of [...live.keys()]) if (!seen.has(kk)) live.delete(kk);
      if (!w.next) break;
      if (w.next.s === null) { must = { at: w.next.i, hit: w.next.hit }; break; }
      if (!isGood(w.next.i, w.next.s)) { must = { at: w.next.i }; if (w.next.fall) break; }
      if (w.next.end) break;
      c = { i: w.next.i, s: w.next.s };
      if (c.i >= i1) break;
    }
    return { out, must };
  }

  // a simulated player. sd: his timing error (s); react: the time he needs before he can press again; style:
  // 'low' stays on his floor and jumps when he must, 'up' takes the way up whenever one is open.
  function player(sd, react, style, seed, rec) {
    let q = seed * 7919 + 17; const rnd = () => (q = (q * 48271) % 2147483647) / 2147483647;
    const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-9)) * Math.cos(6.283185 * rnd());
    let i = a, s = -1, blows = 0, inv = -1, presses = [], waits = [], windows = [], grazes = 0, springs = 0, last = a; const at = [];
    const m = new Map();
    const track = (j, y) => { if (inv < j) near(F[j], y, m); };
    let guard = 0;
    while (i < i1 && guard++ < 5000) {
      const ch = choices(i, s, 150);
      const min = i + Math.round(react * 60);
      let cand = ch.out.filter(o => o.b >= min);
      const must = ch.must?.at ?? Infinity;
      let pick = null;
      if (cand.length) {
        const up = o => o.h >= ROLL ? 0 : floorOf(o.li, o.s) - floorOf(i, s);
        const val = o => {
          const w = Math.min(0.4, (o.b - Math.max(o.a, min)) / 60);
          let v = w * 5;
          if (style === 'up') v += up(o) * 2 - Math.max(0, (o.a - i)) / 60 * 0.6;
          else v += (must < Infinity ? 1 - Math.abs(o.b - must) / 60 : 0) - Math.abs(up(o)) * 1.2;
          if (o.h === ROLL) v += roofed(i) ? (isB(s) || style === 'up' ? -3 : -0.8) : isB(s) ? 4 : -6;   // (a ball only under the vaults)
          if (o.h === 5 || o.h === 31 || o.h === FLIP) v += 0.4;        // (a plain tap or a full press: what people do)
          return v;
        };
        if (style === 'up' || must < Infinity) { cand.sort((x, y) => val(y) - val(x)); pick = cand[0]; }
        if (style === 'up' && pick && up(pick) <= 0 && must === Infinity && pick.h !== ROLL) pick = null;
      }
      const runTo = j => {                             // runs on until frame j (or a blow, or off the edge)
        while (i < j && i < i1) {
          const r = run(i, s);
          if (r.spring) { const g = fly(i + 2, r.y, -C.SHROOM_V, 0, track); springs++; if (g.hit) { hurt(g); return false; } i = g.i; s = g.s; last = g.i; return true; }
          if (r.off) { const g = fly(i + 1, r.y, 0, 0, track, r.ball); if (g.hit) { hurt(g); return false; } i = g.i; s = g.s; return true; }
          if (r.hit) { if (i + 1 <= inv) { i++; if (stand(i, s) === null) s = isB(s) ? -1 + BALL : -1; continue; } hurt({ i: i + 1, hit: r.hit }); return false; }
          if (r.end) { i = i1; return false; }
          i = r.i; s = r.s; if (i - last <= 12) track(i, stand(i, s));   // (the game's GRAZE_MOVE)
        }
        return true;
      };
      const hurt = g => {
        if (g.i > inv) { blows++; at.push([Math.round(F[g.i].dist), g.hit[1]]); inv = g.i + 72; m.set(g.hit[0], 1e9); }
        // he goes on from the ground under him
        i = Math.min(i1, g.i + 1); s = -1;
        while (i < i1 && !isGood(i, -1)) i++;
      };
      if (!pick) {
        const stop = Math.min(i1, i + 20), s0 = s;
        if (!runTo(stop)) continue;
        continue;
      }
      const lo = Math.max(pick.a, min), mid = (lo + pick.b) / 2;
      const width = (pick.b - pick.a + 1) / 60;
      let j = Math.round(mid + gauss() * sd * 60);
      j = Math.max(i + 1, j);
      const s0 = s;
      let there = true;                                // (an edge on the way: he lands, and still presses on time)
      while (there && i < Math.min(j - 1, i1)) there = runTo(j - 1);
      if (!there || i > j - 1 && s !== s0 || s !== pick.from) continue;
      windows.push(width); { let w = 0; for (let k = last; k < j; k++) if (!F[k].quiet && !F[k].fm) w++; waits.push(w / 60); } presses.push(j);
      const y = stand(i, s);
      let h = pick.h + (pick.h < 31 ? Math.round(gauss() * sd * 40) : 0); h = Math.max(2, h);
      if (rec) rec.push([i + 1, h]);
      if (h === ROLL) { const t = isB(s) ? base(s) : s + BALL, r = run(i, t); last = i; if (r.i && r.s !== undefined) { i = r.i; s = r.s; } else if (r.hit) hurt({ i: i + 1, hit: r.hit }); else i++; continue; }
      const g = h !== FLIP ? fly(i + 1, y, -C.JUMP_V, h, track, isB(s)) : s === RAIL ? fly(i + 1, y, PUSH, 0, track, true) : rise(i + 1, y, track);
      last = g.i;
      if (g.hit) { if (g.i <= inv) { i = g.i + 1; s = -1; while (i < i1 && !isGood(i, -1)) i++; } else hurt(g); continue; }
      i = g.i; s = g.s;
      if (g.end) break;
    }
    for (const v of m.values()) if (v > 0 && v <= GRAZE) grazes++;
    return { blows, presses: presses.length, waits, windows, grazes, at };
  }
  let D = 0; for (let i = i0; i < i1; i++) if (!F[i].quiet && !F[i].fm) D += F[i].d;
  const km = (F[i1].dist - F[i0].dist) / 1000;
  const many = (sd, re, style, n = 24) => { const R = []; for (let k = 1; k <= n; k++) R.push(player(sd, re, style, k)); return R; };
  const sum = (R, g) => R.reduce((x, r) => x + g(r), 0) / R.length;
  const q = (v, p) => { v = [...v].sort((x, y) => x - y); return v.length ? v[Math.floor((v.length - 1) * p)] : NaN; };
  const res = { walls: walls.map(w => [...w, secAt(w[0])]), traps: traps.map(t => [...t, secAt(t[0])]), bySec: {}, file: file.split(/[\\/]/).at(-1), secs: D, stuck, two: two / secs, three: three / secs, players: {} };
  for (const [name, sd, re, style] of [['bon, bas', .035, .06, 'low'], ['bon, haut', .035, .06, 'up'], ['moyen, bas', .07, .12, 'low'], ['moyen, haut', .07, .12, 'up']]) {
    const R = many(sd, re, style), waits = R.flatMap(r => r.waits), wins = R.flatMap(r => r.windows);
    const heat = {}; for (const r of R) for (const [d] of r.at) { const k = Math.floor(d / 100) * 100; heat[k] = (heat[k] ?? 0) + 1 / R.length; }
    res.players[name] = { 'coups': +sum(R, r => r.blows).toFixed(1), 'coups/min': +(sum(R, r => r.blows) / D * 60).toFixed(1), 'appuis/min': +(sum(R, r => r.presses) / D * 60).toFixed(0), 'attente med': +q(waits, .5).toFixed(2), 'attente p90': +q(waits, .9).toFixed(2), 'part >1.5s': +(waits.filter(w => w > 1.5).reduce((x, w) => x + w, 0) / R.length / D).toFixed(2), 'fenetre p10 ms': Math.round(q(wins, .1) * 1000), 'med': Math.round(q(wins, .5) * 1000), 'froles/min': +(sum(R, r => r.grazes) / D * 60).toFixed(1) };
    for (const q of trons) { const o = res.bySec[q.name] ??= { fois: 0 }; if (name === 'bon, bas' && q.x0 / 40 < TO) o.fois++; const n = R.reduce((x, r) => x + r.at.filter(([d]) => secAt(d) === q.name).length, 0) / R.length; o[name] = +(n / Math.max(1, trons.filter(z => z.name === q.name && z.x0 / 40 < TO).length)).toFixed(2); }
    if (opt.heat) res.players[name].heat = heat;
    if (opt.v) {                              // where in its section (the column of the drawing), and by what
      const o = {}, fois = trons.filter(z => z.x0 / 40 < TO).length || 1;
      for (const [d, kind] of R.flatMap(r => r.at)) { const x = pxAt(d), t = trons.find(t => x >= t.x0 - 60 && x <= t.x1 + 120); if (!t) continue; const k = (opt.each ? Math.round(t.x0 / 40) + 'm:' : '') + kind + "@" + Math.round(t.cols * (x - t.x0) / (t.x1 - t.x0)); o[k] = (o[k] ?? 0) + 1 / R.length / fois; }
      res.players[name].where = Object.entries(o).sort((x, y) => y[1] - x[1]).slice(0, 7).map(([k, v]) => k + ' ' + v.toFixed(2)).join(', ');
    }
    if (opt.at) res.players[name].at = JSON.stringify(Object.entries(R.flatMap(r => r.at.map(x => x.join(' '))).reduce((o, k) => (o[k] = (o[k] ?? 0) + 1, o), {})).sort((x, y) => y[1] - x[1]).slice(0, 14));
  }
  if (opt.plan) {
    const rec = []; const r = player(0, .1, opt.plan, 1, rec);
    const out = new Array(N).fill(0); for (const [j, h] of rec) for (let k = j; k < j + h; k++) out[k] = 1;
    fs.writeFileSync(opt.out ?? file.replace(/\.record\.jsonl$/, '') + `.${opt.plan}.inputs.txt`, out.join('\n'));
    fs.writeFileSync(opt.route ?? file.replace(/\.jsonl$/, '') + '.route.json', JSON.stringify(rec.map(([j, h]) => [+F[j - 1].px.toFixed(1), h === ROLL ? -1 : h === FLIP ? 0.05 : +(h / 60).toFixed(3)])));
    res.plan = { blows: r.blows, at: r.at, presses: r.presses, grazes: r.grazes };
  }
  return res;
}

if (!isMainThread) { parentPort.postMessage(study(workerData.file)); process.exit(0); }
const all = await Promise.all(files.map(file => new Promise((ok, ko) => { const w = new Worker(new URL(import.meta.url), { workerData: { file, args } }); w.on('message', ok); w.on('error', ko); })));
if (opt['only-sections']) {                   // (sections.sh: one road per section)
  const T = {};
  for (const r of all) { const n = Object.keys(r.bySec)[0] ?? r.file, P = r.players, b = r.bySec[n] ?? {}; T[n] = { fois: b.fois, murs: r.walls.filter(w => w.at(-1) !== '-').length, 'pièges': r.traps.filter(w => w.at(-1) !== '-').length, '2ét%': Math.round(r.two * 100), '3ét%': Math.round(r.three * 100), bonB: b['bon, bas'], bonH: b['bon, haut'], moyB: b['moyen, bas'], moyH: b['moyen, haut'], 'app/mB': P['bon, bas']['appuis/min'], 'app/mH': P['bon, haut']['appuis/min'], 'att%B': Math.round(P['bon, bas']['part >1.5s'] * 100), 'att%H': Math.round(P['bon, haut']['part >1.5s'] * 100), 'fen10': P['bon, bas']['fenetre p10 ms'], frolB: P['bon, bas']['froles/min'], frolH: P['bon, haut']['froles/min'] }; if (opt.v) { console.log(n, 'murs', JSON.stringify(r.walls), 'pièges', JSON.stringify(r.traps)); for (const k in P) console.log('  ', n, '|', k, '|', P[k].where); } }
  console.table(T); process.exit(0);
}
for (const r of all) {
  console.log(`\n== ${r.file}  ${r.secs.toFixed(0)} s  bloqué: ${r.stuck.length ? r.stuck : 'non'}  2 étages ouverts ${(r.two * 100).toFixed(0)} %, 3 étages ${(r.three * 100).toFixed(0)} %` + (r.plan ? `  plan: ${JSON.stringify(r.plan)}` : ''));
  if (all.length === 1 || opt.full) console.table(r.players);
  if (r.walls.length) console.log('MURS (personne ne passe) :', JSON.stringify(r.walls));
  if (r.traps.length) console.log('pièges (sol perdu avant le choc) :', JSON.stringify(r.traps));
  if (opt.secs && (all.length === 1 || opt.full) && Object.keys(r.bySec).length) console.table(r.bySec);
}
if (all.length > 1 && opt.secs) {
  const T = {}; for (const r of all) for (const [n, o] of Object.entries(r.bySec)) { const t = T[n] ??= { fois: 0 }; for (const k of Object.keys(o)) if (k !== 'fois') t[k] = +(((t[k] ?? 0) * t.fois + o[k] * o.fois) / Math.max(1, t.fois + o.fois)).toFixed(2); t.fois += o.fois; }
  console.log('\n== coups par passage, tronçon par tronçon'); console.table(T);
}
if (all.length > 1) {
  const avg = {}; for (const n of Object.keys(all[0].players)) { avg[n] = {}; for (const k of Object.keys(all[0].players[n])) if (typeof all[0].players[n][k] === 'number') avg[n][k] = +(all.reduce((x, r) => x + r.players[n][k], 0) / all.length).toFixed(2); }
  console.log(`\n== MOYENNE de ${all.length} routes  2 étages ${(all.reduce((x, r) => x + r.two, 0) / all.length * 100).toFixed(0)} %, 3 étages ${(all.reduce((x, r) => x + r.three, 0) / all.length * 100).toFixed(0)} %`);
  console.table(avg);
}
