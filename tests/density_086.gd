extends SceneTree
# 0.86: how full the road is (« vraiment trop vide »): the dangers laid per 100 m of a Run illimitée, the
# hero idle and unhurt (each wave of a swarm counted as one), over several seeds, from the start to 3 km.
# Prints the table; fails if the start is emptier than DANGERS_START per 100 m, or if the dangers per second
# do not grow by GROWTH along the run.
#   godot --headless --path . -s tests/density_086.gd

const SEEDS := [3, 11, 27, 41, 58, 77, 90, 123, 5, 13, 29, 43, 61, 79, 97, 131]   # (23/12: 16, 8 varied too much)
const UPTO := 3000.0                    # m
const SLICE := 500.0                    # m
const DANGERS_START := 4.0              # per 100 m, the first slice at least (warm-up included; 0.85: 2.3)
# The speed grows: what he feels is the dangers per second, which must grow along the run (by this much)
const GROWTH := 1.0                     # (19/12: 1.5 before the forest's sections filled the start)
const DANGERS_S := 0.7                  # ... and never fewer than this per second, wherever he is

func _init() -> void:
	Tune.load_file()
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	var slices := {}
	var secs := {}                               # the time spent in each slice
	var kinds := {}
	var room := {}
	Game.lay_log = []
	for s in SEEDS:
		seed(s)
		var r = Game.new_run({}, "endless", s)
		r.god = true
		r.view_w = 1280
		Game.launch(r)
		var inp = Game.Controls.new()
		var seen := {}
		var t := 0.0
		while r.dist < UPTO and t < 900.0:
			t += 1.0 / 30
			secs[floori(r.dist / SLICE)] = secs.get(floori(r.dist / SLICE), 0.0) + 1.0 / 30
			Game.update(r, 1.0 / 30, inp)
			r.events.clear()
			if r.fm != null and not seen.has(r.fm):  # a swarm: each of its waves is a danger
				seen[r.fm] = true
				var kf = floori(r.dist / SLICE)
				slices[kf] = slices.get(kf, 0) + r.fm.waves
			for o in r.obs:
				if not seen.has(o) and not o.own and o.x / Game.PPM < UPTO:
					seen[o] = true
					var k = floori(o.x / Game.PPM / SLICE)
					slices[k] = slices.get(k, 0) + 1
	for e in Game.lay_log:
		if e[0] / Game.PPM < UPTO:
			var k = floori(e[0] / Game.PPM / SLICE)
			var kk = e[1] + ("(" + e[4] + ")" if e.size() > 4 and e[4] != "" else "")
			kinds[kk] = kinds.get(kk, 0) + 1
			if not room.has(k):
				room[k] = [0, 0.0, 0.0]
			room[k][0] += 1
			room[k][1] += e[2]
			room[k][2] += e[3]
	var ks = kinds.keys()
	ks.sort_custom(func(a, b): return kinds[a] > kinds[b])
	print("motifs : ", ", ".join(ks.map(func(k): return "%s %d" % [k, kinds[k]])))
	for k in room:
		print("  tranche %d : %d motifs, longueur %.0f m, écart %.0f m en moyenne" % [k, room[k][0], room[k][1] / room[k][0] / Game.PPM, room[k][2] / room[k][0] / Game.PPM])
	var rates: Array = []
	var per_s: Array = []
	for k in range(int(UPTO / SLICE)):
		var per100 = float(slices.get(k, 0)) / SEEDS.size() / (SLICE / 100.0)
		rates.append(per100)
		var ps = float(slices.get(k, 0)) / maxf(0.001, secs.get(k, 0.0))
		per_s.append(ps)
		print("%4d-%4d m : %.1f dangers / 100 m, %.2f / s (un danger toutes les %.1f s)" % [k * SLICE, (k + 1) * SLICE, per100, ps, 1.0 / maxf(ps, 0.001)])
	var ok = rates[0] >= DANGERS_START and per_s[-1] > per_s[0] * GROWTH and per_s.min() >= DANGERS_S
	print("BILAN : ", "plein dès le départ, et de plus en plus" if ok else "ÉCHEC : trop vide, ou ne se remplit pas")
	quit(0 if ok else 1)
