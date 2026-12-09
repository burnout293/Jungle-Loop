extends SceneTree
# 0.87, his wish of 07/12: level 3 with two new ways that need the Sphère, to try both (Brèches, Voûte); and the
# gorilla up in the vines again.
#  - the corridor comes only with the Sphère, alone (for two, or without it: the dungeon in two, as before);
#  - Brèches: a perfect player (the ball for the walls, on foot and a jump for the beds) is never hurt; one who
#    stays rolled up, or on foot, is; the ball's hop never clears a bed;
#  - Voûte: a perfect player (up to the vault and back, at a safe moment) is never hurt; one who never goes up is;
#    the ball sticks under the vault and comes back down; no Vol under the vault; (08/12) portcullises in slaloms:
#    the perfect player meets them and goes over and back quickly (flips under a second apart), still unhurt; each
#    leaves the ball's slit on the other side, and a ball crossing in front of it is hit;
#  - the gorilla's second jump reaches the vines (0.86 had lost it to the ceiling).
#   godot --headless --path . -s tests/level3_087.gd

var fails := 0
var n := 0
var VERBOSE := OS.get_cmdline_user_args().has("--why")

var before := ""

## (with -- --why) what was around him just before he was hurt.
func look(r) -> void:
	if not VERBOSE:
		return
	var px = r.cam + r.sx
	var near = []
	for o in r.obs:
		if absf(o.x - px) < 260 and not o.gone:
			near.append("%s x%+.0f y%.0f w%.0f h%.0f up%s" % [o.kind, o.x - px, o.y, o.w, o.h, o.up])
	before = "y %.1f vy %.0f sol %s boule %s flip %s vitesse %.0f | %s" % [r.p.y, r.p.vy, r.p.ground, r.ball_on, r.flip, r.speed, ", ".join(near)]

func why(r, px: float) -> void:
	print("   coup (%s) avant : %s" % [", ".join(r.events), before])

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

func overlap(o, l: float, r: float, t: float, b: float) -> bool:
	return not (o.x + 6 > r or o.x + o.w - 6 < l or o.y + 6 > b or o.y + o.h - 6 < t)

func dungeon_run(seed: int, play: int, ups: Dictionary = {"sphere": 1}, coop: bool = false):
	Game.DUNGEON_PLAY = play
	var r = Game.new_run(ups, "endless", seed)
	r.coop = coop
	r.biome = 3
	r.prev_biome = 3
	r.next_biome_at = INF
	r.god = true
	Game.launch(r)
	return r

## Runs on (nothing pressed) until the vault is over him and goes on a good way ahead; then clears the way.
func to_vault(r, inp) -> bool:
	for i in 60 * 30:
		var px = r.cam + r.sx
		if Game.vault_over(r, px) != null and Game.vault_over(r, px + 700) != null and r.p.ground:
			r.obs.clear()
			return true
		Game.update(r, 1.0 / 60, inp)
		r.events.clear()
	return false

## The next thing of the corridor ahead of x (a wall, a bed or a strip, a spider in it).
func ahead(r, px: float, kinds: Array):
	var best = null
	for o in r.obs:
		if o.gone or not (o.kind in kinds) or o.x + o.w < px - Game.BALL_HALF - 8:
			continue
		if best == null or o.x < best.x:
			best = o
	return best

## (0.87) What of the corridor ahead (`kinds`, well past him) is there before a step: after it, any of it
## missing (not broken by him: too far for that) went unseen (the « roof » rule once took them, 07/12).
func ahead_of(r, px: float, kinds: Array) -> Array:
	return r.obs.filter(func(o): return not o.gone and o.kind in kinds and o.x > px + 300)

## Level 3's own things right by him (a blow then is theirs; the road between two stretches has its own).
func corridor_near(r, px: float) -> bool:
	for o in r.obs:
		if not o.gone and o.kind in ["wall", "spikes", "herse"] and o.x < px + 160 and o.x + o.w > px - 80:
			return true
	return false

func unseen(r, before: Array) -> int:
	var n = 0
	for o in before:
		if o.gone or not r.obs.has(o):
			n += 1
	return n

