extends Node2D
## (0.84) Bench of the lava floor's kit (his wishes of 05/12): every piece chained (start, flats, hole, slope up
## and down, end), the lava alive and slow (shaders/lava_floor.gdshader: blotches rising from below,
## lavafalls streaming down the hole), bubbles that swell and burst in drops, smoke and embers rising, and
## the silhouettes of the same theme in front. Not the game yet: the pieces are laid here by hand, at the
## game's scale (2.25 screen pixels an art pixel), to judge the kit before it is wired to the terrain.
##
##   Godot --path . res://scenes/lava_kit.tscn -- --speed=90 --from=0 --seconds=30
##   (with --write-movie and --fixed-fps 30 to film it)

const PIXEL := 2.25
const VW := 569.0
const VH := 320.0
const JOIN := 0                       # (the pieces end and start on the same strip: they abut, tools/prep_lava_kit.py)
const LOW := 215.0                    # a piece's top on the low ground
const RISE := 71.0                    # the slope's climb (its edges: 78 and 7)
# name, its top's offset from LOW
const ROW := [["debut", 0.0], ["plat-1", 0.0], ["trou", 0.0], ["plat-2", 0.0], ["montee", -53.0], ["plat-3", -71.0],
	["plat-1", -71.0], ["descente", -53.0], ["plat-2", 0.0], ["fin", 0.0]]
const FALLS := {"trou": [Vector2(0.407, 0.451), Vector2(0.578, 0.622)]}
const SMOKE := Color8(128, 114, 110)       # (lighter than the rock: dark smoke vanished on the dark backdrop)

var speed := 90.0
var cam_x := 0.0
var seconds := 0.0
var t := 0.0
var row_len := 0.0
var pieces: Array = []                # {x, y, img, tex}
var bubbles: Array = []
var drops: Array = []
var rings: Array = []                 # the burst's flash, a ring a few frames long
var puffs: Array = []
var embers: Array = []
var rng := RandomNumberGenerator.new()
var camera: Camera2D
var fx: Node2D
var back: Node2D
var front: Node2D
var fore := {}
var bg: Texture2D

func _ready() -> void:
	rng.seed = 84
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--speed="):
			speed = float(a.get_slice("=", 1))
		elif a.begins_with("--from="):
			cam_x = float(a.get_slice("=", 1))
		elif a.begins_with("--seconds="):
			seconds = float(a.get_slice("=", 1))
	var shader: Shader = load("res://shaders/lava_floor.gdshader")
	var bl = CanvasLayer.new()
	bl.layer = -1
	add_child(bl)
	back = Node2D.new()
	back.scale = Vector2(PIXEL, PIXEL)
	back.draw.connect(_draw_back)
	bl.add_child(back)
	bg = _warm(load("res://assets/img/dungeon-bg.png"))
	var abyss = Node2D.new()                                 # behind the floor: what the hole opens on
	abyss.draw.connect(func():
		var x0 = cam_x - 20
		var top = LOW + 40
		abyss.draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x0 + VW + 40, top), Vector2(x0 + VW + 40, top + 60), Vector2(x0, top + 60)]),
			PackedColorArray([Color(0.05, 0.02, 0.02, 0), Color(0.05, 0.02, 0.02, 0), Color(0.05, 0.02, 0.02, 1), Color(0.05, 0.02, 0.02, 1)]))
		abyss.draw_rect(Rect2(x0, top + 60, VW + 40, VH), Color(0.05, 0.02, 0.02)))
	add_child(abyss)
	self.set_meta("abyss", abyss)
	var x := 0.0
	for r in ROW:
		var tex: Texture2D = load("res://assets/img/lava-kit-%s.png" % r[0])
		var s = Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2(x, LOW + r[1])
		var m = ShaderMaterial.new()
		m.shader = shader
		var f: Array = FALLS.get(r[0], [])
		if f.size() > 0:
			m.set_shader_parameter("fall_a", f[0])
			m.set_shader_parameter("fall_b", f[1])
		s.material = m
		add_child(s)
		pieces.append({"x": x, "y": LOW + r[1], "img": tex.get_image(), "name": r[0]})
		x += tex.get_width() - JOIN
	row_len = x
	# a second row after the first, so the scroll never runs out (the start follows the end: both cool)
	for p in pieces.duplicate():
		var s2 = Sprite2D.new()
		s2.texture = ImageTexture.create_from_image(p["img"])
		s2.centered = false
		s2.position = Vector2(p["x"] + row_len, p["y"])
		var m2 = ShaderMaterial.new()
		m2.shader = shader
		var f2: Array = FALLS.get(p["name"], [])
		if f2.size() > 0:
			m2.set_shader_parameter("fall_a", f2[0])
			m2.set_shader_parameter("fall_b", f2[1])
		s2.material = m2
		add_child(s2)
	fx = Node2D.new()
	fx.draw.connect(_draw_fx)
	add_child(fx)
	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.zoom = Vector2(PIXEL, PIXEL)
	add_child(camera)
	var fl = CanvasLayer.new()
	fl.layer = 2
	add_child(fl)
	front = Node2D.new()
	front.scale = Vector2(PIXEL, PIXEL)
	front.draw.connect(_draw_front)
	fl.add_child(front)
	for k in ["low-far", "low-near", "high-far", "high-near"]:
		fore[k] = load("res://assets/img/lava-fore-%s.png" % k)

