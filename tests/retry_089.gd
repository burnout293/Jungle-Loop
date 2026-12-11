extends SceneTree
# 0.89 (11/12), from the blow to the next run: knocked out alone with nothing left to play for (no Couteau suisse,
# no Histoire's chance), a press hurries the capture to its end (Game.END_FAST times as fast), the photo of him on
# the spit still taken. Never while a chance is offered or still to come, never in a race.
#   godot --headless --path . -s tests/retry_089.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

## A run going along, then the last heart lost; stepped until the pygmies have him (or `limit` seconds).
func knocked(knives: int = 0) -> Game.Run:
	var r = Game.new_run({}, "endless", 11)
	r.god = true
	Game.launch(r)
	var inp = Game.Controls.new()
	for i in 240:
		Game.update(r, 1.0 / 60, inp)
	r.obs.clear()
	r.pits.clear()
	r.free_knives = knives
	r.god = false
	r.hearts = 1
	r.p.inv = 0
	Game.hit(r, null)
	for i in 300:
		Game.update(r, 1.0 / 60, inp)
		r.events.clear()
		if r.caught != null:
			break
	return r

## Stepped to its end; `press_at`: seconds after the capture began, the press (< 0: none). Back: how long it
## lasted, whether the photo was asked for, whether the press was taken.
func to_end(r: Game.Run, press_at: float) -> Dictionary:
	var inp = Game.Controls.new()
	var t = 0.0
	var snap = false
	var took = false
	for i in 1200:
		if press_at >= 0 and t >= press_at and not took:
			took = Game.skip_end(r)
		Game.update(r, 1.0 / 60, inp)
		t += 1.0 / 60
		if "snap" in r.events:
			snap = true
		r.events.clear()
		if r.dead:
			break
	return {"t": t, "snap": snap, "took": took, "dead": r.dead}

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	var a = knocked()
	check(a.caught != null, "KO sans couteau : les pygmées le capturent")
	check(Game.end_skippable(a), "rien à jouer : la fin peut être accélérée dès la capture")
	var slow = to_end(a, -1.0)
	check(slow["dead"] and slow["t"] > 3.0, "sans appui, la capture dure comme avant (%.1f s)" % slow["t"])
	var b = knocked()
	var quick = to_end(b, 0.3)
	check(quick["took"], "un appui 0,3 s après la capture est pris")
	check(quick["dead"] and quick["t"] < 1.8, "avec l'appui, fin en %.1f s au lieu de %.1f s" % [quick["t"], slow["t"]])
	check(quick["snap"], "la photo de Pépito sur la broche est quand même prise")
	var c = knocked(1)
	check(c.caught != null and not Game.end_skippable(c), "avec un Couteau suisse : rien n'est accéléré avant l'offre")
	var inp = Game.Controls.new()
	var offered = false
	var refused = true
	var gone_ok = false
	for i in 900:
		Game.update(c, 1.0 / 60, inp)
		c.events.clear()
		if c.caught == null or c.dead:
			break
		if c.caught.phase == "offer":
			offered = true
			if Game.skip_end(c):                     # (a press now: it must not hurry anything)
				refused = false
				break
		if c.caught.phase == "gone":
			gone_ok = Game.end_skippable(c)
			break
	check(offered and refused, "pendant l'offre du couteau, un appui ne passe rien")
	check(gone_ok, "l'offre passée (couteau gardé), la fin peut être accélérée")
	var d = knocked()
	d.race = true
	check(not Game.end_skippable(d), "en Affrontement : jamais")
	var keep = Game.END_FAST
	Game.END_FAST = 1.0
	var e = knocked()
	check(not Game.end_skippable(e), "« fin accélérée par un appui » à 1 : jamais")
	Game.END_FAST = keep
	print("%d vérifications, %d échec(s)" % [n, fails])
	quit(0 if fails == 0 else 1)
