extends SceneTree
# 23/12: level 3 of Histoire, the Gulf (gulf.gd): one command all along. The dive from the heights, the lianas (held:
# he hangs; let go: he flies on), the dry ones, the falls (a blow, thrown back up), the islands that give a leaf, the
# knock-out (the long fall), the way out into the city; the same road for the same seed; a good robot gets through
# nearly unhurt, an ordinary one can finish; elsewhere (Run illimitée, two players) the dungeon as before.
#   godot --headless --path . -s tests/gulf_086.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

func start(sd: int, god := true):
	var r = Game.new_run({"flight": 1, "sphere": 1, "tnt": 1, "scatter": 1}, "story", sd)
	r.god = god
	r.mounts = []
	Game.launch(r)
	for k in ["say_queue", "talks", "talk_zones", "guards"]:
		r.set(k, [])
	r.saying = ""
	r.biome = Game.SKY
	r.prev_biome = Game.SKY
	r.wait = 0.0
	r.exploded = true
	r.intro = false
	r.boss_at = INF
	r.out = 2
	r.cam = 80000.0
	r.sx = r.home
	r.held = 0.0
	r.dist = 2000.0
	r.eagle_done = true
	r.next_x = r.cam + 3000.0
	r.p.y = 250.0
	Gulf.dive(r)
	return r

func go(r, inp, secs: float, bot = null, stop: Callable = func(_r): return false) -> Dictionary:
	var out = {"hurt": 0, "ev": {}, "t": 0.0, "press": 0}
	while out["t"] < secs and not r.dead and not stop.call(r):
		if bot != null:
			var was = bot.held
			var now = bot.play(r, 1.0 / 60) if r.gulf else false
			inp.pressed = now and not was
			inp.hold = now
			out["press"] += 1 if inp.pressed else 0
		Game.update(r, 1.0 / 60, inp)
		inp.pressed = false
		out["t"] += 1.0 / 60
		for e in r.events:
			out["ev"][e] = out["ev"].get(e, 0) + 1
		r.events.clear()
	out["hurt"] = out["ev"].get("hurt", 0)
	return out