## The dungeon's backdrop, warmed (the lava has none of its own yet), as in tools/mock_lava_floor.py.
func _warm(tex: Texture2D) -> Texture2D:
	var im: Image = tex.get_image()
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var c = im.get_pixel(x, y)
			im.set_pixel(x, y, Color(minf(1.0, c.r * 1.25 + 0.07), c.g * 0.72, c.b * 0.55, c.a))
	return ImageTexture.create_from_image(im)

func _process(dt: float) -> void:
	t += dt
	cam_x += speed * dt
	if seconds > 0 and t >= seconds:
		get_tree().quit()
		return
	camera.position = Vector2(roundf(cam_x), 0)
	_spawn(dt)
	_age(dt)
	fx.queue_redraw()
	get_meta("abyss").queue_redraw()
	back.queue_redraw()
	front.queue_redraw()

## Where the lava's surface is at world x (-1: no lava there: the cool crust, the hole), from the pieces' own pixels.
func lava_top(wx: float) -> float:
	var x = fposmod(wx, row_len)
	for i in range(pieces.size() - 1, -1, -1):
		var p = pieces[i]
		var u = int(x - p["x"])
		var im: Image = p["img"]
		if u < JOIN or u >= im.get_width():
			continue
		for v in im.get_height() - 4:
			var c = im.get_pixel(u, v)
			if c.a > 0.5:
				var below = im.get_pixel(u, v + 3)
				if below.r - below.b > 0.3 and below.r > 0.6:
					return p["y"] + v
				return -1.0
		return -1.0
	return -1.0

func _spawn(dt: float) -> void:
	var x0 = cam_x
	if rng.randf() < dt * 3.2:                              # bubbles: swell, then burst
		var x = x0 + rng.randf() * VW
		var y = lava_top(x)
		if y > 0:
			bubbles.append({"x": roundf(x), "y": y + 1, "t": 0.0, "life": rng.randf_range(1.0, 2.0), "r": rng.randf_range(4.0, 7.5)})
	if rng.randf() < dt * 3.0:                              # smoke rising off the lava
		var x = x0 + rng.randf() * VW
		var y = lava_top(x)
		if y > 0:
			_puff(x, y - 2, rng.randf_range(0.7, 1.0))
	if rng.randf() < dt * 6.0:                              # embers
		var x = x0 + rng.randf() * VW
		var y = lava_top(x)
		if y > 0:
			embers.append({"x": x, "y": y - 1, "vx": rng.randf_range(-6, 6), "vy": rng.randf_range(-26, -14), "t": 0.0, "life": rng.randf_range(1.2, 2.6)})

