extends SceneTree
# 0.83 (his wish of 05/12): the run begun as the rhino chases its pygmy to the right: they run off the screen
# (render.gd), the pygmy is found head first 200 m on, then one time in four the rhino waits within 300 m after.
# Here: Game's side, on many seeds: the chance drawn once past 200 m, about one in four, the rhino laid in that
# stretch when it is; nothing drawn without the chase; the rhino turned off in Montures: never.

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

## Runs to `to` metres; returns [its chase_due once drawn, the rhinos laid (metres)].
func ride(seed: int, fled: bool, mounts: Array, to: float) -> Array:
	var r = Game.new_run({}, "endless", seed)
	r.god = true
	r.mounts = mounts
	r.chase_fled = fled
	Game.launch(r)
	var inp = Game.Controls.new()
	var seen := {}
	var guard = 0
	while r.cam / Game.PPM < to and guard < 20000:
		Game.update(r, 1.0 / 30, inp)
		guard += 1
		for it in r.items:
			if it.kind == "rhino":
				seen[roundi(it.x / Game.PPM)] = true
	return [r.chase_due, seen.keys()]

func _init() -> void:
	var drawn = 0
	var lucky = 0
	var runs = 40
	for s in runs:
		var res = ride(1000 + s, true, ["gorilla", "rhino", "dragonfly"], 520.0)
		if res[0] != -2.0:
			drawn += 1
		var inside = (res[1] as Array).filter(func(m): return m >= 200 and m <= 520)
		# a lucky run has turned chase_due back to -1 once its rhino is laid: count the rhinos in the stretch instead
		if inside.size() > 0:
			lucky += 1
	check(drawn == runs, "la chance est tirée une fois passé 200 m (%d / %d)" % [drawn, runs])
	check(lucky >= 4 and lucky <= 18, "Rhino entre 200 et 520 m environ une fois sur quatre (%d / %d ; les autres montures, pas avant 700 m)" % [lucky, runs])
	var off = 0
	for s in 12:
		var res = ride(2000 + s, true, ["gorilla", "dragonfly"], 520.0)
		off += (res[1] as Array).size()
	check(off == 0, "Rhino retiré des Montures : jamais (%d)" % off)
	var plain = ride(3000, false, ["gorilla", "rhino", "dragonfly"], 260.0)
	check(plain[0] == -2.0, "sans la poursuite : rien de tiré")
	print("BILAN poursuite 0.83 : %d vérifications, %d échecs" % [n, fails])
	quit()
