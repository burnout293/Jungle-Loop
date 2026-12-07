extends SceneTree
# 0.86, his design of 07/12 for the gorilla: two lanes tall; on its road nothing but waves of missiles, each leaving
# the two lanes of one level free (the floor or the vines), crates it breaks as it lands, coins. And the Panos of
# the dungeon: the deck of the dungeon in two never runs across one (« totalement indépendantes d'autre décors »).
#   godot --headless --path . -s tests/gorilla_086.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

func overlap(a0: float, a1: float, b0: float, b1: float) -> bool:
	return a0 < b1 and b0 < a1

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	var G = Game.GROUND
	var M: Dictionary = Game.MOUNTS["gorilla"]
	var L: Array = Game.GORILLA_LANES
	var lane = func(k): return [G - L[k] - Game.DART_H / 2, G - L[k] + Game.DART_H / 2]
	var floor_box = [G - M["tall"] + 6, G - 2]
	var hang_box = Game.GORILLA_HANG
	var hits_floor = []
	var hits_hang = []
	for k in 4:
		var y = lane.call(k)
		hits_floor.append(overlap(y[0], y[1], floor_box[0], floor_box[1]))
		hits_hang.append(overlap(y[0], y[1], hang_box[0], hang_box[1]))
	check(hits_floor == [true, true, false, false] and hits_hang == [false, false, true, true],
		"deux lignes de haut : au sol les deux du bas, aux lianes les deux du haut (sol %s, lianes %s)" % [hits_floor, hits_hang])

	# its road: only missiles (and crates, coins), each wave leaving one level free
	var kinds := {}
	var bad_waves := 0
	var waves := 0
	var crates := 0
	for s in [3, 11, 27, 41, 58]:
		var r = Game.new_run({}, "endless", s)
		r.god = true
		Game.launch(r)
		var inp = Game.Controls.new()
		for i in 600:
			Game.update(r, 1.0 / 60, inp)
		r.obs.clear()                            # what was laid before the ride, gone: only its own road counts
		var m = Game.Mount.new()
		m.kind = "gorilla"
		r.mount = m
		var before := {}
		for o in r.obs:
			before[o] = true
		var dseen := {}
		var from_x = r.next_x
		var seen := {}
		for i in 60 * 25:
			Game.update(r, 1.0 / 60, inp)
			r.events.clear()
			if r.mount == null:                      # the idle hero is thrown off by a wave: back on (the road stays his)
				var m3 = Game.Mount.new()
				m3.kind = "gorilla"
				r.mount = m3
			for o in r.obs:
				if not before.has(o) and not seen.has(o) and o.x >= from_x:
					seen[o] = [roundi(o.x), roundi(o.alt)]   # where it was laid (it moves once it charges)
			for dc in r.decor:
				if dc.x >= from_x:
					dseen[dc] = true
		crates += dseen.size()
		var cols := {}
		for o in seen:
			kinds[o.kind] = kinds.get(o.kind, 0) + 1
			if o.kind == "dart":
				var key = seen[o][0]
				if not cols.has(key):
					cols[key] = []
				cols[key].append(seen[o][1])
		for key in cols:
			waves += 1
			var alts: Array = cols[key]
			alts.sort()
			if alts != [roundi(L[0]), roundi(L[1])] and alts != [roundi(L[2]), roundi(L[3])]:
				bad_waves += 1
	check(kinds.keys() == ["dart"] or kinds.is_empty() == false and kinds.keys().all(func(k): return k == "dart"),
		"sur sa route, rien que des missiles (%s)" % [kinds])
	check(waves >= 10 and bad_waves == 0, "chaque vague laisse libres les deux lignes d'un niveau (%d vagues, %d mauvaises)" % [waves, bad_waves])
	check(crates > 0, "des caisses sur sa route (%d)" % crates)

	# it lands: the crates around it burst
	var g = Game.new_run({}, "endless", 5)
	g.god = true
	Game.launch(g)
	var inp2 = Game.Controls.new()
	for i in 300:
		Game.update(g, 1.0 / 60, inp2)
	var m2 = Game.Mount.new()
	m2.kind = "gorilla"
	g.mount = m2
	Game.update(g, 1.0 / 60, inp2)
	var px = g.cam + g.sx
	Game.add_decor(g, px + 140)
	var dc = g.decor[-1]
	g.p.ground = false
	g.p.plat = null
	g.p.y = Game.floor_at(g, px) - 120
	g.p.vy = 200
	var landed = false
	for i in 120:
		Game.update(g, 1.0 / 60, inp2)
		if g.p.ground:
			landed = true
			break
	check(landed and dc.broken, "il retombe au sol : la caisse à côté vole en éclats")

	# the dungeon's Panos: no deck across their stretch
	var r3 = Game.new_run({}, "endless", 3)
	r3.god = true
	Game.launch(r3)
	var inp3 = Game.Controls.new()
	var decks := {}
	var gaps := {}
	var t := 0.0
	while r3.dist < 3000 and t < 600:
		t += 1.0 / 30
		Game.update(r3, 1.0 / 30, inp3)
		r3.events.clear()
		for pl in r3.plats:
			if pl.kind == "slab" and absf(pl.y - (Game.floor_at(r3, pl.x) - Game.DECK_H)) < 2:
				decks[Vector2(pl.x, pl.x + pl.w)] = true
		var gp = Game.pano_gap(r3, r3.next_x)
		if gp.x < INF:
			gaps[gp] = true
	var crossed := 0
	for gp in gaps:
		for dk in decks:
			if overlap(dk.x, dk.y, gp.x + Game.PANO_ROOM, gp.y - Game.PANO_ROOM):
				crossed += 1
	check(not gaps.is_empty() and not decks.is_empty() and crossed == 0, "le pont du donjon ne passe jamais devant un Pano (%d places, %d dalles, %d croisées)" % [gaps.size(), decks.size(), crossed])
	print("BILAN gorille et Panos 0.86 : %d vérifications, %d échecs" % [n, fails])
	quit(0 if fails == 0 else 1)