func _puff(x: float, y: float, k: float) -> void:
	puffs.append({"x": x, "y": y, "t": 0.0, "life": rng.randf_range(2.8, 4.4) * k, "r0": rng.randf_range(1.5, 3.0), "r1": rng.randf_range(6.0, 10.0) * k, "drift": rng.randf_range(-4.0, 4.0), "ph": rng.randf() * TAU})

func _age(dt: float) -> void:
	for b in bubbles:
		b["t"] += dt
		if b["t"] >= b["life"]:
			for i in 5 + rng.randi() % 4:                        # the burst: drops thrown up, falling back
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

## A disc of whole pixels, so it stays pixel art at any size.
func disc(c: CanvasItem, cx: float, cy: float, r: float, col: Color, upper := false) -> void:
	var ri = int(ceil(r))
	var x0 = roundf(cx)
	var y0 = roundf(cy)
	for dy in range(-ri, (1 if upper else ri + 1)):
		var half = floorf(sqrt(maxf(0.0, r * r - dy * dy)))
		if half <= 0 and dy != 0:
			continue
		c.draw_rect(Rect2(x0 - half, y0 + dy, half * 2 + 1, 1), col)

func _draw_fx() -> void:
	for p in puffs:                                          # smoke behind the drops
		var k = p["t"] / p["life"]
		var a = 0.5 * (1.0 - k) * minf(1.0, p["t"] * 3.0)
		var r = lerpf(p["r0"], p["r1"], sqrt(k))
		var col = Color(SMOKE, a)
		disc(fx, p["x"], p["y"], r, col)                     # a cluster of three, never a plain round
		disc(fx, p["x"] - r * 0.7, p["y"] + r * 0.35, r * 0.65, col)
		disc(fx, p["x"] + r * 0.6, p["y"] - r * 0.4, r * 0.55, col)
	for b in bubbles:                                        # a dome rising out of the lava, its skin brighter
		var k = b["t"] / b["life"]
		var r = lerpf(1.0, b["r"], k)
		disc(fx, b["x"], b["y"], r + 1, Color8(58, 14, 8), true)          # a dark crust skin: it reads on the lava
		disc(fx, b["x"], b["y"], r, Color8(236, 104, 26), true)
		disc(fx, b["x"], b["y"] + 1, r - 1.5, Color8(255, 168, 52), true)
		disc(fx, b["x"] - r * 0.35, b["y"] - r * 0.55, maxf(0.6, r * 0.3), Color8(255, 246, 190), true)
	for r in rings:                                          # the burst: a bright ring opening
		var rr = r["r"] + 1.0 + r["t"] * 30.0
		var ring = Color8(255, 236, 150, int(255 * (1.0 - r["t"] / 0.16)))
		for i in 16:
			var a = i * TAU / 16.0
			fx.draw_rect(Rect2(roundf(r["x"] + cos(a) * rr), roundf(r["y"] + sin(a) * rr * 0.7), 1, 1), ring)
	for d in drops:
		var col = Color8(255, 214, 90) if d["t"] < d["life"] * 0.5 else Color8(236, 108, 28)
		var s = 2.0 if d["big"] else 1.0
		fx.draw_rect(Rect2(roundf(d["x"]), roundf(d["y"]), s, s), col)
	for e in embers:
		var k = e["t"] / e["life"]
		var col = Color8(255, 200, 80).lerp(Color8(200, 50, 20), k)
		col.a = 1.0 - k * k
		fx.draw_rect(Rect2(roundf(e["x"]), roundf(e["y"]), 1, 1), col)

func _draw_back() -> void:
	var w = bg.get_width()
	var off = -fposmod(cam_x * 0.3, w)
	var x = off
	while x < VW:
		back.draw_texture_rect(bg, Rect2(roundf(x), 0, w, VH), false)
		x += w

func _draw_front() -> void:
	for k in ["high-far", "high-near", "low-far", "low-near"]:
		var tex: Texture2D = fore[k]
		var f = 1.15 if k.ends_with("far") else 1.4
		var y = 0.0 if k.begins_with("high") else VH - tex.get_height()
		var x = -fposmod(cam_x * f, tex.get_width())
		while x < VW:
			front.draw_texture(tex, Vector2(roundf(x), y))
			x += tex.get_width()
