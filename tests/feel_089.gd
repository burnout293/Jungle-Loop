extends SceneTree
# 0.89 (11/12), the feel of the jump: a moment of grace off an edge (« coyote time »). A press a few frames after
# he ran off a ledge still jumps as from the floor (and keeps the double jump); too late, it does not: it waits
# for the landing, as it always did. A jump of his own off the ledge gives no second « floor » jump.
#   godot --headless --path . -s tests/feel_089.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

## A run going along, then a short ledge of his own high over the floor, him on it; `press_after` seconds after
## he runs off its end, a press. What came of it: whether he went up, and his jumps then.
func ledge(press_after: float, jump_first: bool = false) -> Dictionary:
	var r = Game.new_run({}, "endless", 7)
	r.god = true
	Game.launch(r)
	var inp = Game.Controls.new()
	for i in 240:
		Game.update(r, 1.0 / 60, inp)
	r.obs.clear()
	r.pits.clear()
	var px = r.cam + r.sx
	var pl = Game.Plat.new()
	pl.x = px - 60
	pl.w = 120
	pl.y = Game.floor_at(r, px) - 240
	pl.kind = "isle"
	r.plats.append(pl)
	var p = r.p
	p.ground = true
	p.plat = pl
	p.y = pl.y
	p.vy = 0
	p.jumps = 0
	var off_t = -1.0
	var t = 0.0
	var went_up = false
	var jumps_then = -1
	for i in 120:
		inp.pressed = false
		if jump_first and p.ground and p.plat == pl and r.cam + r.sx > pl.x + pl.w - 6:
			inp.pressed = true                       # his own jump, at the very end of the ledge
		if off_t < 0 and not p.ground and p.vy >= 0:
			off_t = t
		if off_t >= 0 and t - off_t >= press_after and jumps_then < 0:
			var vy0 = p.vy
			inp.pressed = true
			Game.update(r, 1.0 / 60, inp)
			went_up = p.vy < -200.0 and vy0 >= -1.0
			jumps_then = p.jumps
			break
		Game.update(r, 1.0 / 60, inp)
		t += 1.0 / 60
	return {"up": went_up, "jumps": jumps_then, "off": off_t}

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	var a = ledge(0.05)
	check(a["off"] >= 0, "il quitte bien le rebord en courant (à %.2f s)" % a["off"])
	check(a["up"], "50 ms après le bord, un appui le fait encore sauter comme du sol")
	check(a["up"] and a["jumps"] == 1, "ce saut-là compte comme le premier : le double saut reste à prendre (sauts %d)" % a["jumps"])
	var b = ledge(0.2)
	check(not b["up"], "200 ms après le bord, plus de saut : l'appui attend l'atterrissage, comme avant")
	var c = ledge(0.05, true)
	check(not c["up"], "sauté lui-même au bord : pas de second saut « du sol » en retombant")
	check(Game.COYOTE >= 0.06 and Game.COYOTE <= 0.15, "un moment de grâce court : %.2f s" % Game.COYOTE)
	print("%d vérifications, %d échec(s)" % [n, fails])
	quit(0 if fails == 0 else 1)
