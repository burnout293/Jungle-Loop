class_name LavaFx
extends RefCounted
## (0.84) What lives over the lava floor (his wish of 05/12: « bulles de lave qui explosent, fumée »): bubbles
## that swell out of the surface and burst (a bright ring, drops thrown up and falling back, a puff of smoke),
## smoke rising off the lava, embers. Shared by the game (render.gd, when the floor is the lava's) and the kit's
## bench (lava_kit.gd).
##
## Everything is kept in world art pixels (x: the run's, y: the screen's); `top` gives the lava's surface at a
## world x (-1: no lava there). step() ages it and spawns over the `width` seen from `x0`; draw() draws it
## `cam` art pixels to the left.

const SMOKE := Color8(128, 114, 110)       # (lighter than the rock: dark smoke vanished on the dark backdrop)

var bubbles: Array = []
var drops: Array = []
var rings: Array = []                      # the burst's flash, a ring a few frames long
var puffs: Array = []
var embers: Array = []
var rng := RandomNumberGenerator.new()

func _init(seed_: int = 84) -> void:
	rng.seed = seed_

func clear() -> void:
	for a in [bubbles, drops, rings, puffs, embers]:
		a.clear()

func step(dt: float, x0: float, width: float, top: Callable) -> void:
	var k = width / 569.0                                   # (the rates are for a whole screen's width)
	if rng.randf() < dt * 3.2 * k:                          # bubbles: swell, then burst
		var x = x0 + rng.randf() * width
		var y: float = top.call(x)
		if y > 0:
			bubbles.append({"x": roundf(x), "y": y + 1, "t": 0.0, "life": rng.randf_range(1.0, 2.0), "r": rng.randf_range(4.0, 7.5)})
	if rng.randf() < dt * 3.0 * k:                          # smoke rising off the lava
		var x = x0 + rng.randf() * width
		var y: float = top.call(x)
		if y > 0:
			_puff(x, y - 2, rng.randf_range(0.7, 1.0))
	if rng.randf() < dt * 6.0 * k:                          # embers
		var x = x0 + rng.randf() * width
		var y: float = top.call(x)
		if y > 0:
			embers.append({"x": x, "y": y - 1, "vx": rng.randf_range(-6, 6), "vy": rng.randf_range(-26, -14), "t": 0.0, "life": rng.randf_range(1.2, 2.6)})
	for b in bubbles:
		b["t"] += dt
		if b["t"] >= b["life"]:
			for i in 5 + rng.randi() % 4:                    # the burst: drops thrown up, falling back
				drops.append({"x": b["x"], "y": b["y"] - b["r"], "vx": rng.randf_range(-28, 28), "vy": rng.randf_range(-62, -28), "t": 0.0, "life": rng.randf_range(0.45, 0.8), "big": rng.randf() < 0.35})
			_puff(b["x"], b["y"] - b["r"], 0.8)
			rings.append({"x": b["x"], "y": b["y"] - b["r"] * 0.5, "r": b["r"], "t": 0.0})
	bubbles = bubbles.filter(func(b): return b["t"] < b["life"])
	for d in drops:
		d["t"] += dt
		d["vy"] += 150.0 * dt
		d["x"] += d["vx"] * dt
		d["y"] += d["vy"] * dt
	drops = drops.filter(func(d): return d["t"] < d["life"])
	for r in rings:
		r["t"] += dt
	rings = rings.filter(func(r): return r["t"] < 0.16)
	for p in puffs:
		p["t"] += dt
		p["y"] -= 9.0 * dt
		p["x"] += (p["drift"] + sin(p["t"] * 1.3 + p["ph"]) * 3.0) * dt
	puffs = puffs.filter(func(p): return p["t"] < p["life"])
	for e in embers:
		e["t"] += dt
		e["x"] += (e["vx"] + sin(e["t"] * 3.0 + e["vy"]) * 5.0) * dt
		e["y"] += e["vy"] * dt
	embers = embers.filter(func(e): return e["t"] < e["life"])
	var far = x0 - 80                                       # (what scrolled off to the left is forgotten)
	puffs = puffs.filter(func(p): return p["x"] > far)
	embers = embers.filter(func(e): return e["x"] > far)

func _puff(x: float, y: float, k: float) -> void:
	puffs.append({"x": x, "y": y, "t": 0.0, "life": rng.randf_range(2.8, 4.4) * k, "r0": rng.randf_range(1.5, 3.0), "r1": rng.randf_range(6.0, 10.0) * k, "drift": rng.randf_range(-4.0, 4.0), "ph": rng.randf() * TAU})

## A disc of whole pixels, so it stays pixel art at any size (`upper`: its top half only, a dome).
static func disc(c: CanvasItem, cx: float, cy: float, r: float, col: Color, upper := false) -> void:
	var ri = int(ceil(r))
	var x0 = roundf(cx)
	var y0 = roundf(cy)
	for dy in range(-ri, (1 if upper else ri + 1)):
		var half = floorf(sqrt(maxf(0.0, r * r - dy * dy)))
		if half <= 0 and dy != 0:
			continue
		c.draw_rect(Rect2(x0 - half, y0 + dy, half * 2 + 1, 1), col)

func draw(c: CanvasItem, cam: float = 0.0) -> void:
	for p in puffs:                                          # smoke behind the drops
		var k = p["t"] / p["life"]
		var a = 0.5 * (1.0 - k) * minf(1.0, p["t"] * 3.0)
		var r = lerpf(p["r0"], p["r1"], sqrt(k))
		var col = Color(SMOKE, a)
		var x = p["x"] - cam
		disc(c, x, p["y"], r, col)                           # a cluster of three, never a plain round
		disc(c, x - r * 0.7, p["y"] + r * 0.35, r * 0.65, col)
		disc(c, x + r * 0.6, p["y"] - r * 0.4, r * 0.55, col)
	for b in bubbles:                                        # a dome rising out of the lava, its skin brighter
		var k = b["t"] / b["life"]
		var r = lerpf(1.0, b["r"], k)
		var x = b["x"] - cam
		disc(c, x, b["y"], r + 1, Color8(58, 14, 8), true)   # a dark crust skin: it reads on the lava
		disc(c, x, b["y"], r, Color8(236, 104, 26), true)
		disc(c, x, b["y"] + 1, r - 1.5, Color8(255, 168, 52), true)
		disc(c, x - r * 0.35, b["y"] - r * 0.55, maxf(0.6, r * 0.3), Color8(255, 246, 190), true)
	for r in rings:                                          # the burst: a bright ring opening
		var rr = r["r"] + 1.0 + r["t"] * 30.0
		var ring = Color8(255, 236, 150, int(255 * (1.0 - r["t"] / 0.16)))
		for i in 16:
			var a = i * TAU / 16.0
			c.draw_rect(Rect2(roundf(r["x"] - cam + cos(a) * rr), roundf(r["y"] + sin(a) * rr * 0.7), 1, 1), ring)
	for d in drops:
		var col = Color8(255, 214, 90) if d["t"] < d["life"] * 0.5 else Color8(236, 108, 28)
		var s = 2.0 if d["big"] else 1.0
		c.draw_rect(Rect2(roundf(d["x"] - cam), roundf(d["y"]), s, s), col)
	for e in embers:
		var k = e["t"] / e["life"]
		var col = Color8(255, 200, 80).lerp(Color8(200, 50, 20), k)
		col.a = 1.0 - k * k
		c.draw_rect(Rect2(roundf(e["x"] - cam), roundf(e["y"]), 1, 1), col)
