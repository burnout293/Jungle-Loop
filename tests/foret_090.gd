extends SceneTree
# 0.90: the forest's road made of sections (reglages/foret.txt), the near misses (« Frôlé ! »), the brambles.
#   godot --headless --path . -s tests/foret_090.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

## A road of Histoire laid up to `metres`, him idle and unhurt: what was laid, in order.
func road(sd: int, metres: float) -> Dictionary:
	Game.STORY_TRY = 1
	Game.STORY_CHAP = 0
	var r = Game.new_run(Game.story_kit(0), "story", sd)
	r.god = true
	r.mounts = []
	Game.launch(r)
	var inp = Game.Controls.new()
	var seen := {}
	var marks: Array = []
	var secs := {}
	var grounds := 0
	while r.dist < metres:
		Game.update(r, 1.0 / 60, inp)
		r.events.clear()
		for o in r.obs:
			if not seen.has(o) and not o.own:
				seen[o] = true
				marks.append("%s %.1f %.1f" % [o.kind, o.x, o.w])
		for pl in r.plats:
			if not seen.has(pl):
				seen[pl] = true
				marks.append("%s %.1f %.1f" % [pl.kind, pl.x, pl.w])
				grounds += 1 if pl.kind == "branch" else 0
		for s in r.secs:
			secs[s["x0"]] = s
	return {"marks": marks, "secs": secs.values(), "branches": grounds}

## One step of the run with a press (down) and the button held or not.
func press(r, inp, down: bool, held: bool) -> void:
	if down:
		inp.pressed = true
	inp.hold = held
	Game.update(r, 1.0 / 60, inp)
	inp.pressed = false
	r.events.clear()