## Plays the Brèches: `how` "best" (rolled up for the walls, on foot for the beds, a held jump), "ball", "foot".
func play_breach(r, how: String, seconds: float) -> Dictionary:
	var inp = Game.Controls.new()
	var hurt = 0
	var walls = 0
	var beds = 0
	var lost = 0
	var own = 0
	var seen := {}
	var air = false
	for i in int(seconds * 60):
		inp.pressed = false
		inp.ball = false
		var px = r.cam + r.sx
		var nx = ahead(r, px, ["wall", "spikes"])
		var want = r.ball_on
		if how == "ball":
			want = true
		elif how == "foot":
			want = false
		elif nx != null:
			want = nx.kind == "wall"
		if want != r.ball_on and (how != "best" or not air or nx.kind == "wall"):
			inp.ball = true
		if nx != null and nx.kind == "spikes" and r.p.ground and nx.x - px < r.speed * 0.14 + 30 and nx.x - px > -10:
			inp.pressed = true
			air = true
		inp.hold = air and not r.p.ground
		if r.p.ground and not inp.pressed:
			air = false
		r.next_fm = INF                              # (the swarms: their own check below; this player does not dodge them)
		look(r)
		var there = ahead_of(r, px, ["wall", "spikes"])
		var close = corridor_near(r, px)
		Game.update(r, 1.0 / 60, inp)
		lost += unseen(r, there)
		for e in r.events:
			if e == "hurt":
				hurt += 1
				if close:
					own += 1
				if VERBOSE and how == "best":
					why(r, px)
			elif e == "smash":
				walls += 1
		r.events.clear()
		for o in r.obs:
			if not seen.has(o) and o.x < px and o.kind == "spikes":
				seen[o] = true
				beds += 1
	return {"hurt": hurt, "walls": walls, "beds": beds, "lost": lost, "own": own}

## Where the ball's bottom is `t` seconds after it leaves (up or down), from y0.
func cross_y(y0: float, up: bool, t: float) -> float:
	return y0 - Game.VAULT_PUSH * t - Game.JUMP_GRAVITY * t * t / 2 if up else y0 + Game.VAULT_PUSH * t + Game.JUMP_GRAVITY * t * t / 2

## Would leaving now be safe: along the way across, and a while on the other side.
func safe_cross(r, px: float, v: float, up: bool) -> bool:
	var vlt = Game.vault_over(r, px)
	if vlt == null:
		return false
	var vu = vlt.y + vlt.t
	var fl = Game.floor_at(r, px)
	var y0 = r.p.y
	var tt = 0.0
	while tt < 1.2:
		var x = px + v * tt
		var y = cross_y(y0, up, tt)
		var done = (up and y - Game.BALL_TALL <= vu) or (not up and y >= fl)
		if done:
			y = vu + Game.BALL_TALL if up else fl
		for o in r.obs:
			if not o.gone and overlap(o, x - Game.BALL_HALF, x + Game.BALL_HALF, y - Game.BALL_TALL + 6, y - 2):
				return false
		if done and tt > 0.4:
			return true
		tt += 1.0 / 60
	return true

