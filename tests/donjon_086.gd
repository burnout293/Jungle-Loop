extends SceneTree
# 23/12: the dungeon's road, made of drawn sections like the forest's (reglages/donjon.txt), « systématiquement »:
# everywhere in the level, in every mode, with the Sphère or without it; Brèches and Voûte in one (walls the ball
# breaks, the rail under the vault, the portcullises), the walkways, the pipes. (Before: split_067, level3_087.)
# Whether each section can be passed unhurt, and how hard it is: tools/road_lab (donjon.sh, run.sh).
#   godot --headless --path . -s tests/donjon_086.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

const BALL := {"sphere": 1}

func start(sd: int, ups: Dictionary, mode := "endless", coop := false):
	var r = Game.coop_run(ups, sd, 0, false, mode) if coop else Game.new_run(ups, mode, sd)
	r.up = ups.duplicate()
	r.god = true
	r.mounts = []
	r.biome = 3
	r.prev_biome = 3
	r.next_biome_at = INF
	r.coop_biome_x = INF
	r.boss_at = INF
	r.talks = []
	r.talk_zones = []
	Game.launch(r)
	return r

## A road of the dungeon up to `metres`, him idle and unhurt: what was laid.
func road(sd: int, metres: float, ups: Dictionary, mode := "endless", coop := false) -> Dictionary:
	Game.lay_log = []
	var r = start(sd, ups, mode, coop)
	var inp = Game.Controls.new()
	var seen := {}
	var out = {"marks": [], "secs": {}, "kinds": {}, "tubes": 0, "vaults": 0, "gangs": 0, "dirs": {}, "first_vault": INF, "fm": 0, "fm_vault": 0}
	while r.dist < metres:
		Game.update(r, 1.0 / 30, inp)
		r.events.clear()
		for o in r.obs:
			if not seen.has(o) and not o.own:
				seen[o] = true
				out["marks"].append("%s %.0f %.0f" % [o.kind, o.meet if o.lead > 0 else o.x, o.w])
				var k = o.kind + (" haut" if o.up and o.kind in ["herse", "spikes"] else "")
				out["kinds"][k] = out["kinds"].get(k, 0) + 1
		for pl in r.plats:
			if not seen.has(pl):
				seen[pl] = true
				out["marks"].append("%s %.0f %.0f" % [pl.kind, pl.x, pl.w])
				if pl.vault:
					out["vaults"] += 1
					out["first_vault"] = minf(out["first_vault"], pl.x)
				elif pl.kind == "gang":
					out["gangs"] += 1
		for z in r.zones:
			if z.tube != 0 and not seen.has(z):
				seen[z] = true
				out["tubes"] += 1
		if r.fm != null:
			out["fm"] += 1
			if Game.vault_over(r, r.cam + r.sx) != null:
				out["fm_vault"] += 1
		for s in r.secs:
			out["secs"][s["x0"]] = s
		for k in r.dir_cd:
			if not out["dirs"].has(k):
				out["dirs"][k] = r.cam + r.sx
	out["log"] = Game.lay_log.duplicate()
	Game.lay_log = null
	return out

func share(rd: Dictionary, metres: float) -> float:
	var len_ := 0.0
	for s in rd["secs"].values():
		len_ += maxf(0.0, minf(s["x1"], metres * Game.PPM) - s["x0"])
	return len_ / ((metres - Game.ROAD_FROM) * Game.PPM)

## An empty dungeon, him on the ground.
func bare(ups: Dictionary):
	var r = start(5, ups)
	r.god = false
	r.max_hearts = 3
	var inp = Game.Controls.new()
	while r.dist < 25.0:
		Game.update(r, 1.0 / 60, inp)
		r.obs.clear()
		r.events.clear()
	r.next_x = r.cam + 20000.0
	r.next_fm = INF
	r.obs.clear()
	r.plats.clear()
	r.p.plat = null
	r.hearts = 3
	r.p.inv = 0
	return r