## An empty road, him back on the ground, three hearts.
func bare(r, inp) -> void:
	r.obs.clear()
	r.plats.clear()
	r.p.plat = null                                  # (the walkway he stood on is gone too)
	r.p.ground = false
	r.next_x = r.cam + 9000.0
	for i in 90:
		press(r, inp, false, false)
	r.next_x = r.cam + 9000.0
	r.p.inv = 0
	r.hearts = 3

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	Game.set_talks(FileAccess.get_file_as_string("res://reglages/dialogues.txt"))
	Game.set_forest(FileAccess.get_file_as_string("res://reglages/foret.txt"))

	# --- the drawings ---
	var by := {1: 0, 2: 0, 3: 0}
	for s in Game.forest:
		by[s.level] += 1
	check(Game.forest.size() >= 15 and by[1] >= 4 and by[2] >= 4 and by[3] >= 3, "au moins 15 tronçons, de trois niveaux (%s)" % by)
	var bad: Array = []
	for s in Game.forest:                            # nobody jumping a thing meets another one over his head
		var at := {0: [], 1: [], 2: []}
		for row in s.rows:
			if row[1] == ".":
				for c in row[2].length():
					if row[2][c] in ["H", "Y"]:
						at[row[0]].append(c)
		for f in 2:
			for a in at[f]:
				for b in at[f + 1]:
					if absi(a - b) < 2:
						bad.append("%s, étage %d, colonne %d" % [s.name, f, a])
	check(bad.is_empty(), "jamais deux hérissons l'un au-dessus de l'autre %s" % ", ".join(bad))
	for s in Game.forest:                            # whoever runs is never sent into the air at the first column
		if s.cols < 20 or s.cols > 110:
			bad.append(s.name)
	check(bad.is_empty(), "chaque tronçon dure entre 2 et 11 s %s" % ", ".join(bad))

	# --- the road: the same for the same seed, mostly made of sections ---
	var a = road(5, 900.0)
	var b = road(5, 900.0)
	check(a["marks"] == b["marks"] and a["marks"].size() > 60, "même graine, même forêt (%d choses)" % a["marks"].size())
	check(road(6, 300.0)["marks"] != a["marks"].slice(0, 40), "une autre graine, une autre forêt")
	var len_ := 0.0
	var first := 1e9
	var names := {}
	for s in a["secs"]:
		len_ += (s["x1"] - s["x0"]) / Game.PPM
		first = minf(first, s["x0"] / Game.PPM)
		names[s["name"]] = true
	check(first >= Game.FOREST_FROM, "rien avant la fin de la mise en jambes (%.0f m)" % first)
	check(len_ > 900.0 * 0.5, "plus de la moitié de la route en tronçons (%.0f m sur 900)" % len_)
	check(names.size() >= 6, "au moins 6 tronçons différents en une course (%d)" % names.size())
	check(a["branches"] >= 10, "des passerelles tout du long (%d)" % a["branches"])

	# --- brambles: one blow, then he is let through; a near miss is counted, a touch is not ---
	var r = Game.new_run({}, "endless", 7)
	r.max_hearts = 3
	r.hearts = 3
	Game.launch(r)
	var inp = Game.Controls.new()
	while r.dist < 20.0:
		Game.update(r, 1.0 / 60, inp)
		r.obs.clear()
	r.next_x = r.cam + 9000.0
	r.hearts = 3
	Game.add_bramble(r, r.cam + r.sx + 300, 1500.0)
	for i in 60 * 5:
		Game.update(r, 1.0 / 60, inp)
	check(r.hearts == 2, "des ronces : un seul coup, même longues (%d cœurs)" % r.hearts)
	check(r.grazes == 0, "un danger touché n'est pas un frôlé")
	r.next_x = r.cam + 9000.0
	r.obs.clear()
	var g0 = r.gold
	Game.add_hover(r, r.cam + r.sx + 300, Game.FOREST_SKIM, PI * 1.5).amp = 0.0
	for i in 60 * 2:
		Game.update(r, 1.0 / 60, inp)
	check(r.grazes == 0 and r.hearts == 2, "courir dessous sans rien faire : pas un frôlé (%d)" % r.grazes)
	r.obs.clear()
	Game.add_hover(r, r.cam + r.sx + r.speed * 0.82, Game.FOREST_SKIM, PI * 1.5).amp = 0.0
	for i in 60 * 2:                                 # a tap: back on the ground just before it
		press(r, inp, i == 0, i < 2)
	check(r.grazes == 1 and r.gold > g0 and r.hearts == 2, "retombé juste avant, au ras des cheveux : « Frôlé ! », un peu d'or, aucun coup (%d)" % r.grazes)

	# --- the mushroom: it throws him to the second floor, whatever he does, and never hurts ---
	for held in [false, true]:
		bare(r, inp)
		Game.add_shroom(r, r.cam + r.sx + 300, 0)
		Game.add_branch(r, r.cam + r.sx + 300 + r.speed * 0.5, 2000.0, 2)
		var top := 1e9
		var there := false
		for i in 60 * 3:
			press(r, inp, false, held)
			top = minf(top, r.p.y)
			there = there or (r.p.ground and r.p.plat != null and r.p.y < Game.GROUND - Game.FLOOR_H * 1.5)
		check(there and r.hearts == 3, "un champignon jette au 2e étage, %s (sommet %d u)" % ["appui tenu" if held else "sans appui", roundi(Game.GROUND - top)])

	# --- an arrow meets him where it is drawn, its « ! » shown long enough before ---
	for sd in [1, 2, 3]:
		r = Game.new_run({}, "endless", 7 + sd)
		r.max_hearts = 3
		Game.launch(r)
		bare(r, inp)
		r.p.inv = 0
		var at = r.cam + r.sx + r.speed * (2.0 + sd * 0.4)
		var o = Game.add_arrow(r, at, 0)
		var warned := -1.0
		var hit := INF
		for i in 60 * 5:
			Game.update(r, 1.0 / 60, inp)
			if warned < 0 and o.state == "warn":
				warned = r.t
			if hit == INF and r.hearts < 3:
				hit = r.cam + r.sx
				warned = r.t - warned
		check(absf(hit - at) < r.speed * 0.12 and warned >= 0.6, "une flèche arrive là où elle est dessinée (à %d u près, annoncée %.2f s avant)" % [roundi(absf(hit - at)) if hit < INF else -1, warned])

	# --- a section begun is laid to its end: nothing (a talk, a swarm, Vorace) cuts it halfway ---
	var cut: Array = []
	for sd in [1, 2, 3, 4]:
		for q in road(sd, 1300.0)["secs"].slice(0, -1):   # (the last one: still being laid)
			if q["c"] < q["cols"]:
				cut.append("%s à %d m (graine %d)" % [q["name"], q["x0"] / Game.PPM, sd])
	check(cut.is_empty(), "un tronçon commencé est posé jusqu'au bout %s" % ", ".join(cut))
	print("BILAN forêt 0.90 : %d vérifications, %d échecs" % [n, fails])
	quit(1 if fails else 0)
