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
	Game.set_road(0, FileAccess.get_file_as_string("res://reglages/foret.txt"))
	var forest = Game.sections(0)

	# --- the drawings ---
	var by := {1: 0, 2: 0, 3: 0}
	for s in forest:
		by[s.level] += 1
	check(forest.size() >= 15 and by[1] >= 4 and by[2] >= 4 and by[3] >= 3, "au moins 15 tronçons, de trois niveaux (%s)" % by)
	var bad: Array = []
	for s in forest:                                 # nobody jumping a thing meets another one over his head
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
	for s in forest:                                 # whoever runs is never sent into the air at the first column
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
	check(first >= Game.ROAD_FROM, "rien avant la fin de la mise en jambes (%.0f m)" % first)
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
	# --- « Sans faute ! »: a section without a blow gives a leaf and gold; three leaves take a blow; one before that scatters them ---
	r = Game.new_run({}, "endless", 5)
	r.max_hearts = 3
	Game.launch(r)
	bare(r, inp)
	r.secs.clear()
	var gold := []
	for k in Game.LEAF_FULL:                         # three short sections, nothing in them
		r.secs.append({"name": "t", "level": 1 + k, "x0": r.cam + r.sx + 60 + k * 200, "x1": r.cam + r.sx + 200 + k * 200, "c": 1, "cols": 1})
	var was = r.gold
	var seen_ev: Array = []
	var got := 0
	for i in 60 * 4:
		Game.update(r, 1.0 / 60, inp)
		if r.leaves > got:
			got = r.leaves
			gold.append(r.gold - was)
			was = r.gold
		seen_ev.append_array(r.events.filter(func(e): return e in ["clean", "leafshield", "leafbreak"]))
		r.events.clear()
	check(r.leaves == Game.LEAF_FULL and seen_ev == ["clean", "clean", "leafshield"], "trois tronçons sans un coup : trois feuilles, le bouclier (%s)" % [seen_ev])
	check(gold.size() == 3 and gold[0] > 0 and gold[2] > gold[0], "et de l'or, plus quand c'est plus dur (%s)" % [gold])
	r.obs.clear()
	Game.add_obs(r, r.cam + r.sx + 200, Game.GROUND - Game.SPIKY_H, Game.SPIKY_W, Game.SPIKY_H, "spiky", false)
	for i in 60:
		Game.update(r, 1.0 / 60, inp)
	check(r.hearts == 3 and r.leaves == 0, "le bouclier encaisse le coup : aucun cœur perdu, plus de feuilles (%d cœurs, %d feuilles)" % [r.hearts, r.leaves])
	bare(r, inp)
	r.hearts = 3
	r.leaves = 2
	r.secs = [{"name": "t", "level": 1, "x0": r.cam + r.sx + 10, "x1": r.cam + r.sx + 700, "c": 1, "cols": 1}]
	Game.add_obs(r, r.cam + r.sx + 200, Game.GROUND - Game.SPIKY_H, Game.SPIKY_W, Game.SPIKY_H, "spiky", false)
	for i in 60 * 3:
		Game.update(r, 1.0 / 60, inp)
	check(r.hearts == 2 and r.leaves == 0, "deux feuilles ne protègent pas : un cœur, les feuilles s'envolent, ce tronçon n'en donne pas (%d cœurs, %d feuilles)" % [r.hearts, r.leaves])

	# --- the ground's dangers in a section are plants, the walkways' hedgehogs; a plant snaps once, as he goes over it ---
	bare(r, inp)
	r.secs.clear()
	var px = r.cam + r.sx
	Game.add_branch(r, px + 900, 1200.0, 1)
	Game._road_thing(r, "H", px + r.speed * 0.62, 0)
	Game._road_thing(r, "H", px + 1500, 1)
	var sorts = r.obs.map(func(o): return o.plant)
	check(sorts == [true, false], "au sol une plante, sur la passerelle un hérisson (%s)" % [sorts])
	var snaps := 0
	for i in 60 * 2:
		inp.pressed = i == 14
		inp.hold = i >= 14 and i < 26
		Game.update(r, 1.0 / 60, inp)
		snaps += r.events.count("snap")
		r.events.clear()
	check(snaps == 1 and r.hearts == 3, "la plante claque une fois, quand il passe au-dessus (%d fois, %d cœurs)" % [snaps, r.hearts])

	# --- level 1 never goes faster than its ceiling; the endless forest does ---
	Game.STORY_TRY = 1
	r = Game.new_run(Game.story_kit(0), "story", 3)
	r.god = true
	Game.launch(r)
	var fast := 0.0
	while r.dist < 1300:
		Game.update(r, 1.0 / 60, inp)
		r.events.clear()
		fast = maxf(fast, r.speed)
	check(fast <= Game.FOREST_CAP + 1 and fast >= Game.FOREST_CAP - 40, "niveau 1 : %d u/s au plus (plafond %d)" % [roundi(fast), roundi(Game.FOREST_CAP)])
	print("BILAN forêt 0.90 : %d vérifications, %d échecs" % [n, fails])
	quit(1 if fails else 0)