func _init() -> void:
	Tune.load_file()
	Game.set_talks(FileAccess.get_file_as_string("res://reglages/dialogues.txt"))
	var inp = Game.Controls.new()

	# --- where it comes ---
	var st = Game.new_run({}, "story", 1)
	var en = Game.new_run({"flight": 1}, "endless", 1)
	check(Game.next_biome(st, Game.SKY) == Gulf.ID and Game.next_biome(st, Gulf.ID) == 2, "Histoire : les hauteurs, le Gouffre, la ville")
	check(Game.next_biome(en, Game.SKY) == 3, "Sans fin : le donjon, comme avant")
	check(Game.next_biome(Game.coop_run({}, 1, 0, false, "story"), Game.SKY) == 3, "à deux : le donjon, comme avant")

	# --- the dive, the first branch ---
	var r = start(3)
	go(r, inp, Gulf.DIVE + 0.1)
	check(r.gulf and r.biome == Gulf.ID and r.plunge > 0, "il plonge dans la brume et arrive dans le Gouffre")
	go(r, inp, 1.2)
	check(r.gulf_s.ground and r.plunge < 0, "il se reçoit sur une longue branche, la brume dissipée")
	inp.tnt = true
	inp.ball = true
	go(r, inp, 0.05)
	check(not r.ball_on and r.tnt.cd == 0, "une seule commande : ni Sphère ni TNT ici")

	# --- a liana: held he hangs, let go he flies on ---
	r.obs = []
	var s = r.gulf_s
	s.ground = false
	s.plat = null
	s.off = 1.0
	r.vines = []
	r.next_x = INF
	var v = Gulf.vine(r, s.x + 250.0, 90.0)
	s.y = 330.0
	s.vy = 0.0
	inp.pressed = true
	inp.hold = true
	go(r, inp, 0.1)
	check(s.vine == v, "appui tenu en l'air : il attrape la liane devant lui")
	go(r, inp, 3.0, null, func(q): return q.gulf_s.th > 0.6)
	check(s.vine == v and s.vx > 250, "il se balance vers l'avant (%d u/s)" % s.vx)
	inp.hold = false
	go(r, inp, 0.05)
	check(s.vine == null and s.vy < -250 and s.vx > 300, "relâché : il s'élance vers le haut et l'avant (%d, %d)" % [s.vx, s.vy])
	var dry = Gulf.vine(r, s.x + 250.0, 60.0, true)
	s.last = null
	s.y = 330.0
	s.vy = 0.0
	inp.pressed = true
	inp.hold = true
	go(r, inp, Gulf.DRY + 0.3)
	check(dry.broke > 0 and s.vine != dry, "une liane sèche casse")

	# --- falling: one blow, thrown back up, a liana in reach ---
	inp.hold = false
	r.god = false
	r.max_hearts = 3
	r.hearts = 3
	r.leaves = 0
	r.p.inv = 0.0
	r.vines = []
	r.plats = []
	s.vine = null
	s.ground = false
	s.y = Gulf.DEEP - 5
	s.vy = 600.0
	go(r, inp, 0.1)
	check(r.hearts == 2 and s.vy < -800, "une chute : un cœur, et P.I.F. le relance")
	go(r, inp, 0.7)
	check(s.y < 400 and Gulf.target(s, r.vines) != null, "une liane l'attend là-haut (pieds à %d)" % s.y)

	# --- the last heart: the long fall, as in level 2 ---
	r.hearts = 1
	r.p.inv = 0.0
	s.y = Gulf.DEEP - 5
	s.vy = 600.0
	go(r, inp, 0.1)
	check(r.skyfall != null, "le dernier cœur : la longue chute jusqu'à la forêt")
	go(r, inp, 9.0)
	check(r.dead and not r.gulf, "puis la fin")

	# --- the same road for the same seed ---
	var marks: Array = []
	for sd in [7, 7, 8]:
		var q = Game.new_run({}, "story", sd)
		Game.W = q.rng
		Gulf.enter(q, 0.0)
		while q.next_x < 30000:
			Gulf.lay(q, q.next_x)
		marks.append(q.vines.map(func(k): return "%d %d" % [k.x, k.y]) + q.obs.map(func(o): return "%d %d" % [o.x, o.y]))
	check(marks[0] == marks[1] and marks[0] != marks[2], "même graine, même Gouffre (%d choses)" % marks[0].size())

	# --- whole levels, by the robot ---
	for c in [[0.0, 3.5, "un très bon joueur"], [0.05, 7.0, "un joueur moyen"]]:
		var hurt := 0.0
		var done := 0
		var secs := 0.0
		var press := 0
		var clean := 0
		for sd in [1, 2, 3]:
			var q = start(sd)
			var bot = GulfBot.new()
			bot.slip = c[0]
			bot.dice.seed = sd
			var o = go(q, inp, 130.0, bot, func(z): return z.biome == 2 and not z.gulf and z.plunge < 0)
			hurt += o["hurt"] / 3.0
			secs += o["t"] / 3.0
			press += o["press"]
			clean += q.cleans
			inp.hold = false
			if q.biome == 2 and not q.gulf:
				go(q, inp, 1.5)
				done += 1 if q.p.ground and absf(q.p.y - Game.floor_at(q, q.cam + q.sx)) < 1 else 0
		check(done == 3, "%s va au bout et court dans la ville (%d sur 3)" % [c[2], done])
		check(hurt <= c[1], "%s : %.1f coups par niveau (%d s, %d appuis par minute, %d îles sans faute)" % [c[2], hurt, secs, press * 20 / secs, clean])
	print("BILAN Gouffre : %d vérifications, %d échecs" % [n, fails])
	quit(1 if fails else 0)