func step(r, inp, k: int, press := false, ball := false) -> void:
	for i in k:
		inp.pressed = press and i == 0
		inp.ball = ball and i == 0
		Game.update(r, 1.0 / 60, inp)
		r.next_x = maxf(r.next_x, r.cam + 9000.0)
	inp.pressed = false
	inp.ball = false

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	Game.set_talks(FileAccess.get_file_as_string("res://reglages/dialogues.txt"))

	# --- the drawings ---
	var all = Game.sections(3)
	var by := {1: 0, 2: 0, 3: 0}
	var odd: Array = []
	var bare_wall: Array = []
	var vaulted := 0
	for s in all:
		if not s.link:
			by[s.level] += 1
		var roof := ""
		for row in s.rows:
			if row[1] == "#":
				roof = row[2]
				vaulted += 1
		for row in s.rows:
			if row[1] != ".":
				continue
			for c in row[2].length():
				var ch = row[2][c]
				if not ch in " .HhYrSoGCxMDwWAVvuUTt/^\\;":
					odd.append("%s « %s »" % [s.name, ch])
				if ch in "WAVv" and row[0] == 0 and (c >= roof.length() or roof[c] != "#"):
					bare_wall.append("%s, colonne %d" % [s.name, c])
	check(by[1] >= 5 and by[2] >= 8 and by[3] >= 8, "au moins 21 tronçons, de trois niveaux (%s)" % by)
	check(vaulted >= 12, "la moitié avec une voûte (%d)" % vaulted)
	check(odd.is_empty(), "que des signes connus %s" % ", ".join(odd))
	check(bare_wall.is_empty(), "murs et herses toujours sous une voûte %s" % ", ".join(bare_wall))
	for b in Game.ROAD_FILES:                        # (23/12) the dungeon's long ones were never laid: longer than what is looked at
		var long = Game.sections(b).filter(func(s): return s.cols * Game.ROAD_CELL > Game.ROAD_ROOM)
		check(long.is_empty(), "%s : aucun tronçon plus long que la route regardée devant (%s)" % [Game.ROAD_FILES[b], long.map(func(s): return s.name)])
	check(all.filter(func(s): return s.flat).size() >= 5, "des tronçons sans passerelle, pour passer devant les Panos")

	# --- the road: sections everywhere, whatever the mode and the kit ---
	var a = road(5, 900.0, BALL)
	check(a["marks"] == road(5, 900.0, BALL)["marks"] and a["marks"].size() > 60, "même graine, même donjon (%d choses)" % a["marks"].size())
	check(a["marks"].slice(0, 40) != road(6, 300.0, BALL)["marks"].slice(0, 40), "une autre graine, un autre donjon")
	for c in [["Sans fin, Sphère", BALL, "endless", false], ["Sans fin, sans rien", {}, "endless", false], ["Histoire, Vol et Sphère", {"flight": 1, "sphere": 1}, "story", false], ["à deux", BALL, "endless", true]]:
		var tot := 0.0
		var old := {}
		for sd in [3, 11, 27]:
			var rd = road(sd, 1200.0, c[1], c[2], c[3])
			tot += share(rd, 1200.0) / 3
			for e in rd["log"]:
				if not e[1] in ["donjon", "coins"] and e[0] >= Game.ROAD_FROM * Game.PPM and e[0] < 1150 * Game.PPM:
					old[e[1]] = old.get(e[1], 0) + 1
		check(tot >= 0.7, "%s : %d %% de la route en tronçons" % [c[0], roundi(tot * 100)])
		check(old.is_empty(), "%s : plus aucun ancien motif %s" % [c[0], old])

	# --- over a few levels, every section comes, and each thing of it ---
	var names := {}
	var kinds := {}
	var tubes := 0
	var gangs := 0
	var fm := [0, 0]
	var dry := 0                                     # the longest stretch without a vault
	for sd in range(1, 15):
		var rd = road(sd, 1480.0, {"flight": 1, "sphere": 1})
		for s in rd["secs"].values():
			names[s["name"]] = names.get(s["name"], 0) + 1
		for k in rd["kinds"]:
			kinds[k] = kinds.get(k, 0) + rd["kinds"][k]
		tubes += rd["tubes"]
		fm[0] += rd["fm"]
		fm[1] += rd["fm_vault"]
		var since := 0
		for s in rd["secs"].values():
			var kind = all.filter(func(q): return q.name == s["name"])[0]
			since = 0 if kind.vault else since + (0 if kind.link or kind.flat else 1)
			dry = maxi(dry, since)
		gangs += rd["gangs"]
	var never = all.filter(func(s): return not s.link and not names.has(s.name)).map(func(s): return s.name)
	check(names.size() >= 24 and never.size() <= 6, "en 14 traversées, %d tronçons différents (pas encore vus : %s)" % [names.size(), never])   # (about 60 drawn among 40)
	for k in ["wall", "herse", "herse haut", "spikes", "spikes haut", "spiky", "dart", "hover", "shroom"]:
		check(kinds.get(k, 0) >= 5, "il y a de tout : %s (%d)" % [k, kinds.get(k, 0)])
	check(tubes >= 1 and gangs >= 40, "des tuyaux (%d), des passerelles (%d)" % [tubes, gangs])
	check(dry <= 2, "avec la Sphère, une voûte au moins tous les deux grands tronçons (%d d'affilée sans)" % dry)
	check(fm[0] > 0 and fm[1] == 0, "les nuées attendent la fin des voûtes (%d images, %d dessous)" % fm)
	var none = road(4, 1200.0, {})
	check(not none["kinds"].has("wall") and not none["kinds"].has("herse"), "sans la Sphère : ni mur ni herse au sol")

	# --- P.I.F. explains the vault before it comes ---
	var told = road(3, 900.0, {"flight": 1, "sphere": 1}, "story")
	check(told["dirs"].has("voute") and told["dirs"]["voute"] < told["first_vault"] + 60, "P.I.F. explique la voûte avant qu'elle arrive (%d m, voûte à %d m)" % [told["dirs"].get("voute", 0) / Game.PPM, told["first_vault"] / Game.PPM])

	# --- a wall: the ball goes through, on foot it is one blow, then he is let through ---
	var inp = Game.Controls.new()
	for ball in [true, false]:
		var r = bare(BALL)
		if ball:
			step(r, inp, 10, false, true)
		var px = r.cam + r.sx
		Game.add_wall(r, px + 300, Game.GROUND, 270.0)
		step(r, inp, 90)
		check(r.hearts == (3 if ball else 2) and r.cam + r.sx > px + 400, "un mur fissuré, %s : %d cœurs" % ["en boule" if ball else "à pied", r.hearts])

	# --- the vault: up to its rail, down again; one runs on it; no Vol under it ---
	var r2 = bare(BALL)
	var top = Game.GROUND - Game.FLOOR_H * Game.VAULT_N
	Game.add_vault(r2, r2.cam + r2.sx - 200, r2.cam + r2.sx + 6000, top)
	step(r2, inp, 5, false, true)
	step(r2, inp, 1, true)
	var up_t := -1.0
	for i in 60:
		step(r2, inp, 1)
		if up_t < 0 and r2.flip and r2.p.ground:
			up_t = (i + 1) / 60.0
	check(up_t > 0 and up_t < 0.5 and absf(r2.p.y - (top + Game.SLAB_T + Game.BALL_TALL)) < 0.6, "la boule monte se coller sous la voûte (%.2f s)" % up_t)
	step(r2, inp, 1, true)
	var down_t := -1.0
	for i in 60:
		step(r2, inp, 1)
		if down_t < 0 and not r2.flip and r2.p.ground:
			down_t = (i + 1) / 60.0
	check(down_t > 0 and down_t < 0.5 and absf(r2.p.y - Game.GROUND) < 0.6, "et redescend (%.2f s)" % down_t)
	var under = top + Game.SLAB_T                    # the portcullises leave the ball's slit on the other side only
	var px2 = r2.cam + r2.sx
	var hd = Game.add_herse(r2, px2 + 3000, true, under)
	var hu = Game.add_herse(r2, px2 + 3300, false, under)
	var hits = func(o, foot: float, tall: float) -> bool: return not (o.y + 6 > foot - 2 or o.y + o.h - 6 < foot - tall + 6)
	check(not hits.call(hd, Game.GROUND, Game.BALL_TALL) and hits.call(hd, under + Game.BALL_TALL, Game.BALL_TALL) and hits.call(hu, Game.GROUND, Game.BALL_TALL) and not hits.call(hu, under + Game.BALL_TALL, Game.BALL_TALL), "une herse laisse passer la boule de l'autre côté seulement")
	check(not hits.call(hd, Game.GROUND, Game.HERO_H), "sous celle qui pend, on passe aussi debout")
	var r3 = bare({"sphere": 1, "flight": 1})
	Game.add_vault(r3, r3.cam + r3.sx - 200, r3.cam + r3.sx + 6000, top)
	var high = r3.p.y
	for i in 90:
		inp.hold = true
		step(r3, inp, 1, i % 10 == 0)
		high = minf(high, r3.p.y)
	inp.hold = false
	check(not r3.p.rotor and high >= under + Game.HERO_H - 1, "pas de Vol sous la voûte")
	var r4 = bare({})
	Game.add_vault(r4, r4.cam + r4.sx - 200, r4.cam + r4.sx + 6000, top)
	r4.p.y = top - 60
	r4.p.vy = 0.0
	r4.p.ground = false
	step(r4, inp, 60)
	check(r4.p.ground and absf(r4.p.y - top) < 1.0, "on court sur la voûte")

	# --- the pipes: the ball goes in, up to the vault's top; on foot he runs by ---
	for ball in [true, false]:
		var r = bare(BALL)
		var px = r.cam + r.sx
		Game.add_vault(r, px - 200, px + 6000, top)
		Game._tube(r, px + 400, Game.TUBE_W, Game.GROUND, top, true, Game.TUBE_SHAPES[0])
		if ball:
			step(r, inp, 5, false, true)
		var inside := false
		for i in 60 * 3:
			step(r, inp, 1)
			inside = inside or r.p.ball != null
		check(inside == ball and absf(r.p.y - (top if ball else Game.GROUND)) < 1.0, "un tuyau, %s" % ["en boule : il monte sur la voûte" if ball else "à pied : il passe devant"])

	# --- the gorilla up in the vines (0.87: its second jump had lost them to the ceiling) ---
	var g = Game.new_run({}, "endless", 4)
	g.god = true
	Game.launch(g)
	for i in 200:
		Game.update(g, 1.0 / 60, inp)
		g.events.clear()
	g.obs.clear()
	var m = Game.Mount.new()
	m.kind = "gorilla"
	g.mount = m
	step(g, inp, 13, true)
	step(g, inp, 1, true)
	var caught := false
	for i in 90:
		Game.update(g, 1.0 / 60, inp)
		g.obs.clear()
		caught = caught or g.p.hang
	check(caught, "le gorille attrape les lianes au second saut")
	print("BILAN donjon 0.86 : %d vérifications, %d échecs" % [n, fails])
	quit(1 if fails else 0)
