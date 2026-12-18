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
	check(r.grazes == 1 and r.gold > g0 and r.hearts == 2, "au ras des cheveux : « Frôlé ! », un peu d'or, aucun coup (%d)" % r.grazes)
	print("BILAN forêt 0.90 : %d vérifications, %d échecs" % [n, fails])
	quit(1 if fails else 0)