## Plays the Voûte: "best" (up and down at safe moments, when what is ahead on its side says so), or "floor".
func play_vault(r, how: String, seconds: float) -> Dictionary:
	var inp = Game.Controls.new()
	var hurt = 0
	var flips = 0
	var strips := {}
	var herses := {}
	var slabs := {}
	var sticks = 0
	var lost = 0
	var own = 0
	var quick = 0                                    # (08/12) flips less than a second after the one before
	var last_flip = -9.0
	var prev = r.cam + r.sx
	var v = r.speed
	for i in int(seconds * 60):
		inp.pressed = false
		inp.ball = false
		var px = r.cam + r.sx
		v = maxf(1.0, (px - prev) * 60) if i > 0 else r.speed
		prev = px
		if not r.ball_on:
			inp.ball = true
		elif how == "best" and r.p.ground and Game.vault_over(r, px) != null:
			var up = not r.flip
			var mine = null                          # what is ahead on his own side
			for o in r.obs:
				if o.gone or not (o.kind in ["spikes", "herse"]) or o.up != r.flip or o.x + o.w < px - 30:
					continue
				if mine == null or o.x < mine.x:
					mine = o
			if mine != null and mine.x - px < v * 0.9 and safe_cross(r, px, v, up):
				inp.pressed = true
		r.next_fm = INF                              # (the swarms: their own check below; this player does not dodge them)
		look(r)
		var there = ahead_of(r, px, ["spikes", "herse"])
		var close = corridor_near(r, px)
		Game.update(r, 1.0 / 60, inp)
		lost += unseen(r, there)
		for e in r.events:
			if e == "hurt":
				hurt += 1
				if close:
					own += 1
				if VERBOSE and how == "best":
					why(r, px)
			elif e == "flip":
				flips += 1
				if i / 60.0 - last_flip < 1.0:
					quick += 1
				last_flip = i / 60.0
			elif e == "stick":
				sticks += 1
		r.events.clear()
		for o in r.obs:
			if o.kind == "spikes" and o.x < px:
				strips[o] = true
			elif o.kind == "herse" and o.x < px:
				herses[o] = true
		for pl in r.plats:
			if pl.vault > 0:
				slabs[pl] = Vector2(pl.x, pl.x + pl.w)
	return {"hurt": hurt, "flips": flips, "sticks": sticks, "strips": strips.size(), "lost": lost, "own": own, "herses": herses.size(), "quick": quick, "slabs": slabs.values()}

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	Game.PANO_GAPS = false
	var keep = Game.DUNGEON_PLAY

	# --- which way the dungeon goes ---
	for c in [[1, {"sphere": 1}, false, 1], [2, {"sphere": 1}, false, 2], [1, {}, false, 0], [2, {"sphere": 1}, true, 0], [0, {"sphere": 1}, false, 0]]:
		var r = dungeon_run(7, c[0], c[1], c[2])
		var inp = Game.Controls.new()
		for i in 60 * 6:
			Game.update(r, 1.0 / 60, inp)
			r.events.clear()
		var vaults := {}
		var tubes = 0
		for pl in r.plats:
			if pl.vault > 0:
				vaults[pl.vault] = true
		for z in r.zones:
			if z.tube != 0:
				tubes += 1
		var got = vaults.keys()[0] if vaults.size() == 1 else (0 if vaults.is_empty() else -1)
		check(got == c[3] and (tubes > 0) == (c[3] == 0), "réglage %d, Sphère %s, à deux %s : %s (voûte %s, tuyaux %d)" % [c[0], not c[1].is_empty(), c[2], ["donjon en deux", "Brèches", "Voûte"][maxi(0, c[3])], vaults.keys(), tubes])

	# --- Brèches ---
	var tot := {"best": [0, 0, 0], "ball": [0, 0, 0], "foot": [0, 0, 0]}
	for how in ["best", "ball", "foot"]:
		for s in [3, 11, 27, 41, 58]:
			var r = dungeon_run(s, 1)
			var res = play_breach(r, how, 40.0)
			tot[how][0] += res["hurt"]
			tot[how][1] += res["walls"]
			tot[how][2] += res["beds"]
	check(tot["best"][1] > 40 and tot["best"][2] > 30 and tot["best"][0] == 0, "Brèches : en jouant juste, aucun coup (%d murs, %d lits de pics, %d coups)" % [tot["best"][1], tot["best"][2], tot["best"][0]])
	check(tot["ball"][0] > 10, "Brèches : toujours en boule, les pics le touchent (%d coups)" % tot["ball"][0])
	check(tot["foot"][0] > 10, "Brèches : toujours debout, les murs le touchent (%d coups)" % tot["foot"][0])
	# the ball's hop never clears a bed, whenever it jumps
	var cleared = 0
	for k in 12:
		var r = dungeon_run(5, 1)
		var inp = Game.Controls.new()
		for i in 60 * 3:
			Game.update(r, 1.0 / 60, inp)
			r.events.clear()
		r.obs.clear()
		var px = r.cam + r.sx
		if Game.vault_over(r, px + 400) == null:
			continue
		var bed = Game.add_spikes(r, px + 300, r.speed * Game.BREACH_BED[0], false)
		if not r.ball_on:
			inp.ball = true
		var hurt = false
		for i in 120:
			inp.pressed = r.cam + r.sx >= bed.x - 30 - k * 12 and r.p.ground and i > 2
			inp.hold = true
			Game.update(r, 1.0 / 60, inp)
			inp.ball = false
			if "hurt" in r.events:
				hurt = true
			r.events.clear()
		if not hurt:
			cleared += 1
	check(cleared == 0, "Brèches : le petit saut de la boule ne passe jamais un lit de pics (%d passés)" % cleared)

	# --- Voûte ---
	var vb := {"best": [0, 0, 0, 0, 0, 0], "floor": [0, 0, 0, 0, 0, 0]}
	var holes = 0
	var breaks = 0
	for how in ["best", "floor"]:
		for s in [3, 11, 27, 41, 58]:
			var r = dungeon_run(s, 2)
			var res = play_vault(r, how, 40.0)
			vb[how][0] += res["hurt"]
			vb[how][1] += res["flips"]
			vb[how][2] += res["sticks"]
			vb[how][3] += res["strips"]
			vb[how][4] += res["herses"]
			vb[how][5] += res["quick"]
			var xs: Array = res["slabs"]             # (08/12) the vault's slabs: end to end within a stretch
			xs.sort_custom(func(a, b): return a.x < b.x)
			for j in range(1, xs.size()):
				var hole = xs[j].x - xs[j - 1].y
				if hole > 0.5 and hole < 300.0:
					holes += 1
				elif hole >= 300.0:
					breaks += 1
	check(vb["best"][3] > 30 and vb["best"][2] > 10 and vb["best"][0] == 0, "Voûte : en jouant juste, aucun coup (%d bandes de pics, %d montées, %d coups)" % [vb["best"][3], vb["best"][2], vb["best"][0]])
	check(holes == 0, "Voûte : jamais de trou dans la voûte au fil d'un tronçon (%d trous, %d coupures entre deux tronçons)" % [holes, breaks])
	check(vb["floor"][0] > 10, "Voûte : sans jamais monter, les pics le touchent (%d coups)" % vb["floor"][0])
	check(vb["best"][4] > 40 and vb["best"][5] > 25, "Voûte : des herses en slalom (%d passées), à franchir vite : %d montées ou descentes à moins d'une seconde de la précédente (sur %d)" % [vb["best"][4], vb["best"][5], vb["best"][1]])
	# a portcullis leaves the ball's slit on the other side, and a ball halfway across in front of it is hit
	var rh = dungeon_run(9, 2)
	var inh = Game.Controls.new()
	var slit_ok = false
	if to_vault(rh, inh):
		var pxh = rh.cam + rh.sx
		var vh = Game.vault_over(rh, pxh)
		var uh = vh.y + vh.t
		var flh = Game.floor_at(rh, pxh)
		var hd = Game.add_herse(rh, pxh + 400, true, uh)
		var hu = Game.add_herse(rh, pxh + 600, false, uh)
		var bx0 = pxh + 400 + Game.HERSE_W / 2
		var bx1 = pxh + 600 + Game.HERSE_W / 2
		var mid = (uh + flh) / 2 + Game.BALL_TALL / 2
		var hb = Game.BALL_HALF
		slit_ok = not overlap(hd, bx0 - hb, bx0 + hb, flh - Game.BALL_TALL + 6, flh - 2) and overlap(hd, bx0 - hb, bx0 + hb, mid - Game.BALL_TALL + 6, mid - 2) \
			and not overlap(hu, bx1 - hb, bx1 + hb, uh + 6, uh + Game.BALL_TALL - 2) and overlap(hu, bx1 - hb, bx1 + hb, mid - Game.BALL_TALL + 6, mid - 2)
	check(slit_ok, "Voûte : une herse laisse passer la boule de l'autre côté, pas à mi-chemin")
	# with the Panos' places (the road between two stretches): the corridor goes on across them, played well
	# still no blow, and nothing of it goes unseen (07/12: the « roof » rule of the next pattern took it all)
	Game.PANO_GAPS = true
	var gl := [0, 0, 0, 0]
	for s in [3, 11, 27]:
		var rb = play_breach(dungeon_run(s, 1), "best", 60.0)
		var rv = play_vault(dungeon_run(s, 2), "best", 60.0)
		gl[0] += rb["own"] + rv["own"]          # (the road between two stretches: this player does not play it)
		gl[1] += rb["lost"] + rv["lost"]
		gl[2] += rb["walls"]
		gl[3] += rv["strips"] + rv["herses"]
	Game.PANO_GAPS = false
	check(gl[0] == 0 and gl[1] == 0 and gl[2] > 40 and gl[3] > 30, "avec les places des Panos : aucun coup des murs ni des pics, rien d'effacé devant lui (%d coups, %d effacés ; %d murs, %d bandes et herses)" % gl)
	# up, stuck, down
	var r2 = dungeon_run(9, 2)
	var in2 = Game.Controls.new()
	to_vault(r2, in2)
	var px2 = r2.cam + r2.sx
	var vl = Game.vault_over(r2, px2)
	var stuck_t = -1.0
	var down_t = -1.0
	if vl != null:
		in2.ball = true
		Game.update(r2, 1.0 / 60, in2)
		in2.ball = false
		for i in 3:
			Game.update(r2, 1.0 / 60, in2)
		in2.pressed = true
		Game.update(r2, 1.0 / 60, in2)
		in2.pressed = false
		for i in 60:
			Game.update(r2, 1.0 / 60, in2)
			if r2.flip and r2.p.ground and stuck_t < 0:
				stuck_t = (i + 1) / 60.0
		var vu = vl.y + vl.t
		var on = absf(r2.p.y - (vu + Game.BALL_TALL)) < 0.5
		in2.pressed = true
		Game.update(r2, 1.0 / 60, in2)
		in2.pressed = false
		for i in 60:
			Game.update(r2, 1.0 / 60, in2)
			if not r2.flip and r2.p.ground and down_t < 0:
				down_t = (i + 1) / 60.0
		check(stuck_t > 0 and stuck_t < 0.5 and on and down_t > 0 and down_t < 0.5, "Voûte : la boule monte se coller sous la voûte (%.2f s) et redescend (%.2f s)" % [stuck_t, down_t])
	else:
		check(false, "Voûte : pas de voûte au départ")
	# no Vol under the vault
	var r3 = dungeon_run(9, 1, {"sphere": 1, "flight": 1})
	var in3 = Game.Controls.new()
	to_vault(r3, in3)
	in3.pressed = true
	Game.update(r3, 1.0 / 60, in3)
	var top = r3.p.y
	for i in 90:
		in3.pressed = i % 10 == 0
		in3.hold = true
		Game.update(r3, 1.0 / 60, in3)
		top = minf(top, r3.p.y)
		r3.events.clear()
	var vl3 = Game.vault_over(r3, r3.cam + r3.sx)
	check(vl3 != null and not r3.p.rotor and top >= vl3.y + vl3.t + Game.HERO_H - 1, "pas de Vol sous la voûte : il reste dessous (%.0f, voûte %.0f)" % [top, (vl3.y + vl3.t) if vl3 != null else -1.0])

	# a swarm under the vault: one lane lit, on the floor or at its jump's height, never both, never higher
	var lit_ok = 0
	var lit_bad = 0
	for s2 in [2, 6, 13, 21]:
		for play in [1, 2]:
			var r4 = dungeon_run(s2, play)
			var in4 = Game.Controls.new()
			for i in 60 * 50:
				in4.ball = not r4.ball_on
				var was = r4.fm
				Game.update(r4, 1.0 / 60, in4)
				r4.events.clear()
				if r4.fm != null and r4.fm != was or (r4.fm != null and r4.fm.act.hash() != str(r4.get_meta("act", "")).hash()):
					r4.set_meta("act", str(r4.fm.act))
					if Game._vault_near(r4, r4.cam + r4.sx):
						var on = []
						for k in r4.fm.act.size():
							if r4.fm.act[k]:
								on.append(k)
						if on.size() == 1 and on[0] <= 1:
							lit_ok += 1
						elif not on.is_empty():
							lit_bad += 1
	check(lit_ok > 0 and lit_bad == 0, "nuées sous la voûte : une seule ligne allumée, au sol ou à hauteur de saut (%d vagues, %d mauvaises)" % [lit_ok, lit_bad])

	# --- the gorilla up in the vines ---
	Game.DUNGEON_PLAY = keep
	var g = Game.new_run({}, "endless", 4)
	g.god = true
	Game.launch(g)
	var ig = Game.Controls.new()
	for i in 200:
		Game.update(g, 1.0 / 60, ig)
		g.events.clear()
	g.obs.clear()
	var m = Game.Mount.new()
	m.kind = "gorilla"
	g.mount = m
	ig.pressed = true
	Game.update(g, 1.0 / 60, ig)
	ig.pressed = false
	for i in 12:
		Game.update(g, 1.0 / 60, ig)
	ig.pressed = true
	Game.update(g, 1.0 / 60, ig)
	ig.pressed = false
	var caught = false
	for i in 90:
		Game.update(g, 1.0 / 60, ig)
		g.obs.clear()
		if g.p.hang:
			caught = true
			break
	check(caught and absf(g.p.y - Game.HANG_Y) < 0.5, "le gorille attrape les lianes au second saut (pieds à %.0f)" % g.p.y)

	Game.DUNGEON_PLAY = keep
	print("BILAN niveau 3 et gorille 0.87 : %d vérifications, %d échecs" % [n, fails])
	quit(0 if fails == 0 else 1)
