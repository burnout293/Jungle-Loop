class_name Render
extends Node2D
## Everything drawn during a run (and the frozen temple behind the menus), from the pictures made by
## Art (the drawing half of js/render.js). Every coordinate here is in art pixels: logical units from
## game.gd divided by PIXEL. The node is scaled so that the 320 art pixels of the play area fill the
## 720 of the screen; positions are kept to 1/q of an art pixel, as the web version's canvas did.
##
## Four layers, drawn in this order: the world behind the hero, the hero (smoothed, his pieces are
## drawn four times finer), what passes in front of him, and the full-screen tints (never shaken).

const PIXEL := Game.PIXEL
const SIZE := Game.SIZE                 # 0.49: the hero, the dangers, the coins, the things picked up: 15 % bigger
const VH := 320.0                      # play area height, in art pixels
const GN := 280.0                      # floor line where the path is at its starting level
const HOME_LIFT := 30.0                # (0.68) on the whole temple (the home screen, the start) the world is drawn this
                                       # much higher: its floor just over JOUER and the corner panels; it comes down
                                       # as the camera slides to the doorway
const TEMPLE_X := -185.0               # temple's left edge, at camera 0 (its doorway's middle at x 48, as before)
const DOOR_X := 35.0                   # and its doorway (0.52: the corridor's open end is x 220 to 250 of its pictures)
const TEMPLE_FLOOR := 218.0            # the row of the temple's pictures that stands on the floor line
const PORCH_CUT := 4.0                 # (0.75) the porch (in front of the floor) drawn down to this many rows over that
                                       # line: below, it covered the grass's top (« l'entrée passe par-dessus le sol »)
# The temple is three pictures of the same size lying on each other (tools/split_temple.py; 0.52: seen from
# the side): "temple" behind the floor (the pyramid, the inside of the corridor's open end), "temple-mid" on it
# (the boulders blocking that end, gone once blown out), "temple-front" in front of Pépito (the corridor's near
# wall and the right pillar of its open end, which he runs behind). At the start the camera stands on the
# temple and slides to the doorway while it rumbles (Game.TEMPLE_PAN).
const PROP_CELL := Game.PROP_CELL / Game.PIXEL
const EARTH := 24.0
const SHROOM_GLOW := 0.3
const JUMP_CUE := 0.3                   # (0.56) seconds before a city laser that would catch him standing: « SAUTE ! »                # (0.56) how much a brushed mushroom lights up, of what it did before
const CLIFF_FACE := 24                  # (0.54) cliff.png: its rock face this far from its left side, its floor line
const CLIFF_TOP_ROW := 28               # on this row (tools: assets/src/falaise)
const CLIFF_A_ROW := 14                 # (0.72) cliff-a.png (« falaise A », 8 pictures): its moss's top on this row,
const CLIFF_A_LIP := 79                 # its edge (where the floor ends) on this column
const SLICE := 4
const LOG_CUT := 12
const LOG_ROOF := 30.0
const LOG_FLOOR := 68.0 - 12.0
const LOG_WINDOW := 54.0
const LOG_RIB := 20.0
const VINE_CELL := 110.0
const VORACE_SINK := 4.0
const HI_K := 4.0
const SMASH := [-1, 1, 3, 1, -1]           # in each scenery, the prop that is now the one to smash (never mere scenery)
const SWAYING := [Game.PROP_FERN, Game.PROP_FLOWER]
const INK := Color("#1a1024")
const CULL := 300.0                    # (0.73) drawn until this far off the left edge (art pixels): nothing visible is skipped
const RED := Color("#ff3b4e")
# Each role of danger looks different in each scenery (jungle, heights, city, dungeon). 0.53, the heights
# (PixelLab): the pygmies' bamboo rockets and the diving toucans, the pygmies on leaf gliders, the hornets.
const ROLE := {
	"spiky": ["spiky", "thornball", "spikebot", "beartrap", "spiky"],
	"dart": ["fly", "rocket", "missile", "arrow", "fly"],          # (0.72) the heights: the bamboo rocket again (its pygmy
	"hover": ["spider", "sky-lily", "drone", "bat", "spider"],         # on his glider fires it), little flying lily pads (the
	                                                         # mobile ones red: sky-lily-am), a swarm of toucans
	"swarm": ["mosquito", "sky-toucan", "drone-big", "wisp", "mosquito"],
}
const DIGITS := {1: "010110010010111", 2: "111001111100111", 3: "111001111001111"}
# Dangers drawn lower than their picture's foot: the dungeon's trap trails its chain below its jaws.
const SINK := {"beartrap": 4}

class Layer extends Node2D:
	var paint: Callable
	func _draw() -> void:
		var t0 = Time.get_ticks_usec()
		paint.call(self)
		var spent = Time.get_ticks_usec() - t0
		Render.draw_us += spent
		Render.layer_us[name] = Render.layer_us.get(name, 0) + spent

## Time spent in the drawing code (microseconds, summed since the last read): the FPS corner shows it.
static var draw_us := 0
static var layer_us := {}                # the same, layer by layer (the bench prints it)

## A picture drawn once by the same code that draws on screen: its draw_rect calls land in an Image
## (cables and chains, which are drawn pixel by pixel: hundreds of rectangles each, every frame, otherwise).
class Baker extends RefCounted:
	var im: Image
	var off := Vector2.ZERO
	func draw_rect(r: Rect2, col: Color, _filled: bool = true, _width: float = -1.0, _aa: bool = false) -> void:
		var ri = Rect2i(Vector2i(roundi(r.position.x + off.x), roundi(r.position.y + off.y)), Vector2i(roundi(r.size.x), roundi(r.size.y)))
		ri = ri.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
		if ri.size.x > 0 and ri.size.y > 0:
			im.fill_rect(ri, col)

## What the hero is drawn through: its children only show inside `rect` (he is hidden in the doorway).
class Clip extends Node2D:
	var rect := Rect2(-400, -400, 1400, 1200)
	func _draw() -> void:
		draw_rect(rect, Color.WHITE)

const STORM_FPS := 8.0                   # (0.81) the Oiseau Tempête's flap: 8 pictures a second (one flap a second)
var eagle_k := 1.0                     # (0.80) the boss of level 2 drawn this much bigger (a try: bench --storm=)
var run: Game.Run = null
var view_w := 569.0
var acts_w := 0.0               # (19/12) what the HUD's buttons cover at the bottom right: no warning behind them
var t := 0.0
var q := 4.0                           # drawing steps per art pixel
var shift := false                     # « Signalements décalés »: the fonceurs' warnings stand further in
## (11/12) Réglages → Secousses: how hard the screen shakes (1 full, 0 never) and how bright its flashes are
## (never quite 0: a blow must still be seen). Static, for the Trésor's urns too.
static var shake_k := 1.0
static var flash_k := 1.0
static var held := false                # (0.89) the world held (the pause, its 3, 2, 1): he is seen, no blinking
const PLANT_SINK := 22.0              # art pixels of him under the floor, stuck head first: his whole head
var show_dead := false                 # the photo of his fall: he is still drawn, the one frame it is taken
var hitbox := false                    # the debug menu's « Hitbox »: the boxes the rules test, over everything
var seat = null                        # where the hero sits on his mount this frame
var _ball_flip := false                # (0.87) the ball's turn under the Voûte: as it was drawn last, its sign, its offset
var _ball_sgn := 1.0
var _ball_off := 0.0
var baked := {}                        # the pictures made once by _bake, by name
var _ti := -1                          # where _floor_from is in the floor's outline
var dirt: Array = []
var dirt_t := 0.0
var back: Layer
var mate_layer: Layer                  # coop: the partner, recoloured (MATE_HUE), behind the hero
var ghost_layers: Array = []           # the race for four (0.48): the others, pale, each turned to his colour
var sign_font: Font = null             # the pixel typeface for the boards and the names over the ghosts
var hero_layer: Layer
var hero_clip: Clip
# (0.73) The Skins tab's preview: him alone, whole, on a plain backdrop (no scenery, no road, nothing in front);
# bare_tint: his colour as a ghost; bare_pygmies: the pygmies running instead of him.
var bare := false
var bare_tint := Color.WHITE
var bare_pygmies := false
var bare_mount := ""                   # (0.79) Skins: a mount alone, at rest
var pif_only := false                  # (0.79) Skins: P.I.F. alone, its moves one after the other
var zoom := 1.0
var front: Layer
var over: Layer

func _ready() -> void:
	back = _layer(_draw_back, false, self)
	var lm = ShaderMaterial.new()                    # (0.84) the lava floor's life; nothing else drawn there changes
	lm.shader = load("res://shaders/lava_layer.gdshader")
	back.material = lm
	hero_clip = Clip.new()
	hero_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(hero_clip)
	mate_layer = _layer(_draw_mate_layer, true, hero_clip)
	var hue = ShaderMaterial.new()
	hue.shader = Shader.new()
	hue.shader.code = MATE_SHADER
	mate_layer.material = hue
	for i in 3:
		var gl = _layer(_draw_ghost.bind(i), true, hero_clip)
		var gm = ShaderMaterial.new()
		gm.shader = hue.shader
		gl.material = gm
		gl.modulate = Color(1, 1, 1, 0.62)
		ghost_layers.append(gl)
	if ResourceLoader.exists("res://assets/fonts/Silkscreen-Regular.ttf"):
		sign_font = load("res://assets/fonts/Silkscreen-Regular.ttf")
		sign_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		sign_font.hinting = TextServer.HINTING_NONE
		sign_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	else:
		sign_font = ThemeDB.fallback_font
	hero_layer = _layer(_draw_hero_layer, true, hero_clip)
	front = _layer(_draw_front, false, self)
	over = _layer(_draw_over, false, self)

func _layer(fn: Callable, smooth: bool, parent: Node) -> Layer:
	var l = Layer.new()
	l.name = fn.get_method().trim_prefix("_draw_")
	l.paint = fn
	if smooth:
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(l)
	return l

## Called every frame with what to show. The node draws into a picture of q x q real pixels per art
## pixel (a SubViewport, sized by main.gd: the web version's canvas), fitted to the screen afterwards.
func show_run(r: Game.Run, time: float, q_: int) -> void:
	run = r
	t = time
	if hero_layer != null:
		hero_layer.modulate = bare_tint if bare else Color.WHITE
	q = q_
	scale = Vector2(q, q) * zoom                     # (0.73: the Skins preview, closer)
	Ambient.q = q
	var off = Vector2.ZERO
	if r.shake > 0 and shake_k > 0:
		off = Vector2(roundf((randf() - 0.5) * r.shake * 7 * shake_k), roundf((randf() - 0.5) * r.shake * 7 * shake_k))
	lift = roundf(HOME_LIFT * clampf(-r.cam / Game.TEMPLE_PAN, 0.0, 1.0))
	var fall_dy = roundf(float(r.skyfall.get("dy", 0.0))) if r.skyfall != null else 0.0   # (0.73) the long fall
	for l in [back, hero_clip, front]:
		l.position = off + Vector2(0, -lift + fall_dy)
	Art.set_rule_floor("lave" if r.lvl("lavaFloor") > 0 else "")   # (0.84) the Sol de lave: its floor, for its run only
	if Art.lava_on():
		back.material.set_shader_parameter("cam", r.cam / PIXEL)
	seat = _seat()
	# he steps out of the doorway: hidden while still inside
	var in_temple = TEMPLE_X - r.cam / PIXEL > -_w("temple")
	var rect = Rect2(DOOR_X - r.cam / PIXEL, -400, view_w + 400, 1200) if in_temple and r.cam <= 0 and not r.out else Rect2(-400, -400, view_w + 800, 1200)
	if planted():                                    # head first in the ground: what is under the floor is not seen
		rect = Rect2(-400, -400, view_w + 800, 400 + n(Game.floor_at(r, r.cam + r.sx)) + 1)
	if fall_dy > 0:                                  # (0.73) the long fall: him high above the forest, still seen
		rect = Rect2(rect.position.x, rect.position.y - fall_dy, rect.size.x, rect.size.y + fall_dy)
	if rect != hero_clip.rect:
		hero_clip.rect = rect
		hero_clip.queue_redraw()
	for l in [back, mate_layer, hero_layer, front, over]:
		l.queue_redraw()
	for i in ghost_layers.size():
		var gl: Layer = ghost_layers[i]
		gl.visible = i < r.rivals.size()
		if gl.visible:
			var gh = float(r.rivals[i].get("gh", -1.0))   # (0.58: the colour he chose, else his place's)
			gl.material.set_shader_parameter("hue", gh if gh >= 0.0 else Race.HUES[int(r.rivals[i].get("k", 1)) % Race.HUES.size()])
			gl.queue_redraw()

# ---------- small helpers ----------

## His last heart lost: head first in the ground, legs kicking (Game: Leap.planted).
func planted() -> bool:
	return run != null and run.leap != null and run.leap.planted

## Histoire: the temple's guards, masked warriors of leaves (PixelLab, 0.44). Where they are is the game's
## (Game._guards: out of the doorway after him, then at his heels; turned back, off to the left): here they are
## only drawn. Only to be looked at: nothing of theirs hurts.
const GUARDS := ["guard-spear", "guard-club"]
var spit_at = null                     # (draw_spit: where draw_hero puts him, tied under the spit)

## One guard (0 the spear, 1 the club, the chief), at 80 %, its feet at (x, foot), raised by `lift`.
func guard_at(c: CanvasItem, i: int, x: float, foot: float, flip: bool, frame: int, lift: float = 0.0) -> void:
	var im: Texture2D = Art.tex.get(GUARDS[i])
	if im == null:
		return
	var fw = im.get_width() / 8.0
	var dw = fw * 0.8
	var dh = im.get_height() * 0.8
	c.draw_texture_rect_region(im, Rect2(snap(x - dw / 2), snap(foot - dh + 3 - lift), -dw if flip else dw, dh), Rect2((frame % 8) * fw, 0, fw, im.get_height()), Color(0.92, 0.92, 0.96))

func draw_guards(c: CanvasItem) -> void:
	if run.guards.is_empty() or run.boss != null or run.caught != null:
		return
	for i in run.guards.size():
		var g = run.guards[i]
		if not g.on or g.get("gone", false):
			continue
		var x = sx(g.x)
		if g.get("glide", false):                    # (0.54) after him on their leaf gliders, off the cliff
			var gl: Texture2D = Art.tex.get("glider")
			if gl != null and x > -80 and x < view_w + 80:
				var gy = snap(n(g.y) + sin(t * 3 + i) * 1.5)
				var rot = float(g.get("rot", 0.0))
				if g.has("flee"):                        # (0.82) fleeing the eagle: tilted, shaking, a « ! » over him
					rot += sin(t * 40 + i) * 0.08
					if float(g.ft) < 1.2:
						label(c, "!", x - 2, gy - gl.get_height() / 2.0 - 14 - 2 * pow(sin(t * 18 + i), 2), Color("#ffd35c"), false, true, 16)
				c.draw_set_transform_matrix(Transform2D(rot, Vector2(snap(x), gy)))
				c.draw_texture_rect(gl, Rect2(gl.get_width() / 2.0, -gl.get_height() / 2.0, -gl.get_width(), gl.get_height()), false)   # (facing his way)
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		if run.out == 2 and g.v > 0:
			x += 5 * sin(t * 1.6 + i * 2.2)          # (at his heels, never quite in step)
		if x < -60 or x > view_w + 60:
			continue
		var foot = floor_px(x)
		shadow(c, x, foot - 1, 16)
		guard_at(c, i, x, foot, g.v < 0, floori(t * 13 + i * 3))

## (0.66) The temple's little scenes (Run.home_scene), on the home screen and as a Run illimitée starts. In world
## pixels from the doorway; times from when this run was first drawn (hs_t0) and the doorway blown (hs_blast).
## 0: two pygmies at a campfire, a chicken on the spit; the blast throws the fire off screen and them to the
## right, where he finds them later, heads in the ground. 1: pygmies sitting on the temple's ledges, who jump
## at the blast. 2: a pygmy chased by the rhino across the screen, now and then; once, tossed out of sight,
## he lands head first before the doorway; the rhino comes up, stops, snorts, and goes back the way it came.
var lift := 0.0                                  # (0.68) HOME_LIFT now (art pixels)
var hs_run = null
var hs_t0 := 0.0
var hs_blast := -1.0
var hs_cam0 := 0.0                     # (0.70) where the camera was as the scene began: it stays put in the world

func draw_home_scene(c: CanvasItem) -> void:
	if run.home_scene < 0:
		return
	if hs_run != run:
		# (0.83) Jouer from the home screen: its scene goes on as it was (it began again from the start: the rhino
		# and its pygmy vanished all at once). The home's scene never blows up; a run's that did, starts afresh.
		var goes_on = hs_run != null and hs_run.home_scene == run.home_scene and not hs_run.exploded and not run.exploded
		hs_run = run
		hs_blast = -1.0
		if not goes_on:
			hs_t0 = t
			hs_cam0 = run.cam / PIXEL
	if run.exploded and hs_blast < 0:
		hs_blast = t
	var cam = run.cam / PIXEL
	var bt = t - hs_blast if hs_blast >= 0 else -1.0
	var lt = t - hs_t0
	match run.home_scene:
		0:
			_scene_fire(c, cam, bt)
		1:
			_scene_ledges(c, cam, bt)
		2:
			_scene_chase(c, cam, lt)

func _scene_fire(c: CanvasItem, cam: float, bt: float) -> void:
	var fire: Texture2D = Art.tex.get("campfire")
	var fx = DOOR_X + 95.0 - cam
	var foot = floor_px(fx)
	if bt < 0:
		if fire != null:
			glow(c, fx, foot - 14, 34 + sin(t * 9) * 3, Color(1, 0.6, 0.2, 0.35))
			blit(c, fire, snap(fx - fire.get_width() / 2.0), foot - fire.get_height() + 2)
		if not _pyg(c, pyg_act(0), fx - 36, foot, false):      # (0.73) their own pictures; 0.79: what each one does
			guard_at(c, 0, fx - 34, foot, false, 0, absf(sin(t * 2.0)) * 1.5)   # changes every few seconds
		if not _pyg(c, pyg_act(1, 3.5), fx + 38, foot, true, 3.0):
			guard_at(c, 1, fx + 36, foot, true, 0, absf(sin(t * 2.0 + 1.3)) * 1.5)
		return
	if fire != null and bt < 2.0:                    # thrown off, spinning, out of sight
		var x = fx + 260 * bt
		var y = foot - fire.get_height() - (320 * bt - 260 * bt * bt)
		c.draw_set_transform(Vector2(x, y), bt * 7.0, Vector2.ONE)
		blit(c, fire, -fire.get_width() / 2.0, -fire.get_height() / 2.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 2:                                      # catapulted to the right, then planted, heads in the ground
		var land = DOOR_X + 460.0 + i * 80.0 - cam
		var fly = 1.1
		if bt < fly:
			var k = bt / fly
			var x0 = fx + (-34.0 if i == 0 else 36.0)
			var x = lerpf(x0, land, k)
			var y = floor_px(x) - 300 * sin(PI * k) - 20
			c.draw_set_transform(Vector2(x, y), bt * 11.0 + i, Vector2.ONE)
			guard_at(c, i, 0, 20, i == 1, 3)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			_planted(c, i, land, bt - fly)

func _scene_ledges(c: CanvasItem, cam: float, bt: float) -> void:
	var temple: Texture2D = Art.tex.get("temple")
	if temple == null:
		return
	var tx = snap(TEMPLE_X - cam)
	var ty = GN - TEMPLE_FLOOR
	for spot in [[86.0, 89.0, 0, false], [140.0, 128.0, 1, true], [44.0, 128.0, 1, false]]:
		var lift = 0.0
		if bt >= 0 and bt < 0.6:                     # the blast: a jump of fright, then a shiver
			lift = 34 * sin(PI * bt / 0.6)
		var shake = 1.5 * sin(t * 40) if bt >= 0.6 and bt < 1.6 else 0.0
		var x = tx + spot[0] + shake
		var foot = ty + spot[1]
		if bt >= 0 and bt < 2.4 and spot[2] == 0 and _pyg(c, "fear", x, foot, spot[3], 0.0, lift):
			continue                                 # (0.73) afraid: arms up, trembling
		if bt < 0 or bt >= 2.4:                      # sitting on the ledge: eating, laughing
			if _pyg(c, pyg_act(spot[2], spot[0] * 0.1), x, foot + 2, spot[3], spot[0] * 0.1):
				continue
		guard_at(c, spot[2], x, foot, spot[3], 0, lift + absf(sin(t * 1.5 + spot[0])) * 0.8)

## (0.70) The rhino after a pygmy, laid in the world (it stays behind as the run starts, and no pass begins once
## the temple has blown). Twice or three times across the screen, the rhino at his heels; then from the left: it
## catches him in the middle and tosses him in an arc we see whole, spinning, head first into the ground ahead;
## the rhino skids to a stop, walks up to him, snorts at him (its head lowered, puffs, a hoof stamping, a shake)
## and goes back the way it came, slowly.
const CHASE_CROSS := 2.6         # (seconds) a pass across the screen
const CHASE_BOOST := 2.4          # (0.83) the run begun as they cross to the right: this much faster, off the screen

func _scene_chase(c: CanvasItem, cam: float, lt: float) -> void:
	var period = 5.0
	var toss_n = 2 + (run.seed % 2)                   # the pass on which the rhino tosses him
	var n_ = floori(lt / period)
	var p = fmod(lt, period)
	var blast_at = hs_blast - hs_t0 if hs_blast >= 0 else INF
	var left = hs_cam0 - 60
	var right = hs_cam0 + view_w + 60
	if run.chase_fled:                               # (0.83) found again further on: head first in the ground
		_planted(c, 1, (Game.DOOR_X + Game.CHASE_PLANT_M * Game.PPM) / PIXEL - cam, lt)
		return
	var nb = floori(blast_at / period) if blast_at < INF else -1
	if nb >= 0 and nb < toss_n and nb % 2 == 0:
		# (0.83) the run begins on a pass to the right: on they go, faster, out by the right side of the screen
		# (already gone: found further on all the same)
		var v = (right - left) / CHASE_CROSS
		var b = blast_at - nb * period
		var q = lt - nb * period
		var px = left + v * minf(q, b) + v * CHASE_BOOST * maxf(0.0, q - b)
		if px - 110 - cam > view_w + 40:
			run.chase_fled = true                    # (Game lays the rhino's chance after the planted pygmy)
			return
		_scene_rhino(c, px - 110 - cam, 1, floori(t * 16), 0.0, -absf(sin(t * 16 * PI / 2)) * 1.5)
		if not _pyg(c, "flee", px - cam, floor_px(px - cam), false, 0.0, absf(sin(t * 18 * PI / 4)) * 2):
			guard_at(c, 1, px - cam, floor_px(px - cam), false, floori(t * 20), absf(sin(t * 20)) * 4)
		return
	if n_ * period > blast_at:
		return                                       # (nothing new once the run is under way)
	if n_ < toss_n:
		var dir = 1 if n_ % 2 == 0 else -1
		var k = p / CHASE_CROSS
		var px = left + (right - left) * k if dir > 0 else lerpf(right, left, k)
		# (0.83) across, the rhino at his heels; to the right, on until off the screen (the camera may have moved on)
		if p < CHASE_CROSS or (dir > 0 and px - 110 - cam < view_w + 40 and p < period - 0.2):
			_scene_rhino(c, px - dir * 110 - cam, dir, floori(t * 13), 0.0, -absf(sin(t * 13 * PI / 2)) * 1.5)
			if not _pyg(c, "flee", px - cam, floor_px(px - cam), dir < 0, 0.0, absf(sin(t * 14 * PI / 4)) * 2):
				guard_at(c, 1, px - cam, floor_px(px - cam), dir < 0, floori(t * 16), absf(sin(t * 16)) * 4)
		return
	var s_ = lt - toss_n * period
	var mid = hs_cam0 + view_w * 0.42
	var land = mid + 150.0
	if s_ < 1.0:                                     # in from the left, both running
		var k = s_ / 1.0
		var px = lerpf(left, mid, k)
		_scene_rhino(c, px - 105 - cam, 1, floori(t * 13), 0.0, -absf(sin(t * 13 * PI / 2)) * 1.5)
		if not _pyg(c, "flee", px - cam, floor_px(px - cam), false, 0.0, absf(sin(t * 14 * PI / 4)) * 2):
			guard_at(c, 1, px - cam, floor_px(px - cam), false, floori(t * 16), absf(sin(t * 16)) * 4)
		return
	var rhino_x = mid - 105.0
	var rhino_dir = 1
	var rhino_frame = 0
	var anim = "run"                                 # (0.72) its own pictures: run, snort, walk (PixelLab)
	var rot = 0.0
	var dy = 0.0
	var puffs = false
	if s_ < 2.1:                                     # the toss: a high arc, spinning, head first into the ground
		var k = (s_ - 1.0) / 1.1
		var x = lerpf(mid, land, k)
		var base = lerpf(floor_px(mid - cam), floor_px(land - cam), k)
		var y = base - 20 - 150 * 4 * k * (1 - k)
		c.draw_set_transform(Vector2(x - cam, y), k * TAU * 1.5, Vector2.ONE)
		if not _pyg(c, "fear", 0, 20, false):      # (0.73) thrown, arms up
			guard_at(c, 1, 0, 20, false, 3)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		var sk = clampf((s_ - 1.0) / 0.45, 0, 1)    # the rhino: its head thrown up, then skidding to a stop
		rhino_x = mid - 105 + 40 * sin(PI * 0.5 * sk)
		rot = -0.22 * sin(PI * sk)
		rhino_frame = floori(t * 13) if sk < 1 else 0
		if sk >= 1:
			anim = "snort"                           # (standing, its head still low)
		if sk < 1 and floori(t * 30) % 2 == 0:
			c.draw_circle(Vector2(rhino_x - cam - 30, floor_px(rhino_x - cam) - 4), 3 + randf() * 3, Color(0.85, 0.78, 0.62, 0.6))
	else:
		_planted(c, 1, land - cam, s_ - 2.1)
		var stop = land - 125.0
		var from = mid - 65.0
		if s_ < 3.0:                                 # it walks up to him, heavily
			var k = (s_ - 2.1) / 0.9
			rhino_x = lerpf(from, stop, k * k * (3 - 2 * k))
			anim = "walk"
			rhino_frame = floori(t * 9)
		elif s_ < 5.6:                               # it snorts at him: head down, puffs, a hoof scraping, then its
			var q = s_ - 3.0                         # teeth bared (its pictures, played once), a shake now and then
			anim = "snort"
			rhino_frame = mini(8, floori(q / 2.3 * 9))
			rhino_x = stop + (roundf(sin(q * 40)) if fmod(q, 0.9) < 0.2 else 0.0)
			puffs = rhino_frame < 6
			if rhino_frame >= 6 and fmod(q, 0.3) < 0.15:   # the hoof stamping: dust
				for i in 3:
					c.draw_circle(Vector2(stop - cam + 26 + i * 6, floor_px(stop - cam) - 2), 2.5 + randf() * 2.5, Color(0.8, 0.72, 0.55, 0.55))
		else:                                        # it turns round and goes back, slowly, grumbling
			rhino_dir = -1
			anim = "walk"
			rhino_x = stop - (s_ - 5.6) * 46.0
			rhino_frame = floori(t * 7)
			if fmod(s_ - 5.6, 1.6) < 0.25:           # a last puff over its shoulder
				puffs = true
	_scene_rhino(c, rhino_x - cam, rhino_dir, rhino_frame, rot, dy, anim)
	if puffs:                                        # the snort: puffs from its nostrils, in bursts
		var q = s_ - 3.0
		for k in 4:
			var u = fmod(q * 1.6 + k * 0.25, 1.0)
			if fmod(q, 0.8) > 0.55:
				continue
			c.draw_circle(Vector2(rhino_x - cam + rhino_dir * (40 + u * 30), floor_px(rhino_x - cam) - 22 - u * 12 + sin(u * 9) * 2), 2 + u * 6, Color(1, 1, 1, 0.5 * (1 - u)))

## (0.73) A pygmy of the home's scenes in his own pictures (scene-pyg-*: eat, laugh, fear, flee; 8 each), drawn as
## the guards are (0.8 of the picture), his feet at (x, foot), raised `lift`; false if the pictures are missing.
const PYG_FPS := {"eat": 7.0, "laugh": 10.0, "fear": 12.0, "flee": 14.0, "calumet": 5.0, "dort": 4.0, "aiguise": 8.0, "tambour": 10.0, "moustiques": 9.0}
## (0.79) What a pygmy at rest does, in turn (he laughed on and on: « c'est zarbi »): the red mask (0) eats, sleeps,
## sharpens his spear, swats mosquitoes; the wooden one (1) laughs, smokes the calumet, beats his drum.
const PYG_ACTS := [["eat", "dort", "aiguise", "moustiques"], ["laugh", "calumet", "tambour"]]
const PYG_TURN := 7.0                  # seconds on each

func pyg_act(who: int, ph: float = 0.0) -> String:
	var acts: Array = PYG_ACTS[who % 2]
	var name: String = acts[int((t + ph * 2.0) / PYG_TURN) % acts.size()]
	return name if Art.tex.has("scene-pyg-" + name) else acts[0]
func _pyg(c: CanvasItem, name: String, x: float, foot: float, flip: bool, ph: float = 0.0, lift: float = 0.0) -> bool:
	var im: Texture2D = Art.tex.get("scene-pyg-" + name)
	if im == null:
		return false
	var fw = im.get_width() / 8.0
	var dw = fw * 0.8
	var dh = im.get_height() * 0.8
	var fr = floori(t * float(PYG_FPS.get(name, 8.0)) + ph) % 8
	shadow(c, x, foot - 1, 16)
	c.draw_texture_rect_region(im, Rect2(snap(x - dw / 2), snap(foot - dh + 3 - lift), -dw if flip else dw, dh), Rect2(fr * fw, 0, fw, im.get_height()), Color(0.92, 0.92, 0.96))
	return true

## A pygmy planted head first in the ground: his legs in the air, kicking now and then.
func _planted(c: CanvasItem, i: int, x: float, since: float) -> void:
	var im: Texture2D = Art.tex.get(GUARDS[i % GUARDS.size()])
	if im == null or x < -60 or x > view_w + 60:
		return
	var foot = floor_px(x)
	var fw = im.get_width() / 8.0
	var dw = fw * 0.8
	var dh = im.get_height() * 0.8
	var kick = sin(since * 9.0) * 2.0 if fmod(since, 2.5) < 0.6 else 0.0
	c.draw_set_transform(Vector2(0, foot + 2), 0.0, Vector2(1, -1))   # upside down: the hips at the ground, the feet up
	c.draw_texture_rect_region(im, Rect2(snap(x - dw / 2 + kick), 0, dw, dh * 0.55), Rect2(0, im.get_height() * 0.45, fw, im.get_height() * 0.55), Color(0.92, 0.92, 0.96))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	rect(c, snap(x - 9), foot - 1, 18, 3, Color("#5a3d22"))

## (0.73) The Skins preview's backdrop: a dark stone tint, a warm light behind him, the shadow at his feet (his
## board going by, if any); the pygmies themselves when they are what is looked at.
func _draw_bare(c: CanvasItem) -> void:
	rect(c, 0, -8, view_w, VH + 16, Color("#121a24"))
	var hx = n(run.sx)
	var fy = n(Game.GROUND)
	glow(c, hx, fy - 40, 120, Color(1, 0.88, 0.47, 0.16))
	rect(c, 0, fy, view_w, VH + 8 - fy, Color("#0c1219"))
	rect(c, 0, fy, view_w, 1, Color("#2b3b2f"))
	if not run.signs.is_empty():
		_draw_signs(c)
	if bare_pygmies:                                 # (0.79) at their campfire, as on the home screen
		var fire: Texture2D = Art.tex.get("campfire")
		if fire != null:
			glow(c, hx, fy - 14, 34 + sin(t * 9) * 3, Color(1, 0.6, 0.2, 0.35))
			blit(c, fire, snap(hx - fire.get_width() / 2.0), fy - fire.get_height() + 2)
		if not _pyg(c, pyg_act(0), hx - 36, fy, false):
			guard_at(c, 0, hx - 34, fy, false, 0, absf(sin(t * 2.0)) * 1.5)
		if not _pyg(c, pyg_act(1, 3.5), hx + 38, fy, true, 3.0):
			guard_at(c, 1, hx + 36, fy, true, 0, absf(sin(t * 2.0 + 1.3)) * 1.5)
		return
	if bare_mount != "":                             # (0.79) the mount alone, at rest: breathing (the dragonfly hovers)
		var fly = bare_mount == "dragonfly"
		var M: Dictionary = Art.meta["mounts"].get(bare_mount, {})
		var frames = int(M.get("frames", 4))
		shadow(c, hx, fy - 1, 40)
		draw_mount(c, bare_mount, floori(t * 12) % frames if fly else 0, hx - 8, fy - (22.0 + 3 * sin(t * 2.2) if fly else 0.0), (sin(t * 2.4) * 0.8) if not fly else 0.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if pif_only:
		return
	if not run.dead and run.p.ball == null:
		var p = run.p
		var w = 62.0 if run.mount != null else maxf(8, 20 - (int(fy - n(p.y)) >> 3))
		shadow(c, hx - 2 + (8 if run.mount != null else 0), fy - 1, w)
	_mount(c)                                        # his mount, under him

## (0.72) The city's crates, three in a heap (laid out as in Art.decor's picture, city-crates): each one's cyan
## glyph glowing up and down in its own time, the top one rattling now and then (something in there wants out),
## and all three trembling as he comes up to them.
func _crate_heap(c: CanvasItem, dc, x: float, y: float) -> void:
	var one: Texture2D = Art.tex["city-crate-a"]
	var lit: Texture2D = Art.tex.get("city-crate-a-lit")
	var w = one.get_width()
	var h = one.get_height()
	var ahead = sx(dc.x + Game.DECOR_W / 2) - n(run.sx)
	var near = ahead > -20 and ahead < 120 and not run.dead
	var spots = [[0, h - 2], [w - 1, h - 2], [(w - 1) / 2 + 2, 0]]
	for i in 3:
		var jig = 0.0
		var up = 0.0
		var rattle = fmod(t * 0.8 + dc.x * 0.013 + i * 0.9, 3.1) < 0.3
		if (i == 2 and rattle) or near:
			jig = roundf(sin(t * 55 + i * 2) * 1.0)
			up = -1.0 if floori(t * 24 + i) % 3 == 0 else 0.0
		var cx = snap(x + spots[i][0] + jig)
		var cy = snap(y + spots[i][1] + up)
		blit(c, one, cx, cy)
		if lit != null:
			var a = pow(0.5 + 0.5 * sin(t * 2.4 + i * 2.1 + dc.x * 0.01), 2)
			glow(c, cx + w / 2.0, cy + h * 0.55, 10 + 4 * a, Color(90 / 255.0, 240 / 255.0, 236 / 255.0, 0.12 + 0.22 * a))
			blit(c, lit, cx, cy, false, Color(1, 1, 1, a))

## The rhino of the scenes (`dir` 1 right, -1 left); (0.70) tilted `rot` round its feet, raised `dy`. (0.72) Not
## the mount but its own rhino (« rhino B », serious and cross): `anim` run, snort (9 pictures, played once) or
## walk (scene-rhino-*, tools/make_anim.py); the mount's pictures if they are missing.
func _scene_rhino(c: CanvasItem, x: float, dir: int, frame: int, rot: float = 0.0, dy: float = 0.0, anim: String = "run") -> void:
	if x < -160 or x > view_w + 160:
		return
	var own: Texture2D = Art.tex.get("scene-rhino-" + anim)
	if own != null:
		var nf = 9 if anim == "snort" else 8
		var fw = own.get_width() / float(nf)
		var fl = floor_px(x)
		c.draw_set_transform(Vector2(x, fl + dy), rot * dir, Vector2(dir, 1))
		shadow(c, 0, 0, fw * 0.62)
		region(c, own, fw * (frame % nf), 0, fw, own.get_height(), -roundf(fw / 2), 1 - own.get_height(), fw, own.get_height())
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var M: Dictionary = Art.meta.get("mounts", {}).get("rhino", {})
	var fr = maxi(1, int(M.get("frames", 1)))
	var foot = floor_px(x)
	c.draw_set_transform(Vector2(x, foot + dy), rot * dir, Vector2(dir, 1))
	draw_mount(c, "rhino", frame % fr, 0, 0, 0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## (0.59) Histoire, the dungeon: the slimes hopping after him (squashed as they land, stretched as they leap).
func draw_slimes(c: CanvasItem) -> void:
	if run.slimes.is_empty() or run.caught != null:
		return
	var tex: Texture2D = Art.tex.get("slime")
	if tex == null:
		return
	for sl in run.slimes:
		var x = sx(float(sl.x))
		if x < -60 or x > view_w + 60:
			continue
		var hop = absf(sin(float(sl.ph)))
		var foot = floor_px(x)
		shadow(c, x, foot - 1, 14)
		_slime_at(c, tex, x, foot - hop * 16, 1.0 + 0.16 * (1 - hop) - 0.08 * hop, 1.0 - 0.16 * (1 - hop) + 0.1 * hop)

## One slime, its feet at (x, foot), squashed or stretched round them.
func _slime_at(c: CanvasItem, tex: Texture2D, x: float, foot: float, kx: float, ky: float, mod: Color = Color.WHITE) -> void:
	var w = tex.get_width() * 0.62 * kx
	var h = tex.get_height() * 0.62 * ky
	c.draw_texture_rect(tex, Rect2(snap(x - w / 2), snap(foot - h), snap(w), snap(h)), false, mod)

## (0.59) The slime's catch: it hops from behind onto him (knocked out, head first), then he is in it, kicking;
## his escape (main.gd) or, swallowed for good, it wobbles there, pleased.
func _draw_slime_catch(c: CanvasItem, k, hx: float, fy: float) -> void:
	var tex: Texture2D = Art.tex.get("slime")
	var full: Texture2D = Art.tex.get("slime-full")
	if k.phase == "hop":
		draw_hero(c, seat)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		if tex != null:
			var u = clampf(k.t / Game.SLIME_HOP, 0, 1)
			var x = lerpf(sx(float(k.gx0[0])), hx, u * u * (3 - 2 * u))
			_slime_at(c, tex, x, fy - sin(PI * u) * 40, 0.92, 1.12)
		return
	var pic = full if full != null else tex
	if pic == null:
		return
	var wob = sin(t * 9) * 0.06
	shadow(c, hx, fy - 1, 20)
	_slime_at(c, pic, hx, fy, 1.45 + wob, 1.45 - wob)

## Caught (Histoire, alone, Game._capture): they leap on him, a cloud of dust and blows, then off he goes tied
## under a spit, carried back to the temple. Drawn in his own layer, over everything of the road.
func draw_capture(c: CanvasItem) -> void:
	var k = run.caught
	if run.dead and not show_dead:
		return
	var hx = n(run.sx)
	var fy = floor_px(hx)
	if k.get("by", "") == "slime":                   # (0.59) a slime hops on him and swallows him
		_draw_slime_catch(c, k, hx, fy)
		return
	if k.t < 0:                                      # 0.47: from far behind, they run in
		draw_hero(c, seat)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		var u = clampf(1.0 + k.t / Game.CATCH_COME, 0, 1)
		for i in [1, 0]:
			var x = lerpf(sx(k.gx0[i]), sx(k.gx[i]), u)
			shadow(c, x, floor_px(x) - 1, 16)
			guard_at(c, i, x, floor_px(x), false, floori(t * 16 + i * 3))
	elif k.t < Game.CATCH_LEAP:                      # his legs kicking, they come and leap on him
		draw_hero(c, seat)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in [1, 0]:
			var u = clampf((k.t - 0.08 * i) / (Game.CATCH_LEAP - 0.08), 0, 1)
			var x0 = sx(k.gx[i]) if i < k.gx.size() else hx - 60
			var x = lerpf(x0, hx - 8 + 14 * i, u * u * (3 - 2 * u))
			guard_at(c, i, x, floor_px(x), false, floori(t * 16 + i * 3), sin(PI * u) * 26)
	elif k.t < Game.CATCH_FIGHT:
		draw_cloud(c, hx, fy, k.t - Game.CATCH_LEAP)
	else:
		draw_spit(c, sx(k.x), k.t - Game.CATCH_FIGHT)

## (0.85) The blow that ends the run: the pygmies run in from off the screen at once, behind him as he flies (the
## same run-in as draw_capture's, its time counted from the blow: it goes on seamlessly once he is planted).
func _draw_guards_coming(c: CanvasItem) -> void:
	var u = clampf((run.t - run.leap.come) / Game.CATCH_COME, 0, 1)
	var px = run.cam + run.sx
	var x0 = [run.cam - Game.CATCH_FROM[0], run.cam - Game.CATCH_FROM[1]]
	var x1 = [px - Game.GUARD_GAP, px - Game.GUARD_GAP - Game.GUARD_STEP]
	for i in [1, 0]:
		var x = lerpf(sx(x0[i]), sx(x1[i]), u)
		shadow(c, x, floor_px(x) - 1, 16)
		guard_at(c, i, x, floor_px(x), false, floori(t * 16 + i * 3))

## A disc of pixels, row by row (the dust cloud's puffs).
func disc(c: CanvasItem, cx: float, cy: float, r: float, col: Color) -> void:
	if r <= 0.5:
		return
	cx = roundf(cx)
	cy = roundf(cy)
	var ri = floori(r)
	for dy in range(-ri, ri + 1):
		var hw = floorf(sqrt(maxf(0, r * r - dy * dy)) + 0.5)
		rect(c, cx - hw, cy + dy, 2 * hw + 1, 1, col)

## A star of the cartoon fight: a little cross of pixels.
func star(c: CanvasItem, x: float, y: float, col: Color) -> void:
	x = roundf(x)
	y = roundf(y)
	rect(c, x - 2, y, 5, 1, col)
	rect(c, x, y - 2, 1, 5, col)
	rect(c, x - 1, y - 1, 3, 3, col)

## The fight: a cloud of dust that churns, with bits of them sticking out of it for a moment (his shoe, his
## fist, the spear, the club) and stars spinning over it. `a`: since it burst.
func draw_cloud(c: CanvasItem, x: float, fy: float, a: float) -> void:
	var cy = fy - 24
	var grow = minf(1, a / 0.12)
	var calm = clampf((Game.CATCH_FIGHT - Game.CATCH_LEAP - a) / 0.25, 0, 1)   # (it melts at the end)
	grow *= 0.6 + 0.4 * calm
	# bits sticking out (behind the puffs: only their ends show)
	for kk in 3:
		var slot = floori(a / 0.22) * 3 + kk
		var ph = fposmod(a / 0.22, 1.0)
		var h = absf(sin(slot * 12.9898) * 43758.5453)
		h -= floorf(h)
		var ang = [PI, 0.0, -PI / 2][kk] + (h - 0.5) * 2.4   # (left, right, up)
		var out = 22 + 12 * sin(PI * ph)
		var bx = x + cos(ang) * out * 1.3
		var by_ = cy + sin(ang) * out * 0.75
		var kind = floori(h * 97) % 4
		var xf = Transform2D(ang + PI / 2, Vector2(bx, by_))
		if kind == 0:
			part(c, xf, "hero-shoe", 0, 0, 0)
		elif kind == 1:
			part(c, xf, "hero-fist", 0, 0, 0)
		elif kind == 2:                              # the spear: a shaft, its grey head
			c.draw_set_transform_matrix(xf)
			rect(c, -1, -2, 2, 16, Color("#5a3a1e"))
			rect(c, -2, -7, 4, 5, Color("#c9d3e0"))
			rect(c, -1, -9, 2, 2, Color("#eef4ff"))
		else:                                        # the club: thick wood, a dark knob with a spike
			c.draw_set_transform_matrix(xf)
			rect(c, -2, -2, 4, 13, Color("#7a4a26"))
			rect(c, -3, -7, 6, 6, Color("#4a2c16"))
			rect(c, -1, -10, 2, 3, Color("#9aa3b0"))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var puffs: Array = []
	for j in 10:
		var ang = j * TAU / 10 + 0.45 * sin(t * 9 + j * 1.7)
		var r = (11 + 3 * sin(t * 23 + j * 2.3)) * grow
		puffs.append(Vector3(x + cos(ang) * 25 * grow, cy + sin(ang) * 13 * grow, r))
	puffs.append(Vector3(x + 3 * sin(t * 17), cy - 2, 16 * grow))
	for P in puffs:
		disc(c, P.x, P.y, P.z + 1, Color("#4a3a26"))
	for P in puffs:
		disc(c, P.x, P.y, P.z, Color("#d9c9a6"))
	for P in puffs:
		disc(c, P.x - 2, P.y - 3, P.z * 0.6, Color("#efe4c8"))
	for j in 3:                                      # stars spinning over the fight
		var ang = t * 7 + j * TAU / 3
		star(c, x + cos(ang) * 20, cy - 24 + sin(ang) * 5, Color("#ffd35c"))

## Off he goes: tied under a spit resting on their heads, the chief in front, back to the temple. `x`: the
## middle of the spit, on screen.
func draw_spit(c: CanvasItem, x: float, a: float) -> void:
	var fy = floor_px(x)
	var step = floori(t * 10)
	for i in [1, 0]:                                 # the spear behind, the chief in front (they go left)
		var gx = x - 40.0 if i == 1 else x + 40.0
		shadow(c, gx, floor_px(gx) - 1, 16)
		guard_at(c, i, gx, floor_px(gx), true, step + i * 4)
	var bob = roundf(1.2 * sin(t * 10 * PI / 4))
	var py = fy - 42 + bob
	rect(c, x - 66, py - 1, 132, 4, Color("#3a2614"))   # the spit: a long pole of wood, resting on their heads
	rect(c, x - 65, py, 130, 2, Color("#8a5a2b"))
	rect(c, x - 65, py, 130, 1, Color("#b07a42"))
	spit_at = Vector2(x, py + 1)
	draw_hero(c, null)
	spit_at = null
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for rx in [-11, -7, 17, 21]:                     # the ropes round his wrists and his ankles
		rect(c, x + rx - 1, py - 2, 3, 6, Color("#3a2614"))
		rect(c, x + rx, py - 1, 1, 4, Color("#e0c98e"))

## His head in the ground: a little heap of the floor's own picture round his waist, lifted a few pixels,
## column by column from the very ground drawn there, so it melts into the floor (whatever the scenery).
func plant_mound(c: CanvasItem) -> void:
	if not planted():
		return
	var wx = run.cam + run.sx
	var Gd: Dictionary = Art.scene[Game.biome_at(run, wx)]["ground"]
	var L: float = Gd["len"]
	if L <= 0:
		return
	var top: float = Gd["top"]
	var fy = n(Game.floor_at(run, wx))
	var ox = n(run.sx)
	var cam = run.cam / PIXEL
	var half = 16
	for dx in range(-half, half + 1):
		var k = float(dx) / (half + 0.5)
		var hm = roundf(7.0 * (1.0 - k * k))
		var pos = fposmod(cam + ox + dx, L)
		var piece = null
		for g in Gd["pieces"]:
			if pos >= g["x"] and pos < g["x"] + g["w"]:
				piece = g
		if piece == null:
			continue
		region(c, piece["tex"], floorf(pos - piece["x"]), 0, 1, top + 12, ox + dx, fy - top - hm, 1, top + 12)

func snap(v: float) -> float:
	return roundf(v * q) / q

func n(v: float) -> float:                     # from game units, to the nearest spot that can be shown
	return roundf(v / PIXEL * q) / q

func h01(i: float, s: float) -> float:
	var x = sin(i * 127.1 + s * 311.7) * 43758.5453
	return x - floor(x)

func _w(name: String) -> float:
	var tx: Texture2D = Art.tex.get(name)
	return tx.get_width() if tx != null else 0.0

func sx(wx: float) -> float:
	return snap(wx / PIXEL - run.cam / PIXEL)

## Game.floor_at for spots taken from left to right (the ground's columns): the outline is walked forward
## from the last spot instead of searched from its end every time. _ti = -1 starts again.
func _floor_from(x: float) -> float:
	var T: Array = run.terrain
	if _ti < 0 or _ti >= T.size() or T[_ti].x > x:
		_ti = T.size() - 1
		while _ti > 0 and T[_ti].x > x:
			_ti -= 1
	while _ti + 1 < T.size() and T[_ti + 1].x <= x:
		_ti += 1
	var a: Vector2 = T[_ti]
	if _ti + 1 >= T.size() or x <= a.x:
		return a.y
	var b: Vector2 = T[_ti + 1]
	return a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x)

func floor_px(x: float) -> float:              # floor height under a screen x
	return n(Game.floor_at(run, (run.cam / PIXEL + x) * PIXEL))

func rect(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)

## rect() for shapes that are also baked into pictures: `c` is the screen or a Baker.
func pr(c, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)

## The picture `key`, painted once by `painter` (given a Baker whose (0, 0) is at `origin` in the picture).
func _bake(key: String, size: Vector2i, origin: Vector2, painter: Callable) -> Texture2D:
	if baked.has(key):
		return baked[key]
	var b = Baker.new()
	b.im = Image.create_empty(maxi(1, size.x), maxi(1, size.y), false, Image.FORMAT_RGBA8)
	b.off = origin
	painter.call(b)
	var tex = ImageTexture.create_from_image(b.im)
	baked[key] = tex
	return tex

## Something hanging from its top that swings: the rows `r` pixels down are pushed sideways by
## round(A x r / ln), A being the swing at the bottom now. The picture is drawn in as many bands as there
## are different pushes (a handful), instead of one per row or per slice. The rows past `ln` (a hook, a
## plug) keep the push of the bottom.
func hang_bands(c: CanvasItem, tex: Texture2D, src_x: float, w: float, h: float, x: float, y: float, A: float, ln: float) -> void:
	var n = absf(A)
	var sgn = 1.0 if A >= 0 else -1.0
	var top = 0.0
	var v = 0
	while top < h:
		var bottom = h
		if n > 0.0001 and v + 0.5 < n:
			bottom = minf(h, maxf(top + 1, ceilf((v + 0.5) * ln / n)))
		region(c, tex, src_x, top, w, bottom - top, x + sgn * v, y + top, w, bottom - top)
		top = bottom
		v += 1

func blit(c: CanvasItem, tx: Texture2D, x: float, y: float, flip: bool = false, mod: Color = Color.WHITE) -> void:
	if tx == null:
		return
	var w = tx.get_width()
	c.draw_texture_rect(tx, Rect2(x, y, -w if flip else w, tx.get_height()), false, mod)

func region(c: CanvasItem, tx: Texture2D, sx_: float, sy: float, sw: float, sh: float, dx: float, dy: float, dw: float, dh: float, mod: Color = Color.WHITE) -> void:
	if tx == null:
		return
	c.draw_texture_rect_region(tx, Rect2(dx, dy, dw, dh), Rect2(sx_, sy, sw, sh), mod)

## A rectangle of a picture, cut to what lies inside `clip`.
func region_clip(c: CanvasItem, tx: Texture2D, src: Rect2, dst: Rect2, clip: Rect2, flip: bool = false, mod: Color = Color.WHITE) -> void:
	var inter = dst.intersection(clip)
	if inter.size.x <= 0 or inter.size.y <= 0:
		return
	var kx = src.size.x / dst.size.x
	var ky = src.size.y / dst.size.y
	var s_y = src.position.y + (inter.position.y - dst.position.y) * ky
	var s_x = src.position.x + ((dst.end.x - inter.end.x) if flip else (inter.position.x - dst.position.x)) * kx
	c.draw_texture_rect_region(tx, Rect2(inter.position.x, inter.position.y, -inter.size.x if flip else inter.size.x, inter.size.y), Rect2(s_x, s_y, inter.size.x * kx, inter.size.y * ky), mod)

func sheet(c: CanvasItem, tx: Texture2D, frames: int, frame: int, x: float, y: float, mod: Color = Color.WHITE) -> float:
	var fw = tx.get_width() / float(frames)
	region(c, tx, fw * frame, 0, fw, tx.get_height(), x, y, fw, tx.get_height(), mod)
	return fw

## A soft round glow: the white disc of Art, tinted, stretched over the rectangle.
func glow(c: CanvasItem, cx: float, cy: float, r: float, col: Color) -> void:
	c.draw_texture_rect(Art.radial, Rect2(cx - r, cy - r, 2 * r, 2 * r), false, col)

## (0.89) A colour on the frame's edges, fading to nothing inward (`side`, `top`, `bottom`: how far, a share of the
## frame): the middle stays clear. Thin at the bottom: the floor, where things come at him.
func edge_glow(c: CanvasItem, col: Color, side: float, top: float, bottom: float) -> void:
	var clear = Color(col.r, col.g, col.b, 0)
	var dx = view_w * side
	var dt = VH * top
	var db = VH * bottom
	var w_ = view_w
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w_, 0), Vector2(w_ - dx, dt), Vector2(dx, dt)]), PackedColorArray([col, col, clear, clear]))
	c.draw_polygon(PackedVector2Array([Vector2(0, VH), Vector2(dx, VH - db), Vector2(w_ - dx, VH - db), Vector2(w_, VH)]), PackedColorArray([col, clear, clear, col]))
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(dx, dt), Vector2(dx, VH - db), Vector2(0, VH)]), PackedColorArray([col, clear, clear, col]))
	c.draw_polygon(PackedVector2Array([Vector2(w_, 0), Vector2(w_, VH), Vector2(w_ - dx, VH - db), Vector2(w_ - dx, dt)]), PackedColorArray([col, col, clear, clear]))

## A colour fading along x, from col0 at x0 to col1 at x1.
func hgrad(c: CanvasItem, x0: float, x1: float, y: float, h: float, col0: Color, col1: Color) -> void:
	if x1 <= x0:
		return
	c.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + h), Vector2(x0, y + h)]), PackedColorArray([col0, col1, col1, col0]))

## A soft blob on the floor under whatever stands or flies above it.
func shadow(c: CanvasItem, cx: float, y: float, w: float) -> void:
	var x = snap(cx - w / 2.0)
	var col = Color(14 / 255.0, 8 / 255.0, 34 / 255.0, 0.34)
	rect(c, x + 2, y - 1, w - 4, 1, col)
	rect(c, x, y, w, 2, col)
	rect(c, x + 2, y + 2, w - 4, 1, col)

## A small arrow head whose tip is at (x, y), pointing up (dir -1) or down (dir 1), `size` rows tall.
func chevron(c: CanvasItem, x: float, y: float, dir: int, colour: Color, size: int = 4) -> void:
	for pass_ in [[INK, 1], [colour, 0]]:
		var g: int = pass_[1]
		for k in size:
			rect(c, x - k - 1 - g, y - dir * k - g, 2 * k + 2 + 2 * g, 1 + 2 * g, pass_[0])

func chevron_left(c: CanvasItem, x: float, y: float, size: int = 4) -> void:
	for pass_ in [[INK, 1], [RED, 0]]:
		var g: int = pass_[1]
		for k in size:
			rect(c, x + k - g, y - k - g, 1 + 2 * g, 2 * k + 1 + 2 * g, pass_[0])

## A digit in a 3 x 5 pixel font, `k` times larger, outlined, centred on x: the Sablier's last seconds.
func draw_digit(c: CanvasItem, d: int, x: float, y: float, k: float) -> void:
	if not DIGITS.has(d):
		return
	var bits: String = DIGITS[d]
	var x0 = roundf(x - 1.5 * k)
	var y0 = roundf(y)
	for pass_ in [[INK, 1.0], [Color("#d6f4ff"), 0.0]]:
		var g: float = pass_[1]
		for i in 15:
			if bits[i] == "1":
				rect(c, x0 + (i % 3) * k - g, y0 + floori(i / 3.0) * k - g, k + 2 * g, k + 2 * g, pass_[0])

# ---------- three depths of scenery ----------

## (0.70) A strip's waterfalls (Art.falls), drawn over each of its tiles where they are (mirrored with the odd
## tiles, as strip draws them), their frame turning with the time.
func _falls(c: CanvasItem, F: Dictionary, tx: Texture2D, offset: float, y: float, clip: Rect2) -> void:
	if F.is_empty() or tx == null:
		return
	var w = float(tx.get_width())
	var fr: Array = F["frames"]
	var im: Texture2D = fr[floori(t * 10.0) % fr.size()]
	var i = floori((offset + clip.position.x) / w)
	while i * w - offset < clip.end.x:
		var flip = (i & 1) == 1
		var fx = w - float(F["x"]) - float(F["w"]) if flip else float(F["x"])
		var r = Rect2(snap(i * w - offset + fx), y + float(F["y"]), float(F["w"]), float(F["h"]))
		if r.intersects(clip):
			region_clip(c, im, Rect2(0, 0, F["w"], F["h"]), r, clip, flip)
		i += 1

func strip(c: CanvasItem, tx: Texture2D, offset: float, y: float, clip: Rect2) -> void:
	var w = float(tx.get_width())
	var h = float(tx.get_height())
	var i = floori((offset + clip.position.x) / w)
	while i * w - offset < clip.end.x:
		region_clip(c, tx, Rect2(0, 0, w, h), Rect2(snap(i * w - offset), y, w, h), clip, (i & 1) == 1)
		i += 1

func paint(c: CanvasItem, S: Dictionary, clip: Rect2, sky: bool) -> void:
	var cam = run.cam / PIXEL
	if sky:
		c.draw_rect(clip, S["sky"])
	if S["bg"] != null:
		strip(c, S["bg"], cam * 0.18, VH - S["bg"].get_height(), clip)
		_falls(c, S.get("falls_bg", {}), S["bg"], cam * 0.18, VH - S["bg"].get_height(), clip)
	if S["mid"] == null:
		return
	var y: float = GN + 20 - S["mid"].get_height()
	strip(c, S["mid"], cam * 0.5, y, clip)
	_falls(c, S.get("falls", {}), S["mid"], cam * 0.5, y, clip)      # (0.70) the heights' waterfalls flow
	var base = Rect2(0, y + S["mid"].get_height(), view_w, VH).intersection(clip)   # seen only where the path dips
	if base.has_area():
		c.draw_rect(base, S["base"])

# ---------- (0.83) from one scenery to the next ----------
# His wish of 01/12: no more tiles turning; his choice of 05/12 (Game.TRANS), by the scenery it leads to:
#   « borne » (into the forest): its great waterfall stands where they meet; the far sceneries meet behind its
#     rock, its spray over the floors' meeting;
#   « gate » (into the dungeon, into the city): their gate, he goes in through it;
#   « brume » (any other way, Relique altérée's strip): a bank of mist stands there, a low one lies on the path.
# (The mist pictures are drawn by tools/make_trans_proto.py.)
const BORNE_SEAM := 188.0          # the waterfall's column where they meet (rock from its 40th row down)
const BORNE_LIGHT := 0.5           # its full colours over the veiled one, this much
const SPRAY_FRAMES := 8            # trans-spray.png: its spray on the path where the floors meet
const LYING_ROW := 52.0            # trans-spray.png, trans-fog-low.png: their floor line's row (make_trans_proto.py)
const FOG_FRAMES := 12
const FOG_FPS := 8.0
const FOG_TINT := Color(0.62, 0.70, 0.72)

# (0.83) « porte », his idea of 01/12: the dungeon entered through its gate, the city through a high-tech toll
# gate (PixelLab, tools/fix_gate.py). Each stands whole from under the floor to above the screen, opaque where
# the sceneries meet (`seam`: a column of its, in the near post); drawn whole behind him, then its near post
# again in front of him (trans-gate-*-front.png, tools/gate_front.py): he goes IN through it (05/12).
# `base`: its row on the floor line. From the heights (no floor there), it stands GATE_AFTER_SKY further on,
# on the floor come out of the mist, and a bank of mist hides where they meet.
const GATES := {
	3: {"pic": "trans-gate-dungeon-gothique", "seam": 45.0, "base": 296.0},   # (05/12: « gothique », his choice)
	2: {"pic": "trans-gate-city", "seam": 38.0, "base": 278.0},       # (05/12: its left pylon nearer, he goes behind it)
}

const GATE_AFTER_SKY := 150.0
const VOIDS := [Game.SKY, Gulf.ID]     # (23/12) the sceneries without a floor

## What stands where the two sceneries meet now: « borne », « gate » or « brume » (by the scenery it leads to).
func _trans_kind() -> String:
	var forced = Game.TRANS
	if forced == "porte" or forced == "":
		if GATES.has(run.biome):
			return "gate"
		if run.biome == 0 or forced == "porte":
			return "borne"
		return "brume"
	return forced

## A bank of mist where they meet: from the heights to a gate, or (Relique altérée) either end of its strip.
func _mist_too(edge: float) -> bool:
	return _trans_kind() == "brume" or (_trans_kind() == "gate" and run.prev_biome in VOIDS)

## The gate's picture (« -front »: its front) and where it stands on the screen.
func _gate_at(edge: float, front: bool) -> Array:
	var G: Dictionary = GATES[run.biome]
	var pic: String = G["pic"]
	var seam: float = G["seam"]
	var im: Texture2D = Art.tex.get(pic + ("-front" if front else ""))
	if im == null:
		return []
	var x = edge + (GATE_AFTER_SKY if run.prev_biome in VOIDS else 0.0)
	return [im, snap(x - seam), minf(floor_px(x), GN) + 6 - float(G["base"])]

## Its back, over what stands behind the path there (mounds, props, chains: none inside its way through), under
## the floor.
func _trans_gate_back(c: CanvasItem, edge: float) -> void:
	if _trans_kind() != "gate" or not GATES.has(run.biome) or not _trans_on(edge, 300):
		return
	var g = _gate_at(edge, false)
	if not g.is_empty():
		blit(c, g[0], g[1], g[2])

## In front of him: the gate's front (he goes in through it).
func _trans_front(c: CanvasItem) -> void:
	if run == null or _trans_kind() != "gate" or not GATES.has(run.biome):
		return
	var edge = snap(run.biome_x / PIXEL - run.cam / PIXEL)
	if not _trans_on(edge, 300):
		return
	var g = _gate_at(edge, true)
	if not g.is_empty():
		blit(c, g[0], g[1], g[2])

## A change on screen, `half` its reach either side of where they meet.
func _trans_on(edge: float, half: float) -> bool:
	return run.prev_biome != run.biome and edge + half > -CULL and edge - half < view_w + CULL

## The far sceneries side by side, each with its sky (Relique altérée's strip too); where they meet, a ragged
## line (what stands there hides it, but over its top the skies would show a straight one).
const FAR_ROW := 4.0

func split(c: CanvasItem, edge: float) -> void:
	_by_pieces(edge, func(S, x0, x1, y0, y1): paint(c, S, Rect2(x0, maxf(y0, -8.0), x1 - x0, minf(y1, VH + 8.0) - maxf(y0, -8.0)), true), func(_A, _B, _e): return [[-8.0, VH + 8.0]], FAR_ROW, 2)

## (0.83) His rule of 01/12: never anything cut straight in sight. The two floors meet along a ragged line, as
## stones fitted into each other (SEAM_W either side, row by row), under the spray or the mist.
const SEAM_W := 26.0
const SEAM_ROW := 2.0

func _borne_foot(edge: float) -> float:
	return minf(floor_px(edge), GN) + FALLS_SINK

## Behind the hills: the landmark, or the bank of mist.
func _trans_back(c: CanvasItem, edge: float) -> void:
	for end in _strip_ends():                        # Relique altérée: mist at both ends of its strip
		_fog_bank(c, end, 3)
	match _trans_kind():
		"borne":
			var tc: Texture2D = Art.tex.get("forest-falls")
			var tw: Texture2D = Art.tex.get("forest-falls-wing")
			if tc == null or tw == null or not _trans_on(edge, 700):
				return
			var cw = tc.get_width() / float(FALLS_FRAMES)
			var ww = tw.get_width() / float(FALLS_FRAMES)
			var x0 = snap(edge - BORNE_SEAM)
			var foot = _borne_foot(edge)
			var fc = floori(t * 7.0) % FALLS_FRAMES
			var fw = floori(t * 3.0) % FALLS_FRAMES
			for layer in [["-dim", 1.0], ["", BORNE_LIGHT]]:
				var mod = Color(1, 1, 1, layer[1])
				var c_: Texture2D = Art.tex.get("forest-falls" + layer[0])
				var w_: Texture2D = Art.tex.get("forest-falls-wing" + layer[0])
				region(c, w_, ww * fw, 0, ww, w_.get_height(), x0 - ww + FALLS_OVERLAP, foot - w_.get_height(), ww, w_.get_height(), mod)
				region(c, c_, cw * fc, 0, cw, c_.get_height(), x0, foot - c_.get_height(), cw, c_.get_height(), mod)
		_:
			if _mist_too(edge) and _trans_on(edge, 300):
				_fog_bank(c, edge, 0)

## (0.83) Where the waterfall stands (screen, its trees to its cliff's right side), or nothing: no mound picture
## there (one of the city stood in front of its cliff, 05/12 film).
func _borne_span() -> Vector2:
	if run == null or _trans_kind() != "borne":
		return Vector2(1, 0)
	var tc: Texture2D = Art.tex.get("forest-falls")
	var tw: Texture2D = Art.tex.get("forest-falls-wing")
	if tc == null or tw == null:
		return Vector2(1, 0)
	var x0 = snap(run.biome_x / PIXEL - run.cam / PIXEL) - BORNE_SEAM
	return Vector2(x0 - tw.get_width() / float(FALLS_FRAMES) + FALLS_OVERLAP, x0 + tc.get_width() / float(FALLS_FRAMES))

## A bank of mist standing at `x` (screen), from the floor up past the top of the screen; `ph`: its own beat.
func _fog_bank(c: CanvasItem, x: float, ph: int) -> void:
	var fog: Texture2D = Art.tex.get("trans-fog")
	if fog == null or x < -200 or x > view_w + 200:
		return
	var w = fog.get_width() / float(FOG_FRAMES)
	var fr = (floori(t * FOG_FPS) + ph) % FOG_FRAMES
	var foot = minf(floor_px(x), GN) + 14
	region(c, fog, w * fr, 0, w, fog.get_height(), snap(x - w / 2), foot - fog.get_height(), w, fog.get_height(), FOG_TINT)

## Mist lying on the path at `x` (screen).
func _fog_low(c: CanvasItem, x: float, ph: int) -> void:
	var low: Texture2D = Art.tex.get("trans-fog-low")
	if low == null or x < -300 or x > view_w + 300:
		return
	var w = low.get_width() / float(FOG_FRAMES)
	var fr = (floori(t * FOG_FPS) + ph) % FOG_FRAMES
	region(c, low, w * fr, 0, w, low.get_height(), snap(x - w / 2), floor_px(x) - LYING_ROW, w, low.get_height(), FOG_TINT)

## Relique altérée: its strip's two ends on screen (screen x), where the sceneries meet.
func _strip_ends() -> Array:
	if run == null or run.strip_biome < 0:
		return []
	return [snap(sx(run.strip_x0)), snap(sx(run.strip_x1))]

## (0.83) The sceneries along the screen, left to right: [from (screen x), scenery, its seed], each to the
## next one's start. Where two meet, never a straight cut (his rule of 01/12): see _by_pieces.
func _pieces(edge: float) -> Array:
	var seed = floori(run.biome_x / 100.0)
	var out: Array = [[-INF, run.prev_biome if run.prev_biome != run.biome and edge > 0 else run.biome, 0]]
	if run.prev_biome != run.biome and edge > 0 and edge < view_w:
		out.append([edge, run.biome, seed])
	var ends = _strip_ends()
	if not ends.is_empty() and ends[1] > 0 and ends[0] < view_w:
		var back: int = run.biome if ends[1] >= edge else run.prev_biome
		var keep: Array = []
		for p in out:
			if p[0] < ends[0]:
				keep.append(p)
		keep.append([ends[0], run.strip_biome, floori(run.strip_x0 / 100.0)])
		keep.append([ends[1], back, floori(run.strip_x1 / 100.0)])
		out = keep
	return out

## Each scenery's own layer (`draw.call(S, x0, x1, y0, y1)`, S its scenery) in its stretch of the screen;
## where two meet, SEAM_W either side, a ragged line row by row (rows of `row` pixels, in the bands
## `bands.call(A, B, x)` gives: [[y0, y1], ...]).
func _by_pieces(edge: float, draw: Callable, bands: Callable, row: float, salt: int) -> void:
	var P = _pieces(edge)
	for i in P.size():
		var x0: float = P[i][0] + (SEAM_W if i > 0 else 0.0)
		var x1: float = (P[i + 1][0] - SEAM_W) if i + 1 < P.size() else INF
		x0 = maxf(x0, 0.0)
		x1 = minf(x1, view_w)
		if x1 > x0:
			draw.call(Art.scene[P[i][1]], x0, x1, -400.0, 800.0)
	for i in range(1, P.size()):
		var e: float = P[i][0]
		if e < -SEAM_W or e > view_w + SEAM_W:
			continue
		var A: Dictionary = Art.scene[P[i - 1][1]]
		var B: Dictionary = Art.scene[P[i][1]]
		var seed: int = P[i][2] + salt * 7
		for band in bands.call(A, B, e):
			var y: float = band[0]
			var k_row = 0
			while y < band[1]:
				var k = 0.6 * sin(k_row * 0.31 + seed) + 0.25 * sin(k_row * 0.87 + seed * 1.7) + 0.15 * (h01(floori(k_row / 3.0), seed) - 0.5)
				var jx = snap(e + k * SEAM_W)
				draw.call(A, e - SEAM_W, jx, y, y + row)
				draw.call(B, jx, e + SEAM_W, y, y + row)
				y += row
				k_row += 1

## The leaves' rows (top, bottom) of two sceneries' edges: where they meet, only these are drawn row by row.
func _fore_bands(A: Dictionary, B: Dictionary, _e: float) -> Array:
	var hi = 0
	var lo = 0
	for S in [A, B]:
		for im in S["fore"]["high"]:
			hi = maxi(hi, im.get_height())
		for im in S["fore"]["low"]:
			lo = maxi(lo, im.get_height())
	return [[-8.0, hi - 2.0], [VH - lo, VH + 8.0]]

## Over the floors' meeting (behind the dangers and him): the waterfall's spray, or the low mist.
func _trans_floor(c: CanvasItem, edge: float) -> void:
	for end in _strip_ends():
		_fog_low(c, end, 8)
	match _trans_kind():
		"borne":                                     # the waterfall's spray over the floors' meeting
			var sp: Texture2D = Art.tex.get("trans-spray")
			if sp == null or not _trans_on(edge, 700):
				return
			var w = sp.get_width() / float(SPRAY_FRAMES)
			var fr = floori(t * 10.0) % SPRAY_FRAMES
			region(c, sp, w * fr, 0, w, sp.get_height(), snap(edge - w / 2), floor_px(edge) - LYING_ROW, w, sp.get_height())
		_:
			if _mist_too(edge) and _trans_on(edge, 300):
				_fog_low(c, edge, 5)

## Fana de TNT: a red stick turning in the air, its fuse burning.
func _draw_shots(c: CanvasItem) -> void:
	for sh in run.shots:
		var x = sx(sh.x)
		var y = n(sh.y)
		c.draw_set_transform(Vector2(x, y), sh.spin, Vector2.ONE)
		c.draw_rect(Rect2(-4, -8, 8, 16), INK)
		c.draw_rect(Rect2(-3, -7, 6, 14), Color("#d8202a"))
		c.draw_rect(Rect2(-3, -2, 6, 3), Color("#f4f0e0"))
		c.draw_rect(Rect2(-1, -11, 1, 4), Color("#3a2a1a"))
		c.draw_set_transform(Vector2.ZERO)
		glow(c, x, y - 10, 6, Color(1, 0.8, 0.3, 0.8))

# ---------- Vorace ----------
# The queen flower in three layers cut from one picture (tools/import_vorace.py), drawn back to front:
# legs, head, body. Her end: a trunk drops flat onto her crown (0.9 s), the urn cracks, the legs give
# way and she slumps onto them, then everything goes down behind the floor, the trunk with her.

func vorace_frame() -> Dictionary:
	var b = run.boss
	var fall: bool = b.phase == "fall"
	var bt: float = b.t
	var step = floori(t * 7) % 4
	var L = 4 if (fall and bt >= 1.15) else step
	var H = 0
	if fall:
		H = 1 if bt < 0.9 else (4 if bt < 1.5 else 5)
	elif b.open > 0:
		H = 3
	elif b.wind > 0:
		H = 1 if b.wind > 0.22 else 2
	var B = 1 if (fall and bt >= 1.0) else 0
	var drop = 40.0
	if Art.meta.has("vorace"):
		drop = float(Art.meta["vorace"]["legs"]["drop"][4])
	var bob = 0.0
	if fall:
		bob = roundf(drop * pow(minf(1, (bt - 1.15) / 0.22), 2)) if bt >= 1.15 else 0.0
	else:
		bob = -1.0 if step % 2 == 1 else 0.0
	var breathe = roundf(sin(t * 2.4)) if (not fall and H == 0) else 0.0
	var lunge = -2.0 if H == 3 else 0.0
	var sink = pow(bt - 1.6, 2) * 320 if (fall and bt > 1.6) else 0.0
	return {"L": L, "H": H, "B": B, "step": step, "bob": bob, "breathe": breathe, "lunge": lunge, "sink": sink}

func draw_vorace(c: CanvasItem) -> void:
	var b = run.boss
	if not Art.meta.has("vorace"):
		return
	var V: Dictionary = Art.meta["vorace"]
	var legs: Texture2D = Art.tex.get("vorace-legs")
	var head: Texture2D = Art.tex.get("vorace-head")
	var body: Texture2D = Art.tex.get("vorace-body")
	if legs == null or head == null or body == null:
		return
	var f = vorace_frame()
	var fall: bool = b.phase == "fall"
	var left = snap(n(b.sx))
	var top = roundf(GN + VORACE_SINK - float(V["ground"]) + f["sink"])
	if not fall and b.last_step != f["step"] and (f["step"] == 0 or f["step"] == 2):   # a foot comes down: earth flies
		for fx in V["feet"][0 if f["step"] == 0 else 1]:
			for k in 4:
				dirt.append({"x": left + fx + randf() * 8 - 4 + run.cam / PIXEL, "y": GN - 2, "vx": (randf() - 0.5) * 60, "vy": -40 - randf() * 60, "life": 0.5})
	b.last_step = f["step"]
	_layer_of(c, legs, V["legs"], f["L"], left, top, 0, 0.0 if f["L"] == 4 else maxf(0, f["bob"]))
	if b.wind > 0 or b.open > 0:                      # the acid glowing in its throat: something is coming
		var mx: float = left + V["mouth"][0] + f["lunge"]
		var my: float = top + V["mouth"][1] + f["bob"]
		var r = 30.0 + (10.0 if b.open > 0 else 0.0)
		glow(c, mx, my, r, Color(168 / 255.0, 1, 60 / 255.0, 0.5 + 0.3 * sin(t * 30)))
	_layer_of(c, head, V["head"], f["H"], left, top, f["lunge"], f["bob"] + f["breathe"])
	_layer_of(c, body, V["body"], f["B"], left, top, 0, f["bob"])
	var log_tex: Texture2D = Art.tex.get("vorace-log")
	if fall and log_tex != null:                      # the trunk drops flat onto the crown, then goes down with her
		var rest: float = float(V["body"]["y"]) + 6 if f["H"] == 5 else float(V["head"]["tops"][f["H"]]) + 4
		var land: float = top + rest + f["bob"]
		var lh = float(log_tex.get_height())
		var k = minf(1, pow(b.t / 0.9, 2))
		var y = roundf(-lh + (land + lh) * k) - lh
		blit(c, log_tex, left + float(V["crown"][0]) - (log_tex.get_width() >> 1), land - lh if b.t >= 0.9 else y)

func _layer_of(c: CanvasItem, tx: Texture2D, P: Dictionary, frame: int, left: float, top: float, dx: float, dy: float) -> void:
	var w = float(P["w"])
	var h = float(P["h"])
	region(c, tx, frame * w, 0, w, h, left + float(P["x"]) + dx, top + float(P["y"]) + dy, w, h)

## The earth thrown up by Vorace's legs: in front of the floor.
func draw_dirt(c: CanvasItem) -> void:
	var cam = run.cam / PIXEL
	var dt = clampf(t - dirt_t, 0, 0.05)
	dirt_t = t
	for d in dirt:
		d["life"] -= dt
		d["vy"] += 300 * dt
		d["x"] += d["vx"] * dt
		d["y"] += d["vy"] * dt
	dirt = dirt.filter(func(d): return d["life"] > 0)
	for d in dirt:
		rect(c, snap(d["x"] - cam), snap(d["y"]), 2, 2, Color("#5a3a24") if d["life"] > 0.25 else Color("#7a5236"))

# ---------- the warning of a flyer ----------
# A big danger sign at the right edge, at the height it will come at, pulsing between two sizes in a red
# glow, an arrow pointing in and a dashed trail along its path. Never blinked away.
func warn_mark(c: CanvasItem, x: float, y: float, age: float) -> void:
	var big = floori(t * 7) % 2 == 0
	var im = Art.warn_sign(30 if big else 26)
	var h = float(im.get_height())
	var w = float(im.get_width())
	y = maxf(h / 2 + 2, minf(VH - 34, y))
	glow(c, x, y, 30, Color(1, 59 / 255.0, 78 / 255.0, 0.55 if big else 0.4))
	for k in 6:                                      # its path, fading towards the hero
		var dx = x - 26 - k * 14 - fmod(t * 40, 14)
		rect(c, snap(dx), roundf(y), 8, 2, Color(1, 96 / 255.0, 96 / 255.0, 0.7 * (1 - k / 6.0) * minf(1, age * 4)))
	blit(c, im, roundf(x - w / 2), roundf(y - h / 2))
	chevron_left(c, roundf(x - w / 2) - 7, roundf(y), 6)

# ---------- the scenery behind the path ----------

func draw_hills(c: CanvasItem) -> void:
	var cam = run.cam / PIXEL
	var borne = _borne_span()
	for hl in run.hills:
		var x = snap(hl.x / PIXEL - cam)
		var w = roundi(hl.w / PIXEL)
		var h = roundi(hl.h / PIXEL)
		if x > view_w or x + w + HILL_PIC_MAX < -CULL:   # (0.74: its last picture runs up to HILL_PIC_MAX past its
			continue                                 # stretch: culled at its stretch's end it vanished behind him)
		var hs: Dictionary = Art.hill_sets[hl.biome] if hl.biome < Art.hill_sets.size() else {}
		var pics: Array = hs.get("all", [])
		if hl.isles and not hs.get("porteur", []).is_empty():   # 0.49: behind the platforms, the mounds they come
			pics = hs["porteur"]                     # from (0.50: four, darker: tools/prep_mounds.py; 0.86: the porteur Panos)
		if pics.is_empty():                          # (the pictures missing: the old mound, drawn)
			if hl.biome == Game.SKY and (_porteur(hl) != null or _pano_over(hl.x, hl.w)):
				continue                                 # (0.86) a Pano stands there instead
			blit(c, Art.hill(hl.biome, w, h, hl.seed % 997), x, _hill_foot(hl.x, hl.w) + 1 - h)
			continue
		# its stretch filled with the scenery's pictures side by side (chosen from its seed), standing on the floor
		# (0.54: on the floor under it, the lowest of it: where the floor sinks, the mound goes down with it)
		var at = 0.0
		var k = 0
		while at < w - 30:
			var im: Texture2D = pics[(hl.seed + k * 7 + k * k) % pics.size()]
			var flip = (hl.seed >> (k % 8)) & 1 == 1 and hl.biome != 2
			var wx = hl.x + at * PIXEL                   # (0.83) a stretch runs up to 1400 long: past the next
			var inside = Game.biome_at(run, wx) == hl.biome and Game.biome_at(run, wx + im.get_width() * PIXEL) == hl.biome
			inside = inside and (x + at + im.get_width() <= borne.x or x + at >= borne.y)   # (none on the waterfall)
			if inside and x + at + im.get_width() >= 0 and x + at <= view_w:   # scenery's edge its pictures are left out
				var foot = _hill_foot(hl.x + at * PIXEL, im.get_width() * PIXEL)
				blit(c, im, x + snap(at), foot - im.get_height(), flip)
			at += im.get_width() * (0.82 + 0.12 * h01(hl.seed % 997 + k, 13))
			k += 1

# (0.86) The « Panos » (Art.PANOS, his word): the great pieces of scenery behind the floor. The free ones stand now and
# then in their biome, wholly in it (one place every PANO_EVERY, about half used); a "porteur" one stands behind a
# stretch of hills and its platforms, in place of its mound, unless a free one stands there. A free one is decided
# once, the first time its place is looked at, and kept for the run (run.panos): its foot on the floor line, never
# on what is built around it, and the next scenery begins past it (run.pano_end, Game.update), so one never comes
# and goes on the screen (0.86: they did, whenever a change of scenery was laid across one, or a hole under it).
const PANO_EVERY := Game.PANO_EVERY   # art pixels between two places where a free one may stand (the road keeps
                                      # the dungeon's free of its deck: Game.pano_gap)
const PANO_SHY := 110.0           # a porteur one's left side this far past its stretch's start (game units): a
                                  # stretch is built just past the screen's right edge, and its Pano must not pop in

## The free Pano standing at place `i`, or null: {"p": its entry, "x": its left side (art pixels in the world)}.
func _pano_at(i: int) -> Variant:
	if run.panos.has(i):
		return run.panos[i]
	var f = _pano_choose(i)
	run.panos[i] = f
	if f != null:
		run.pano_end = maxf(run.pano_end, (f["x"] + Art.panos[f["p"]["name"]]["tex"].get_width()) * PIXEL)
	return f

func _pano_choose(i: int) -> Variant:
	var cx = i * PANO_EVERY + (h01(i, 31) - 0.5) * PANO_EVERY * 0.5
	var biome = Game.biome_at(run, cx * PIXEL)
	if not Game.pano_drawn(i, biome):
		return null
	var pick: Array = []
	for p in Art.PANOS:
		if p["biome"] == biome and not p["porteur"] and Art.panos.has(p["name"]):
			pick.append(p)
	if pick.is_empty():
		return null
	var p: Dictionary = pick[(floori(h01(floori(i / 2.0), 47) * pick.size()) + i) % pick.size()]   # (two places side by side: never the same)
	var w = float(Art.panos[p["name"]]["tex"].get_width())
	var lx = cx - w / 2.0
	if Game.biome_at(run, lx * PIXEL) != biome or Game.biome_at(run, (lx + w) * PIXEL) != biome:
		return null                                  # wholly in its biome
	if lx * PIXEL < run.trans_calm.y + 300 and (lx + w) * PIXEL > run.trans_calm.x - 300:
		return null                                  # (none where two sceneries meet: the forest's waterfall stands there)
	return {"p": p, "x": lx}

## Whether a free Pano stands over [x, x + w] (game units).
func _pano_over(x: float, w: float) -> bool:
	for i in range(floori(x / PIXEL / PANO_EVERY) - 1, floori((x + w) / PIXEL / PANO_EVERY) + 2):
		var f = _pano_at(i)
		if f != null and f["x"] * PIXEL < x + w and (f["x"] + Art.panos[f["p"]["name"]]["tex"].get_width()) * PIXEL > x:
			return true
	return false

## The porteur Pano of a stretch of hills, or null.
func _porteur(hl) -> Variant:
	if not hl.isles:
		return null
	for p in Art.PANOS:
		if p["biome"] == hl.biome and p["porteur"] and Art.panos.has(p["name"]):
			return p
	return null

func draw_panos(c: CanvasItem, sky: bool) -> void:
	if Art.panos.is_empty():
		return
	var cam = run.cam / PIXEL
	var borne = _borne_span()
	var placed: Array = []                           # [entry, left side in the world (art pixels)]
	for i in range(floori((cam - CULL - 400) / PANO_EVERY), floori((cam + view_w + 400) / PANO_EVERY) + 1):
		var f = _pano_at(i)
		if f != null:
			placed.append([f["p"], f["x"], true])
	for hl in run.hills:
		var p = _porteur(hl)
		if p == null or _pano_over(hl.x, hl.w):
			continue
		var w = float(Art.panos[p["name"]]["tex"].get_width())
		placed.append([p, maxf(hl.x + PANO_SHY, hl.x + (hl.w - w * PIXEL) / 2.0) / PIXEL])
	for pl in placed:
		var p: Dictionary = pl[0]
		if (p["biome"] == Game.SKY) != sky:
			continue
		var pn: Dictionary = Art.panos[p["name"]]
		var tx: Texture2D = pn["tex"]
		var x0 = snap(pl[1] - cam)
		if x0 > view_w or x0 + tx.get_width() < -CULL:
			continue
		var y0: float
		if pl.size() > 2:                            # a free one: on the floor line, whatever is built in front
			y0 = n(Game.GROUND + (Game.HOLLOW if p["biome"] == Game.SKY else 0.0)) + float(p["sink"]) - tx.get_height()
		else:
			if not (x0 + tx.get_width() <= borne.x or x0 >= borne.y):
				continue                             # (none on the forest's waterfall where the sceneries meet)
			y0 = _hill_foot(pl[1] * PIXEL, tx.get_width() * PIXEL) - 5 + float(p["sink"]) - tx.get_height()
		blit(c, tx, x0, y0)
		var F: Dictionary = pn["falls"]
		if not F.is_empty():                         # its water flowing
			var fr: Array = F["frames"]
			blit(c, fr[floori(t * 10.0) % fr.size()], x0 + float(F["x"]), y0 + float(F["y"]))

const HILL_PIC_MAX := 260.0       # (0.74) the widest mound picture (233 px) and a margin

# (0.76) The forest's great waterfall (tools/make_falls.py, PixelLab): the cliff and its falls in the middle, its
# vegetation on the left (tall trees against the cliff, smaller and smaller, then nothing) and the same turned
# round on the right: one great piece of scenery, then nothing. On the home screen it stands behind the temple,
# its water between the temple and the objectives, in its full colours; as the camera slides to the doorway it
# takes the hills' veil, and in a run it comes back now and then in the forest, always veiled (it must not
# catch the eye away from the path).
const FALLS_FRAMES := 8
const FALLS_HOME_X := 96.0        # the home's one, its middle (art pixels in the world; the home camera is at -185)
const FALLS_EVERY := 4200.0       # art pixels between two places where one may stand in a run (about half do)
const FALLS_OVERLAP := 70.0       # the trees' inner side behind the cliff (PixelLab cut them straight there)
const FALLS_SINK := 6.0           # its foot this far into the floor
# Its birds (forest-falls-birds.png, a row of 8 pictures each, only their changed pixels): still most of the
# time, as the cliff shows them; now and then each plays its second (the parrots ruffle, the toucans turn).
const FALLS_BIRDS := [[121, 65, 4.6], [178, 75, 5.9], [191, 154, 7.1]]   # its square in the cliff, how often (s)
const FALLS_BIRD := 48

func draw_falls(c: CanvasItem) -> void:
	var cliff: Texture2D = Art.tex.get("forest-falls")
	var wing: Texture2D = Art.tex.get("forest-falls-wing")
	if cliff == null or wing == null:
		return
	var cam = run.cam / PIXEL
	var cw = cliff.get_width() / float(FALLS_FRAMES)
	var ww = wing.get_width() / float(FALLS_FRAMES)
	var span = cw + 2 * (ww - FALLS_OVERLAP)
	var spots: Array = [[FALLS_HOME_X, true]]
	for i in range(maxi(1, floori((cam - span) / FALLS_EVERY)), floori((cam + view_w + span) / FALLS_EVERY) + 1):
		if h01(i, 71) < 0.5:
			continue
		spots.append([i * FALLS_EVERY + (h01(i, 29) - 0.5) * FALLS_EVERY * 0.4, false])
	for sp in spots:
		var cx: float = sp[0]
		var x0 = snap(cx - cw / 2.0 - cam)               # the cliff's left side on the screen
		if x0 - ww > view_w or x0 + cw + ww < -CULL:
			continue
		var left_w = (cx - span / 2.0) * PIXEL       # all of it in the forest
		if Game.biome_at(run, left_w) != 0 or Game.biome_at(run, left_w + span * PIXEL) != 0:
			continue
		var foot = _hill_foot(left_w, span * PIXEL) - 5 + FALLS_SINK
		var bright = clampf(lift / HOME_LIFT, 0.0, 1.0) if sp[1] else 0.0
		var fc = floori(t * 7.0) % FALLS_FRAMES
		var fw = floori(t * 3.0) % FALLS_FRAMES
		for layer in ([["-dim", 1.0], ["", bright]] if bright > 0.0 else [["-dim", 1.0]]):
			var tc: Texture2D = Art.tex.get("forest-falls" + layer[0])
			var tw: Texture2D = Art.tex.get("forest-falls-wing" + layer[0])
			var mod = Color(1, 1, 1, layer[1])
			var wy = foot - tw.get_height()              # the trees first, the cliff in front of their inner side
			region(c, tw, ww * fw, 0, ww, tw.get_height(), x0 - ww + FALLS_OVERLAP, wy, ww, tw.get_height(), mod)
			c.draw_set_transform(Vector2(x0 + cw - FALLS_OVERLAP + ww, wy), 0.0, Vector2(-1, 1))   # the right one, turned
			region(c, tw, ww * ((fw + 3) % FALLS_FRAMES), 0, ww, tw.get_height(), 0, 0, ww, tw.get_height(), mod)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			region(c, tc, cw * fc, 0, cw, tc.get_height(), x0, foot - tc.get_height(), cw, tc.get_height(), mod)
			var tb: Texture2D = Art.tex.get("forest-falls-birds" + layer[0])
			if tb != null:
				for bi in mini(FALLS_BIRDS.size(), tb.get_height() / FALLS_BIRD):
					var b: Array = FALLS_BIRDS[bi]
					var local = fmod(t + bi * 1.7 + cx * 0.01, float(b[2]))
					if local < 1.0:                      # its second: pictures 1 to 8, then still again
						var k = mini(FALLS_FRAMES - 1, floori(local * FALLS_FRAMES))
						region(c, tb, k * FALLS_BIRD, bi * FALLS_BIRD, FALLS_BIRD, FALLS_BIRD, x0 + b[0], foot - tc.get_height() + b[1], FALLS_BIRD, FALLS_BIRD, mod)

## Where a mound's picture stands (screen pixels): the lowest floor under its stretch, a little into it.
func _hill_foot(x: float, w: float) -> float:
	var low = -INF
	var k = 0.0
	while k <= w:
		low = maxf(low, Game.floor_at(run, x + k))
		k += 24.0
	return n(minf(low, Game.GROUND + Game.HOLLOW)) + 5

## Scenery props stand on the floor behind the action. Which one stands where comes from the cell number
## alone, so the same stretch always looks the same within a run.
func draw_props(c: CanvasItem) -> void:
	var cam = run.cam / PIXEL
	var first = floori(cam / PROP_CELL) - 4             # (0.65: wide props, drawn until they are off screen)
	var last = floori((cam + view_w) / PROP_CELL) + 1
	for i in range(first, last + 1):
		var pr = Game.prop_at(i)
		if pr == null or not Game.flat_at(run, pr["x"], Game.PROP_CELL * 0.6):
			continue                                 # nothing grows on a slope
		var biome = Game.biome_at(run, pr["x"])
		var set_: Array = Art.scene[biome]["props"]
		if set_.is_empty():
			continue                                 # (0.53: the heights, nothing stands on the mist)
		var k: int = pr["kind"] % set_.size()
		var im: Texture2D = set_[k]
		if im == null or k == SMASH[biome] or (biome == 0 and k in Game.PROP_GONE):
			continue
		if run.boss != null and Art.meta.has("vorace"):   # nothing stands in front of Vorace
			var bx = n(run.boss.sx)
			var px: float = pr["x"] / PIXEL - cam
			if px + im.get_width() > bx and px < bx + float(Art.meta["vorace"]["w"]):
				continue
		var x = snap(pr["x"] / PIXEL - cam)
		var y = n(Game.floor_at(run, pr["x"])) - im.get_height() + 3
		if biome != 0:
			blit(c, im, x, y, pr["flip"])
			continue
		# brushed by the hero a moment ago: it shakes hard, then settles
		var since: float = run.t - run.touched[i] if run.touched.has(i) else 9.0
		var shiver = 1.0 - since if since < 1 else 0.0
		if shiver > 0 and pr["kind"] != Game.PROP_LANTERN:   # a lantern lights up, it does not shake
			Ambient.sway_blit(c, im, x, y, pr["flip"], t * 7, i, 5 * shiver)
		elif pr["kind"] in SWAYING:
			Ambient.sway_blit(c, im, x, y, pr["flip"], t, i, 2)
		else:
			blit(c, im, x, y, pr["flip"])
		if pr["kind"] == Game.PROP_LANTERN or pr["kind"] == Game.PROP_SHROOM:   # the flame breathes, the caps light up
			var L: Dictionary = Art.scene[0]["glows"].get(pr["kind"], {})
			if L.is_empty():
				continue
			var lantern: bool = pr["kind"] == Game.PROP_LANTERN
			var lit = clampf((3.0 - since) / 1.5, 0, 1)   # brushed: fully lit, fading out after 1.5 s
			if not lantern:
				lit *= SHROOM_GLOW                   # (0.56: the caps light up 70 % less than they did)
			var a = maxf(0.3 + 0.2 * pow(sin(t * 5 + i), 2), lit) if lantern else lit
			if a <= 0:
				continue
			var mid: Vector2 = L["c"]
			var gx = x + (im.get_width() - mid.x if pr["flip"] else mid.x)
			if lantern:                              # (a soft light round the window, much stronger when lit)
				glow(c, gx, y + mid.y, 16 + 30 * lit, Color(0.49, 1, 0.94, 0.18 + 0.5 * lit))
			for pass_ in (2 if lit > 0 else 1):      # its own lit pixels over it, twice when lit: brighter still
				var mod = Color(1, 1, 1, a) if pass_ == 0 else Color(1.5, 1.5, 1.5, lit * 0.85)
				if shiver > 0 and not lantern:
					Ambient.sway_blit(c, L["tex"], x, y, pr["flip"], t * 7, i, 5 * shiver, 4, mod)
				else:
					blit(c, L["tex"], x, y, pr["flip"], mod)

## Hanging lianas as scenery, in the forest and the ruins, here and there along the way from the top of the
## screen, a little darker than what can be touched; chains in the dungeon, cables in the city.
func draw_hanging_vines(c: CanvasItem) -> void:
	if Art.hangs == null or not Art.meta.has("vines"):
		return
	var H: Dictionary = Art.meta["vines"]["hang"]
	var cam = run.cam / PIXEL
	var first = floori(cam / VINE_CELL) - 1
	var last = floori((cam + view_w) / VINE_CELL) + 1
	for i in range(first, last + 1):
		if h01(i, 17) > 0.42 or Game.biome_at(run, i * VINE_CELL * PIXEL) == Gulf.ID:   # (23/12: the Gulf has its own)
			continue
		var wx = i * VINE_CELL + roundf(h01(i, 19) * 70)
		var biome = Game.biome_at(run, wx * PIXEL)
		var which = floori(h01(i, 23) * int(H["n"]))
		var x = snap(wx - cam)
		var ln = float(H["len"][which])
		if biome == Game.SKY:
			continue                                 # (0.70) the heights: clouds only, no creepers
		if biome == 0:
			hang(c, Art.hangs, H, which, x, -2, i)
		elif biome == 3:
			hang_chain(c, x, -4, roundf(ln * 0.8), i, IRON["dim"])
		elif h01(i, 31) < 0.45:                      # (they hang low enough to show under the dark foliage along the top)
			sag_cable(c, x, 60 + roundf(h01(i, 37) * 70), -2, 24 + roundf(h01(i, 41) * 28), CABLE["dim"])
		else:
			hang_cable(c, x, -2, maxf(40, ln), i, CABLE["dim"])

## One of the hanging lianas, swaying a little from its top (drawn in slices).
func hang(c: CanvasItem, im: Texture2D, H: Dictionary, which: int, x: float, y: float, seed: float) -> void:
	var ln = float(H["len"][which])
	var w = float(H["w"])
	hang_bands(c, im, which * w, w, ln, x - floorf(w / 2), y, sin(t * 1.4 + seed) * 2.2, ln)

## The vines the gorilla travels along: a braided liana across the top of the frame, short lianas hanging
## from it; in the dungeon an iron chain, in the city a power cable. `k` slides them in from above.
func draw_vines(c: CanvasItem, k: float) -> void:
	var G: Texture2D = Art.tex.get("vine-garland")
	var Hn: Texture2D = Art.tex.get("vine-hang")
	if G == null or not Art.meta.has("vines"):
		return
	var H: Dictionary = Art.meta["vines"]["hang"]
	var cam = run.cam / PIXEL
	var dy = roundf((k - 1) * 50)
	var gw = float(G.get_width())
	var i = floori(cam / gw) - 1
	while i * gw - cam < view_w:
		var x0 = snap(i * gw - cam)
		var biome = Game.biome_at(run, (i * gw + gw / 2) * PIXEL)
		if biome == 3:
			chain_across(c, x0, x0 + gw, dy + 14, IRON["bright"])
		elif biome == 2:
			cable_across(c, x0, x0 + gw, dy + 14, i, CABLE["bright"])
		else:
			blit(c, G, x0, dy + 4, i % 2 != 0)
		for qq in 2:
			var which = floori(h01(i * 2 + qq, 81) * 2)
			var hx = x0 + roundf(gw * (0.2 + 0.55 * h01(i * 2 + qq, 83)))
			var ln = float(H["len"][which])
			if biome == 3:
				hang_chain(c, hx, dy + 17, roundf(ln * 0.8), i * 2 + qq, IRON["bright"])
			elif biome == 2:
				hang_cable(c, hx, dy + 17, roundf(ln * 0.8), i * 2 + qq, CABLE["bright"])
			elif Hn != null:
				hang(c, Hn, H, which, hx, dy + 14, i * 2 + qq)
		i += 1

# What hangs where there are no lianas: iron chains in the dungeon, power cables in the city, drawn pixel by
# pixel. Two shades of each: bright for what the gorilla holds, darker for mere scenery.
# IRON: outline, face of a link, its light edge, a link seen edge-on. CABLE: outline, sheath, its sheen, the LED.
const IRON := {"bright": [Color("#1a1024"), Color("#5c5a6c"), Color("#9a98aa"), Color("#7c7a8c")], "dim": [Color("#0d0a14"), Color("#34323f"), Color("#55536a"), Color("#45435a")]}
const CABLE := {"bright": [Color("#120c2c"), Color("#2a2f52"), Color("#5866a8"), Color("#5cf2e0")], "dim": [Color("#0a0718"), Color("#262b4a"), Color("#46508a"), Color("#3fd9e6")]}

## A chain hanging from (x, y), `ln` pixels long, swinging a little from its top, a hook or a ring at its end.
func hang_chain(c: CanvasItem, x: float, y: float, ln: float, seed: float, P: Array) -> void:
	var hook = h01(seed, 29) < 0.5
	var key = "chain:%d:%d:%s" % [ln, int(hook), P[1].to_html()]
	var painter = func(b) -> void: _chain_shape(b, 0, 0, ln, hook, P)
	var tex = _bake(key, Vector2i(14, int(ln) + 16), Vector2(7, 0), painter)
	hang_bands(c, tex, 0, 14, tex.get_height(), x - 7, y, sin(t * 1.1 + seed) * 1.8, ln)

## The chain at rest (baked once): links seen flat and edge-on in turn, then the hook or the ring.
func _chain_shape(c, x: float, y: float, ln: float, hook: bool, P: Array) -> void:
	var r = 0.0
	var k = 0
	while r < ln:
		var yy = y + r
		if k % 2 == 1:
			pr(c, x - 1, yy, 3, 7, P[0])
			pr(c, x, yy + 1, 1, 5, P[3])
		else:
			pr(c, x - 3, yy, 7, 7, P[0])
			pr(c, x - 2, yy + 1, 5, 5, P[1])
			pr(c, x - 1, yy + 2, 3, 3, P[0])
			pr(c, x - 2, yy + 1, 2, 1, P[2])
		r += 5
		k += 1
	var ex = x
	var ey = y + ln + 4
	if hook:                                         # a hook
		pr(c, ex - 1, ey, 3, 8, P[0])
		pr(c, ex, ey + 1, 1, 6, P[1])
		pr(c, ex - 5, ey + 6, 6, 3, P[0])
		pr(c, ex - 4, ey + 7, 4, 1, P[1])
		pr(c, ex - 6, ey + 2, 3, 6, P[0])
		pr(c, ex - 5, ey + 3, 1, 4, P[1])
		pr(c, ex - 5, ey + 3, 1, 1, P[2])
	else:                                            # a heavy ring
		for q in [[-2, 0, 5, 1], [-3, 1, 7, 1], [-4, 2, 9, 5], [-3, 7, 7, 1], [-2, 8, 5, 1]]:
			pr(c, ex + q[0], ey + q[1], q[2], q[3], P[0])
		for q in [[-2, 1, 5, 1], [-3, 2, 7, 5], [-2, 7, 5, 1]]:
			pr(c, ex + q[0], ey + q[1], q[2], q[3], P[1])
		pr(c, ex - 1, ey + 3, 3, 3, P[0])
		pr(c, ex - 2, ey + 1, 2, 1, P[2])
		pr(c, ex - 3, ey + 2, 1, 2, P[2])

## The chain across the top of the screen: big links lying flat and edge-on in turn.
func chain_across(c: CanvasItem, x0: float, x1: float, y: float, P: Array) -> void:
	var w = x1 - x0
	var painter = func(b) -> void: _chain_across_shape(b, 0, w, 0, P)
	var tex = _bake("chainx:%d:%s" % [w, P[1].to_html()], Vector2i(int(w) + 10, 11), Vector2(0, 5), painter)
	blit(c, tex, x0, y - 5)

func _chain_across_shape(c, x0: float, x1: float, y: float, P: Array) -> void:
	var x = x0
	var k = 0
	while x < x1:
		if k % 2 == 1:
			pr(c, x, y - 2, 10, 4, P[0])
			pr(c, x + 1, y - 1, 8, 2, P[3])
			pr(c, x + 1, y - 1, 8, 1, P[2])
		else:
			pr(c, x + 1, y - 5, 8, 1, P[0])
			pr(c, x, y - 4, 10, 8, P[0])
			pr(c, x + 1, y + 4, 8, 1, P[0])
			pr(c, x + 1, y - 4, 8, 8, P[1])
			pr(c, x + 3, y - 2, 4, 4, P[0])
			pr(c, x + 1, y - 4, 4, 1, P[2])
			pr(c, x + 1, y - 3, 1, 2, P[2])
		x += 7
		k += 1

## A cable hanging from (x, y), swinging a little, a plug with a blinking light at its end.
func hang_cable(c: CanvasItem, x: float, y: float, ln: float, seed: float, P: Array) -> void:
	var sheen = fposmod(seed * 4, 14)
	var painter = func(b) -> void: _cable_shape(b, 0, 0, ln, sheen, P)
	var tex = _bake("cable:%d:%d:%s" % [ln, roundi(sheen * 10), P[1].to_html()], Vector2i(8, int(ln) + 9), Vector2(3, 1), painter)
	var A = sin(t * 1.3 + seed) * 2
	hang_bands(c, tex, 0, 8, tex.get_height(), x - 3, y - 1, A, ln + 1)
	if sin(t * 3 + seed * 1.7) > -0.3:               # the plug's light blinks
		rect(c, x + roundf(A), y + ln + 3, 2, 1, P[3])

## The cable at rest (baked once): its sheath, a glint now and then, the plug.
func _cable_shape(c, x: float, y: float, ln: float, sheen: float, P: Array) -> void:
	var r = 0.0
	while r < ln:
		pr(c, x - 1, y + r, 4, 2, P[0])
		r += 2
	r = 0.0
	while r < ln:
		pr(c, x, y + r, 2, 2, P[1])
		if fposmod(r + sheen, 14) < 2:
			pr(c, x, y + r, 1, 2, P[2])
		r += 2
	var ey = y + ln
	pr(c, x - 2, ey - 1, 6, 8, P[0])
	pr(c, x - 1, ey, 4, 6, P[2])
	pr(c, x, ey + 1, 3, 5, P[1])

## A cable sagging between two points along the top of the screen.
func sag_cable(c: CanvasItem, x: float, span: float, y0: float, sag: float, P: Array) -> void:
	var painter = func(b) -> void: _sag_shape(b, span, sag, P)
	var tex = _bake("sag:%d:%d:%s" % [span, sag, P[1].to_html()], Vector2i(int(span) + 1, int(sag) + 5), Vector2(0, 1), painter)
	blit(c, tex, x, y0 - 1)

func _sag_shape(c, span: float, sag: float, P: Array) -> void:
	for k in int(span) + 1:
		var u = k / span
		pr(c, k, roundf(4 * sag * u * (1 - u)) - 1, 1, 4, P[0])
	for k in int(span) + 1:
		var u = k / span
		pr(c, k, roundf(4 * sag * u * (1 - u)), 1, 2, P[2] if k % 9 == 4 else P[1])

## The power cable across the top of the screen: a thick sheath, a clamp now and then with its light.
func cable_across(c: CanvasItem, x0: float, x1: float, y: float, seed: float, P: Array) -> void:
	var w = x1 - x0
	var painter = func(b) -> void: _cable_across_shape(b, w, P)
	var tex = _bake("cablex:%d:%s" % [w, P[1].to_html()], Vector2i(int(w), 10), Vector2(0, 4), painter)
	blit(c, tex, x0, y - 4)
	for at in [40.0, 150.0]:                         # the clamps' lights blink
		if sin(t * 4 + seed + at) > 0:
			rect(c, roundf(x0 + at), y, 1, 2, P[3])

func _cable_across_shape(c, w: float, P: Array) -> void:
	pr(c, 0, -2, w, 6, P[0])
	pr(c, 0, -1, w, 4, P[1])
	pr(c, 0, -1, w, 1, P[2])
	for at in [40.0, 150.0]:
		var cx = roundf(at)
		pr(c, cx - 3, -4, 7, 10, P[0])
		pr(c, cx - 2, -3, 5, 8, Color("#5c6280"))
		pr(c, cx - 2, -3, 5, 1, Color("#8a92b8"))

## An iron chain from (x, y) up to the top of the screen: links seen flat and edge-on in turn.
func chain(c: CanvasItem, x: float, y: float) -> void:
	var yy = y
	var k = 0
	while yy > -8:
		if k % 2 == 1:
			rect(c, x - 1, yy - 6, 3, 7, INK)
			rect(c, x, yy - 5, 1, 5, Color("#7c7a8c"))
		else:
			rect(c, x - 3, yy - 6, 7, 7, INK)
			rect(c, x - 2, yy - 5, 5, 5, Color("#5c5a6c"))
			rect(c, x - 1, yy - 4, 3, 3, INK)
			rect(c, x - 2, yy - 5, 2, 1, Color("#9a98aa"))
		yy -= 5
		k += 1

## What is left of the doorway once it has blown out: a ragged hole and rubble on the steps.
## The doorway blown open: a dark hole with ragged edges where the boulders were (the 0.50 temple's door,
## x 110 to 146 and y 148 to 204 of its pictures), and stones on the steps.
func draw_blast(c: CanvasItem, x: float) -> void:
	for s in [[254, 9, 10, 7, "#6b4a2e"], [268, 6, 7, 5, "#8a6440"], [280, 10, 12, 8, "#5a3c26"], [297, 5, 6, 4, "#6b4a2e"], [310, 8, 9, 6, "#8a6440"], [262, 14, 6, 4, "#7bd13c"]]:
		rect(c, x + s[0] - 1, GN - s[1] - 1, s[2] + 2, s[3] + 2, INK)
		rect(c, x + s[0], GN - s[1], s[2], s[3], Color(s[4]))

## (0.84) The lava floor's pieces are drawn with this modulate: the back layer's shader (lava_layer.gdshader)
## knows them by it (no other draw has a red of 2) and makes their lava alive.
const LAVA_MARK := Color(2, 1, 1, 1)
var lava_fx := LavaFx.new()
var lava_t := -1.0

## (0.84) What lives over the lava floor (lava_fx.gd), stepped by the drawing's own clock.
func _lava_life(c: CanvasItem, cam: float) -> void:
	var dt = clampf(t - lava_t, 0.0, 0.1) if lava_t >= 0 else 0.0
	lava_t = t
	if dt > 0:
		lava_fx.step(dt, cam, view_w, func(wx: float) -> float: return lava_top(wx - cam))
	lava_fx.draw(c, cam)

## (0.84) The lava's surface (screen y) at screen x, -1 where there is no lava (its piece's crust, off the floor).
func lava_top(x: float) -> float:
	var G: Dictionary = Art.scene[Game.biome_at(run, (run.cam / PIXEL + x) * PIXEL)]["ground"]
	if not G.get("lava", false):
		return -1.0
	var pos = fposmod(run.cam / PIXEL + x, G["len"])
	for g in G["pieces"]:
		if pos >= g["x"] and pos < g["x"] + g["w"]:
			var v: int = g["tops"][int(pos - g["x"])]
			return -1.0 if v < 0 else floor_px(x) - float(G["top"]) + v
	return -1.0

## The floor follows the path's relief: every column of every piece sits at the height floor_at gives,
## with plain earth underneath down to the bottom of the picture. Only x0..x1 is drawn.
func draw_ground(c: CanvasItem, G: Dictionary, x0: float, x1: float, bottom: float, y0: float = -400.0, y1: float = 800.0) -> void:
	var L: float = G["len"]
	if L <= 0 or x1 <= x0:
		return
	var cam = run.cam / PIXEL
	var clip = Rect2(x0, y0, x1 - x0, y1 - y0)       # (0.83: and between two heights, for the floors' ragged meeting)
	var top: float = G["top"]
	var soil: Color = G["soil"]
	var mod = LAVA_MARK if G.get("lava", false) else Color.WHITE   # (0.84) alive, by the layer's shader
	var base = -fposmod(cam, L)
	while base < x1:
		for g in G["pieces"]:
			var px = snap(base + g["x"])
			var w: int = g["w"]
			var h: float = g["h"]
			if px >= x1 or px + w <= x0:
				continue
			# Columns standing at the same height are drawn as one block: on the flat, which is nearly
			# everywhere, a whole piece goes down in a single call instead of one per column.
			var a = maxi(0, floori((x0 - px) / SLICE) * SLICE)
			_ti = -1
			var ya = 0.0
			var has_ya = false
			var k = a
			while true:
				var out = k >= w or px + k >= x1
				var y = 0.0
				if not out:
					y = n(_floor_from((cam + px + k + mini(SLICE, w - k) / 2.0) * PIXEL)) - top
					if has_ya and y == ya:
						# on a flat stretch of the outline: straight to the first column past its end
						var T: Array = run.terrain
						if _ti + 1 < T.size() and T[_ti].y == T[_ti + 1].y:
							var end_x = T[_ti + 1].x / PIXEL - cam - px
							k = maxi(k + SLICE, ceili((end_x - SLICE / 2.0) / SLICE) * SLICE)
						elif _ti + 1 >= T.size():
							k = maxi(k + SLICE, w)
						else:
							k += SLICE
						continue
				if has_ya:
					var cw = float(mini(k, w) - a)
					var x = px + a
					region_clip(c, g["tex"], Rect2(a, 0, cw, h), Rect2(x, ya, cw, h), clip, false, mod)
					# under a raised stretch: the earth of the piece's lower half again, as often as needed
					var yy = ya + h - 1
					while yy < VH + lift:            # (0.68: lower still while the world is lifted)
						region_clip(c, g["tex"], Rect2(a, h - EARTH - 2, cw, EARTH), Rect2(x, yy, cw, EARTH), clip, false, mod)
						yy += EARTH
					if ya + h < bottom and ya + h >= VH + lift:
						var fill = Rect2(x, ya + h, cw, bottom - ya - h).intersection(clip)
						if fill.has_area():
							c.draw_rect(fill, soil)
				if out:
					break
				a = k
				ya = y
				has_ya = true
				k += SLICE
		base += L

# ---------- the hero ----------
# He is not a sheet of poses but loose pieces: a body, two fists, two shoes. Where each one is comes from
# a formula, so he moves as smoothly as the screen refreshes, at any speed.

## drawImage for the hero's pieces, which have a finer version: in the original's own pixels.
func put(c: CanvasItem, name: String, x: float, y: float, mod: Color = Color.WHITE) -> void:
	var base: Texture2D = Art.tex.get(name)
	if base == null:
		return
	var fine: Texture2D = Art.hi.get(name, base)
	c.draw_texture_rect(fine, Rect2(x, y, base.get_width(), base.get_height()), false, mod)

func put_region(c: CanvasItem, name: String, s_x: float, s_y: float, sw: float, sh: float, dx: float, dy: float, dw: float, dh: float) -> void:
	var base: Texture2D = Art.tex.get(name)
	if base == null:
		return
	var fine: Texture2D = Art.hi.get(name)
	var k = HI_K if fine != null else 1.0
	c.draw_texture_rect_region(fine if fine != null else base, Rect2(dx, dy, dw, dh), Rect2(s_x * k, s_y * k, sw * k, sh * k))

## 0.49: what follows is drawn SIZE bigger round (ax, ay) (its feet, its middle), until unbig().
func big(c: CanvasItem, ax: float, ay: float) -> void:
	c.draw_set_transform_matrix(Transform2D(0, Vector2(ax, ay)).scaled_local(Vector2(SIZE, SIZE)).translated_local(Vector2(-ax, -ay)))

func unbig(c: CanvasItem) -> void:
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## An image centred on a point, turned by `rot` (radians, clockwise), inside the transform `xf`.
func part(c: CanvasItem, xf: Transform2D, name: String, cx: float, cy: float, rot: float, mod: Color = Color.WHITE) -> void:
	var base: Texture2D = Art.tex.get(name)
	if base == null:
		return
	var w = float(base.get_width())
	var h = float(base.get_height())
	if rot == 0:
		c.draw_set_transform_matrix(xf)
		put(c, name, snap(cx - w / 2), snap(cy - h / 2), mod)
	else:
		c.draw_set_transform_matrix(xf.translated_local(Vector2(cx, cy)).rotated_local(rot))
		put(c, name, -w / 2, -h / 2, mod)

## One shoe of the run: half a turn in the air swinging forward, half a turn on the floor going back.
func stride(th: float) -> Dictionary:
	var up = maxf(0, sin(th))
	return {"x": -1 - 8 * cos(th), "y": -4.5 - 6 * up, "r": 0.5 * sin(2 * th) if up > 0 else 0.0}

## (19/12) « Sans faute ! »: a leaf for each section crossed without a blow, going round him at his waist, smaller and
## darker behind him; three of them: the shield, quicker, in a green light. Lost, they fly off and fall.
const LEAF_RX := 27.0                  # art pixels: the ring's half width...
const LEAF_RY := 7.0                   # ... its half height (seen from a little above)
const LEAF_MID := 21.0                 # ... and its middle, over his feet

func _draw_leaves(c: CanvasItem, front: bool) -> void:
	var tx: Texture2D = Art.tex.get("leaf")
	if tx == null or run.leap != null or run.dead:
		return
	var x = n(run.sx)
	var y = n(run.p.y) - LEAF_MID
	var gone = run.t - run.leaf_off
	if front and gone < 0.8:                         # scattered: thrown out, then falling, fading
		for i in run.leaf_lost:
			var a = TAU * i / maxi(1, run.leaf_lost) + 0.6
			var lx = x + cos(a) * (LEAF_RX + 70.0 * gone) - 60.0 * gone * gone
			var ly = y + sin(a) * 18.0 * minf(1.0, gone * 4.0) - 30.0 * gone + 95.0 * gone * gone
			_leaf(c, tx, lx, ly, floori(gone * 14 + i) % 4, 1.0, Color(1, 1, 1, clampf((0.8 - gone) * 3.0, 0, 1)))
	if run.leaves == 0:
		return
	var full = run.leaves >= Game.LEAF_FULL
	var fresh = clampf((run.t - run.leaf_t) / 0.45, 0.0, 1.0)   # the new one comes in from far out
	if full and not front:
		glow(c, x, y, 36 + sin(t * 5) * 2 + 16 * (1.0 - fresh), Color(0.62, 1, 0.35, 0.34))
	var turn = t * (4.2 if full else 2.6)
	for i in run.leaves:
		var a = turn + TAU * i / Game.LEAF_FULL
		if (sin(a) > 0) != front:
			continue
		var out = 1.0 + (2.2 * pow(1.0 - fresh, 2) if full or i == run.leaves - 1 else 0.0)
		var near = 0.5 + 0.5 * sin(a)                # 0 right behind him, 1 right before him
		_leaf(c, tx, x + cos(a) * LEAF_RX * out, y + sin(a) * LEAF_RY * out, floori(t * 5 + i * 1.7) % 4, 1.0, Color(1, 1, 1).darkened(0.35 * (1.0 - near)))

## (19/12) The carnivorous plant, `d` art pixels ahead of him: it breathes, opens as he comes, snaps shut right under
## him, chews, then opens again.
func _snap_frame(o, d: float) -> int:
	var since = run.t - o.snap_t
	if o.snap_t > 0 or o.touch:
		return 3 if since < 0.04 or (since > 0.3 and since < 0.4) else (4 if since < 0.62 else 0)
	if d < 120 and run.p.y > o.y - Game.FLOOR_H:
		return 2 if d < 80 else 1
	return 1 if sin(t * 3.4 + o.x) > 0.35 else 0

func _leaf(c: CanvasItem, tx: Texture2D, x: float, y: float, k: int, s: float, col: Color) -> void:
	var w = tx.get_height()
	region(c, tx, k * w, 0, w, w, snap(x - w * s / 2), snap(y - w * s / 2), w * s, w * s, col)

func _draw_hero_layer(c: CanvasItem) -> void:
	if run == null or not Art.ready or (run.dead and not show_dead and not planted()) or run.spectating or (bare and (bare_pygmies or bare_mount != "")):
		return
	if bare and pif_only:                            # (0.79) Skins: P.I.F. alone, in the middle
		_draw_pif(c)
		return
	if run.leap != null and not run.leap.planted and run.leap.come >= 0 and run.caught == null and not (run.dead and not show_dead):
		_draw_guards_coming(c)                       # (0.85) the pygmies already on their way while he flies
	if run.caught != null:                           # Histoire: caught by the guards
		draw_capture(c)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if run.bubble:                                   # coop: fallen, floating after the partner
		draw_hero(c, null, run.p, sx(run.bubble_pos.x))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		bubble(c, run.bubble_pos)
		return
	_hero_fx(c, run.p)                               # (0.58) the urns' effects: trail, jump's burst
	_draw_pif(c)                                     # (0.77) P.I.F., behind his shoulder
	_draw_leaves(c, false)                           # (19/12) the leaves going round him: the far half...
	_draw_grip(c)                                    # (23/12) the liana he hangs from
	draw_hero(c, seat)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_leaves(c, true)                            # ... and the near one
	draw_brachiate_front(c)                          # (0.87) the gorilla's near arm, on our side of him
	_fall_fx(c)                                      # (0.58) ... and his fall staged
	if not run.emote_me.is_empty():                  # (0.58) for two: what I just said, over me
		_say_bubble(c, run.emote_me, n(run.sx), n(run.p.y) - 58)

## (0.77) P.I.F., his companion (reglages/dialogues.txt): a little high-tech glider that only floats near iron, so
## always by the iron plate in his backpack: behind his shoulder, a little late on him (eased), bobbing, a few
## blue sparks under its coil. assets/img/pif.png: square pictures side by side (one, or a hover loop).
const PIF_AT := Vector2(-28, -56)     # where it floats, from his feet (art pixels, before SIZE)
const PIF_FPS := 12.0                  # (0.78) its moves, frames a second
var pif_pos := Vector2(NAN, NAN)
var pif_t := 0.0
var pif_anim := ""                     # (0.78) the move it is making ("" still), since pif_anim_t0
var pif_anim_t0 := 0.0
var pif_look := 9.0                    # when it next looks behind them
var pif_mood := ""                     # a mood held a moment (worried when Pépito is hurt), until pif_mood_end
var pif_mood_end := 0.0
var face_hold := ""                    # (0.78) Pépito's face held a moment (surprised when hurt), until face_end
var face_end := 0.0

## (0.78) A move of P.I.F. (assets/img/pif.png: tools/make_pif.py, meta.json « pif »): each starts and ends on
## its still picture, so any follows any.
func pif_play(name: String) -> void:
	pif_anim = name
	pif_anim_t0 = t
	pif_look = t + 11.0 + fmod(t * 7.3, 7.0)

## What a run's events do to their faces (main.gd, each event of the frame).
func react(ev: String) -> void:
	if run == null:
		return
	match ev:
		"hurt":
			face_hold = "surpris"
			face_end = t + 0.7
			pif_play("sursaute")
			pif_mood = "inquiet"
			pif_mood_end = t + 1.8
		"dash":
			face_hold = "concentre"
			face_end = t + 0.9
			pif_play("fonce")
		"graze":                                     # (12/12) a near miss: he grins
			face_hold = "rieur"
			face_end = t + 0.6
		"relic":
			pif_mood = "surpris"
			pif_mood_end = t + 1.5
		"say":
			if run.who == "P.I.F." and run.say_face == "":
				pif_play("retourne")                 # (it turns to say it, unless it has a face to make)
		"dir":                                       # (0.82) a line on the way: P.I.F. jumps as it shouts
			if not run.dir_line.is_empty() and run.dir_line["who"] == "P.I.F." and run.dir_line["face"] == "surpris":
				pif_play("sursaute")

## (0.82) Histoire: the line said on the way (Game.dir_update), over whoever says it, no box behind it: the
## letters outlined, in his colour (Pépito green, P.I.F. violet), on two rows when long; it pops in and fades out.
const DIR_SIZE := 10                   # its letters (art pixels)
const DIR_ROW := 24                    # letters a row at most
const DIR_CLEAR := 26.0                # how far it steps up when a word pops over him
var dir_up := 0.0
const DIR_COL := {"Pépito": Color("#8ee04a"), "P.I.F.": Color("#c3a6ff"), "Pointu": Color("#7fd8ff"), "Chef Massue": Color("#7fd8ff")}

## A line cut in rows of DIR_ROW letters at most; a « ! », « ? », « : » or « » » never alone at the start of one.
static func dir_rows(text: String) -> Array:
	var words: Array = []
	for w in text.split(" ", false):
		if not words.is_empty() and (w in ["!", "?", "!!", "!!!", "?!", ":", ";", "»"] or words[-1] == "«"):
			words[-1] += " " + w
		else:
			words.append(w)
	var rows: Array = [""]
	for w in words:
		if rows[-1] != "" and (rows[-1] + " " + w).length() > DIR_ROW:
			rows.append(w)
		else:
			rows[-1] = (rows[-1] + " " + w).strip_edges()
	return rows

func _draw_dir(c: CanvasItem) -> void:
	var l: Dictionary = run.dir_line
	if l.is_empty() or sign_font == null:
		return
	var age = float(l["age"])
	var a_ = minf(1.0, age / 0.12) * clampf((float(l["dur"]) - age) / 0.2, 0.0, 1.0)
	var rows = dir_rows(str(l["text"]))
	var x: float
	var y: float
	if l["who"] == "P.I.F." and not is_nan(pif_pos.x):
		x = pif_pos.x
		y = pif_pos.y - 16
	elif l["who"] in Game.DIR_GUARDS and run.guards.size() == 2:   # (23/12) the guards, from behind him
		var g = run.guards[Game.DIR_GUARDS.find(l["who"])]
		x = sx(g.x)
		y = (n(g.y) - 34) if g.get("glide", false) else floor_px(x) - 62
	else:
		x = n(run.sx) + 2
		y = n(run.p.y) - 62
	y -= (rows.size() - 1) * (DIR_SIZE + 2) + 4.0 * (1.0 - minf(1.0, age / 0.15))
	dir_up = move_toward(dir_up, 0.0 if run.pops.is_empty() else DIR_CLEAR, 3.0)   # (23/12) over « Frôlé ! », « Sans faute ! »...
	y -= dir_up
	var col: Color = DIR_COL.get(str(l["who"]), Color.WHITE)
	col.a = a_
	for i in rows.size():
		var w = sign_font.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, DIR_SIZE).x
		var cx = clampf(x, w / 2 + 4, view_w - w / 2 - 4)   # (never off the screen's edges)
		var yy = maxf(86.0 if run.gulf and run.gulf_grabs < 4 else HUD_CLEAR - 8.0, y) + i * (DIR_SIZE + 2)   # (23/12: under the Gulf's first words)
		if a_ < 1.0:
			_label_fade(c, rows[i], cx, yy, col, DIR_SIZE)
		else:
			label(c, rows[i], cx, yy, col, false, true, DIR_SIZE)

## label(), fading: its outline as faint as its letters.
func _label_fade(c: CanvasItem, text: String, x: float, y: float, col: Color, size: int) -> void:
	var w = sign_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x0 = snap(x - w / 2)
	var base = snap(y) + size - 1
	var o_ = 1 if size <= 8 else 2
	var ink = Color("#1a1024")
	ink.a = col.a
	for o in [Vector2(-o_, 0), Vector2(o_, 0), Vector2(0, -o_), Vector2(0, o_), Vector2(-o_, -o_), Vector2(o_, o_), Vector2(-o_, o_), Vector2(o_, -o_)]:
		c.draw_string(sign_font, Vector2(x0, base) + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	c.draw_string(sign_font, Vector2(x0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

## P.I.F.'s mood now: the one of its line, a moment's, or bored.
func pif_face() -> String:
	if run.saying != "" and run.who == "P.I.F.":
		return run.say_face if run.say_face != "" else "sarcastique"
	if not run.dir_line.is_empty() and run.dir_line["who"] == "P.I.F.":   # (0.82) its line on the way
		return run.dir_line["face"] if run.dir_line["face"] != "" else "sarcastique"
	if t < pif_mood_end:
		return pif_mood
	if run.leap != null:
		return "abattu"
	if run.p.flying:
		return "inquiet"
	return "blase"

## Pépito's face now (hero-eyes.png, meta.json rig.body.eyes.names).
func hero_face(me: bool, p, leap) -> String:
	if leap != null:
		return "sonne"
	if not me:
		return "ferme" if fmod(t + 1.9, 4.7) < 0.13 else "determine"
	if run.saying != "" and run.who == "Pépito" and run.say_face != "":
		return run.say_face
	if not run.dir_line.is_empty() and run.dir_line["who"] == "Pépito" and run.dir_line["face"] != "":
		return run.dir_line["face"]                  # (0.82) his line on the way
	if spit_at != null:
		return "concentre"
	if t < face_end:
		return face_hold
	if run.dash.t > 0:
		return "concentre"
	if p.flying:
		return "rieur"
	return "ferme" if fmod(t, 4.7) < 0.13 else "determine"

## His eyes: the window of his face with that expression, over the body's picture (x0, y0: its top left).
func _hero_eyes(c: CanvasItem, B: Dictionary, x0: float, y0: float, face: String) -> void:
	var E = B.get("eyes")
	if E == null or not Art.tex.has("hero-eyes"):
		return
	var names: Array = Art.meta["rig"]["body"]["eyes"]["names"]
	var i = maxi(0, names.find(face))
	var w = float(E["w"])
	var h = float(E["h"])
	put_region(c, "hero-eyes", i * w, float(E["row"]) * h, w, h, x0 + float(E["x"]), y0 + float(E["y"]), w, h)

func _draw_pif(c: CanvasItem) -> void:
	var tex: Texture2D = Art.tex.get("pif")
	if tex == null or run == null:
		return
	var dt = clampf(t - pif_t, 0.0, 0.1)
	pif_t = t
	var hx = n(run.sx)
	if run.p.ball != null and run.p.ball.tube != 0:
		hx += n(run.p.bdx)
	var hy = n(run.p.y) - (18.0 if seat != null else 0.0)
	var target = Vector2(hx, hy) + (Vector2(0, -40) if pif_only else PIF_AT * SIZE)
	if is_nan(pif_pos.x) or pif_pos.distance_to(target) > 160:
		pif_pos = target
	pif_pos = pif_pos.lerp(target, 1.0 - exp(-dt * 9.0))
	var P: Dictionary = Art.meta.get("pif", {})
	var fh = float(P.get("frame", tex.get_height()))
	var f = 0                                        # (0.78) still, or a move of the sheet (fonce, sursaute, retourne)
	if pif_only and pif_anim == "":                  # (0.79) Skins: each move for 2 s, one after the other, again and again
		pif_play(["fonce", "sursaute", "retourne"][int(t / 2.0) % 3])
	elif pif_anim == "" and t > pif_look:            # now and then he looks behind them, and comes back
		pif_play("retourne")
	if pif_anim != "" and P.has("anims"):
		var span: Array = P["anims"].get(pif_anim, [0, 0])
		var k = int((t - pif_anim_t0) * PIF_FPS)
		if k > int(span[1]) - int(span[0]):
			pif_anim = ""
		else:
			f = int(span[0]) + k
	var cx = snap(pif_pos.x)
	var cy = snap(pif_pos.y + sin(t * 3.1) * 1.6)
	big(c, cx, cy)
	put_region(c, "pif", f * fh, 0, fh, fh, cx - fh / 2, cy - fh / 2, fh, fh)
	if f == 0 and P.has("face") and Art.tex.has("pif-faces"):   # his mood, on his visor's screen
		var F: Array = P["face"]
		var i = (P["faces"] as Array).find(pif_face())
		if i > 0:
			put_region(c, "pif-faces", i * float(F[2]), 0, F[2], F[3], cx - fh / 2 + float(F[0]), cy - fh / 2 + float(F[1]), F[2], F[3])
	unbig(c)
	for i in 3:                                      # the coil's sparks, falling a little and gone
		var k = fmod(t * 2.3 + i * 0.37, 1.0)
		rect(c, snap(cx - 4 + i * 4 + sin(t * 17 + i) * 1.5), snap(cy + 12 * SIZE + k * 5), 1, 1, Color(0.55, 0.85, 1, 0.9 * (1 - k)))

# The partner is Pépito too, his colours turned round the wheel: green leaves go orange, the teal scarf gold.
const MATE_SHADER := """
shader_type canvas_item;
uniform float hue = 0.72;
vec3 to_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 h = to_hsv(c.rgb);
	h.x = fract(h.x + hue);
	COLOR = vec4(to_rgb(h), c.a);
}
"""

## Coop: the partner, in his pose, where he was a few hundredths of a second ago (Coop.view: smooth whatever
## the network does); in his bubble when he has fallen.
func _draw_mate_layer(c: CanvasItem) -> void:
	if run == null or not Art.ready or run.mate == null:
		return
	var m: Dictionary = run.mate_view if run.mate_view != null and not run.mate_view.is_empty() else run.mate
	var x = sx(float(m.get("x", 0.0)))
	if x < -60 or x > view_w + 60:
		return
	var mp = Game.Player.new()
	mp.y = float(m.get("y", Game.GROUND))
	mp.vy = float(m.get("vy", 0.0))
	mp.ground = bool(m.get("g", true))
	mp.flying = bool(m.get("f", false))
	mp.phase = float(m.get("ph", 0.0))
	if run.mate.get("b", false):
		mp.y = run.mate_bubble.y + 40
		draw_hero(c, null, mp, sx(run.mate_bubble.x))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		bubble(c, run.mate_bubble)
		return
	draw_hero(c, null, mp, x)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not run.emote_mate.is_empty():                # (0.58) what he just said, over him
		_say_bubble(c, run.emote_mate, x, n(mp.y) - 58)

## The race for four: the i-th of the others, where he was a moment ago (race.gd: smooth whatever the
## network does). Fallen, he is not drawn (his name stays on the board of places).
func _draw_ghost(c: CanvasItem, i: int) -> void:
	if run == null or not Art.ready or i >= run.rivals.size():
		return
	var m: Dictionary = run.rivals[i]
	if m.get("out", false) and int(m.get("lp", 0)) == 0:
		return                                       # (0.57: one who fell is seen falling, then planted)
	var x = sx(float(m.get("x", 0.0)))
	if x < -60 or x > view_w + 60:
		return
	var mp = Game.Player.new()
	mp.y = float(m.get("y", Game.GROUND))
	mp.vy = float(m.get("vy", 0.0))
	mp.ground = bool(m.get("g", true))
	mp.flying = bool(m.get("f", false))
	mp.phase = float(m.get("ph", 0.0))
	mp.roll = float(m.get("ro", 0.0))
	var lp = int(m.get("lp", 0))
	var lf = null
	if lp > 0:                                       # (0.57) his fall: tumbling, then head first in the ground
		lf = Game.Leap.new()
		lf.planted = lp == 2
	draw_hero(c, null, mp, x, lf)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## Their names over the ghosts, in their colours; one out of sight: his name at that edge, with how far.
func _draw_rival_names(c: CanvasItem) -> void:
	for m in run.rivals:
		if m.get("out", false):
			continue
		var col: Color = Race.COLOURS[int(m.get("k", 1)) % Race.COLOURS.size()]
		var name: String = str(m.get("name", "?")).to_upper().left(10)
		var x = sx(float(m.get("x", 0.0)))
		var y = n(float(m.get("y", Game.GROUND))) - 52
		var gap = roundi((float(m.get("x", 0.0)) - (run.cam + run.sx)) / Game.PPM)
		if x < 4:
			label(c, "< %s %d M" % [name, absi(gap)], 4, 60, col, false)
		elif x > view_w - 4:
			label(c, "%s +%d M >" % [name, gap], view_w - 4, 60, col, true)
		else:
			label(c, name, x, y, col, false, true)

## 0.55, the Affrontement: everyone's bet, top right: « LÉO 500 SUR TOI », mine in gold, the fallen in grey.
func _draw_race_board(c: CanvasItem) -> void:
	var x1 = view_w - 6
	var y = 22.0
	rect(c, x1 - 150, y - 3, 150, 10 * run.board.size() + 4, Color(0.09, 0.11, 0.2, 0.72))
	for e in run.board:
		var col: Color = Color("#8a93a8") if e["out"] else (Color("#ffd35c") if e["me"] else e["colour"])
		label(c, str(e["name"]), x1 - 146, y, col)
		label(c, str(e.get("bet", "")), x1 - 3, y, col, true)
		y += 10

## A line of the pixel typeface, outlined in dark: at x (left, right or centre), y its top.
func label(c: CanvasItem, text: String, x: float, y: float, col: Color, right: bool = false, centre: bool = false, size: int = 8, alpha: float = 1.0) -> void:
	var w = sign_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x0 = snap(x - w if right else (x - w / 2 if centre else x))
	var base = snap(y) + size - 1
	var o_ = 1 if size <= 8 else 2                   # (a bigger line: a thicker outline)
	var ink = Color(26 / 255.0, 16 / 255.0, 36 / 255.0, alpha)   # (#1a1024)
	for o in [Vector2(-o_, 0), Vector2(o_, 0), Vector2(0, -o_), Vector2(0, o_), Vector2(-o_, -o_), Vector2(o_, o_), Vector2(-o_, o_), Vector2(o_, -o_)]:
		c.draw_string(sign_font, Vector2(x0, base) + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	c.draw_string(sign_font, Vector2(x0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, col.a * alpha))

## (12/12) The words rising over him (Game.pop: « Frôlé ! », « Sans faute ! »): white the first instant, then their
## colour; up a few pixels, eased; fading their last third. Over everything, by his head.
const POP_ABOVE := 58.0                # art pixels over his feet (clear of his hair)
const POP_RIGHT := 10.0                # ... and ahead of him (P.I.F. floats behind his shoulder)
const HUD_CLEAR := 36.0                 # (23/12) never over the coins and the metres, up in the vines
const POP_RISE := 12.0                 # ... and how far up it goes

func _draw_pops(c: CanvasItem) -> void:
	if run.pops.is_empty() or run.dead:
		return
	for q in run.pops:
		var u = clampf(float(q["t"]) / float(q["life"]), 0.0, 1.0)
		var up = POP_RISE * (1.0 - pow(1.0 - u, 3))
		var y = maxf(HUD_CLEAR, n(run.p.y) - POP_ABOVE + float(q["dy"]) - up)
		var col: Color = q["col"]
		if float(q["t"]) < 0.07:
			col = Color.WHITE
		var a = clampf((1.0 - u) * 3.0, 0.0, 1.0)
		label(c, str(q["text"]), n(run.sx) + POP_RIGHT, y, col, false, true, int(q["size"]), a)

## 0.48: a wooden board on a post at a friend's record (his own: a stone one, in gold).
const SIGN_FONT := 10                  # (0.70) the signs' letters, bigger (they were 8)
const SIGN_BIG := 16                   # (0.72) on the planks of « panneau B »: the typeface's own pixels, twice

func _draw_signs(c: CanvasItem) -> void:
	for sg in run.signs:
		if sg["x"] == INF:
			continue
		var x = sx(float(sg["x"]))
		if x < -60 or x > view_w + 60:
			continue
		var own: bool = sg["own"]
		var tier = int(sg.get("tier", -1))
		var style: Dictionary = Skins.fx("sign") if own else Skins.skin(str(sg.get("look", ""))).get("fx", {})   # (0.58)
		var board: Texture2D = Art.tex.get("sign-board")    # (0.72) « panneau B »: two mossy planks, stretched by
		var planks = board != null and tier < 0 and style.is_empty()   # their middle (the skins keep their colours)
		var fs = SIGN_BIG if planks else SIGN_FONT
		if not sg.has("lines") or int(sg.get("fs", 0)) != fs:   # (its lines and their widths, measured once)
			if tier >= 0:                            # (0.58) a tier of the Course du jour
				sg["lines"] = [str(sg["name"]).to_upper(), "%d M" % int(sg["d"])]
			else:
				sg["lines"] = ["TOI"] if own else [str(sg["name"]).to_upper().left(12)]   # (0.70) the pseudo only
			sg["widths"] = sg["lines"].map(func(l): return sign_font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			sg["fs"] = fs
		var lines: Array = sg["lines"]
		var wood = Color("#9aa0b8") if own else Color("#8a5a2b")
		var dark = Color("#2a2a3a") if own else Color("#2a160a")
		var lite = Color("#c9cde0") if own else Color("#b07a3e")
		var ink = Color()
		if tier >= 0:
			wood = Color(Daily.TIER_COLOURS[tier]).darkened(0.25)
			dark = Color(Daily.TIER_COLOURS[tier]).darkened(0.75)
			lite = Color(Daily.TIER_COLOURS[tier])
			ink = Color("#fff8e6")
		elif not style.is_empty():
			wood = Color(style["wood"])
			dark = Color(style["dark"])
			lite = Color(style["lite"])
			ink = Color(style["ink"])
		var w = ceilf(sg["widths"].max()) + 10
		var h = float(SIGN_FONT) * lines.size() + 6
		if planks:
			w = maxf(float(board.get_width()), ceilf(sg["widths"].max()) + 26)
			h = float(board.get_height())
			dark = Color("#1b1a0e")
		var gy = floor_px(x)
		var top = snap(gy - 26 - h)
		var post_end = VH + lift + 4                 # (0.70) the post down to the bottom of the screen: never flying
		rect(c, snap(x) - 2, top + h - 6, 4, post_end - top - h + 7, Color("#1b1a0e") if planks else dark)   # the post
		rect(c, snap(x) - 1, top + h - 6, 2, post_end - top - h + 6, Color("#4a3a1c") if planks else (Color("#5a3a1a") if not own else Color("#6d6f86")))
		# (0.72) alive: it sways a little in the wind; as he runs past it, it shakes and drops a few leaves
		var hx = n(run.sx)
		if not sg.has("hit") and x <= hx + 6 and x > hx - 30:
			sg["hit"] = t
		var since = t - float(sg.get("hit", -9.0))
		var rot = 0.014 * sin(t * 1.7 + float(sg["x"]) * 0.01)
		if since >= 0 and since < 2.5:
			rot += 0.16 * exp(-2.6 * since) * sin(since * 16)
		c.draw_set_transform(Vector2(snap(x), top + h - 3), rot, Vector2.ONE)
		var x0 = -roundf(w / 2)
		var y0 = 3 - h
		if planks:
			_sign_planks(c, board, x0, y0, w)
		else:
			rect(c, x0 - 1, y0 - 1, w + 2, h + 2, dark)                         # the board
			rect(c, x0, y0, w, h, wood)
			rect(c, x0, y0, w, 1, lite)
			rect(c, x0, y0 + h - 2, w, 1, dark.lerp(wood, 0.5))
		for i in lines.size():
			var col = Color("#ffd35c") if own else (Color("#fff8e6") if i == 1 else Color("#ffe9a0"))
			if ink != Color():
				col = ink
			var base = y0 + 3 + SIGN_FONT * i + SIGN_FONT - 2
			if planks:                               # (one line, its capitals in the middle of the planks)
				base = y0 + roundf((h + fs * 0.62) / 2.0)
			var at = Vector2(-roundf(float(sg["widths"][i]) / 2), base)
			for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:   # (0.70) outlined: readable
				c.draw_string(sign_font, at + o, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dark)
			c.draw_string(sign_font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		var corner = Vector2(snap(x) + w / 2 - 8, top + 3)   # the moss's corner: a leaf now and then, more when shaken
		for k in 6:
			var u: float
			if since >= 0 and since < 1.6:
				u = since / 1.6 + k * 0.04
			elif k == 0:
				u = fmod(t * 0.22 + float(sg["x"]) * 0.003, 1.0) * 2.5
			else:
				continue
			if u > 1.0:
				continue
			var lx = corner.x - k * 5 + sin(u * 9 + k) * 5 + u * 10
			var ly = corner.y + u * (gy - corner.y + 4)
			rect(c, snap(lx), snap(ly), 2, 1, Color("#7fc23a", 1 - u * 0.6))
			rect(c, snap(lx) + (1 if floori(u * 12 + k) % 2 == 0 else -1), snap(ly) + 1, 2, 1, Color("#4e8a22", 1 - u * 0.6))

## (0.72) The record sign's board of planks, `w` wide from (x0, y0): its two ends as they are, its middle repeated.
const SIGN_CAP := 14
func _sign_planks(c: CanvasItem, board: Texture2D, x0: float, y0: float, w: float) -> void:
	var bw = board.get_width()
	var bh = board.get_height()
	var mid = bw - 2 * SIGN_CAP
	region(c, board, 0, 0, SIGN_CAP, bh, x0, y0, SIGN_CAP, bh)
	var x = x0 + SIGN_CAP
	var end = x0 + w - SIGN_CAP
	while x < end:
		var piece = minf(mid, end - x)
		region(c, board, SIGN_CAP, 0, piece, bh, x, y0, piece, bh)
		x += piece
	region(c, board, bw - SIGN_CAP, 0, SIGN_CAP, bh, end, y0, SIGN_CAP, bh)

# ---------- 0.58: the urns' effects (Skins.fx) ----------
var fx_pts: Array = []        # bits of the trail and of the jump's burst: {x, y (game units), vx, vy, t0, life, col, shape}
var fx_ground := true
var fx_next := 0.0
var fall_t0 := -1.0

## His trail as he runs on the ground, the burst of his jump as he leaves it; then all the bits, fading.
func _hero_fx(c: CanvasItem, p) -> void:
	var tr = Skins.fx("trail")
	var jp = tr                                      # (0.79) his jump's burst: the trail's own (« Saut et traînée sont identiques »)
	var wx = run.cam + run.sx
	var free = run.leap == null and run.mount == null and not p.flying and p.ball == null
	if not tr.is_empty() and p.ground and free and run.speed > 50 and t >= fx_next:
		fx_next = t + 0.035
		var cols: Array = tr["cols"]
		fx_pts.append({"x": wx - 10 * PIXEL + randf() * 4 * PIXEL, "y": p.y - (2 + randf() * 9) * PIXEL, "vx": -40.0, "vy": -60.0 if tr.get("rise", false) else 0.0,
			"t0": t, "life": 0.45, "col": Color(cols[randi() % cols.size()]), "shape": str(tr.get("shape", "dot"))})
	if not jp.is_empty() and fx_ground and not p.ground and p.vy < 0 and free:
		var cols2: Array = jp["cols"]
		for i in 10:
			var ang = PI + PI * i / 9.0                  # a fan under his feet
			fx_pts.append({"x": wx, "y": p.y, "vx": cos(ang) * 260.0, "vy": sin(ang) * 120.0 - 40.0, "t0": t, "life": 0.4,
				"col": Color(cols2[i % cols2.size()]), "shape": str(jp.get("shape", "puff"))})
	fx_ground = p.ground
	var keep: Array = []
	for b in fx_pts:
		var age = t - float(b["t0"])
		if age > float(b["life"]) or age < 0:
			continue
		keep.append(b)
		var k = age / float(b["life"])
		var x = snap(sx(float(b["x"]) + float(b["vx"]) * age))
		var y = snap(n(float(b["y"]) + float(b["vy"]) * age))
		var col: Color = b["col"]
		col.a = 1.0 - k * k
		match str(b["shape"]):
			"leaf":
				rect(c, x, y, 2, 1, col)
				rect(c, x + 1, y - 1, 1, 1, col.lightened(0.3))
			"star":
				rect(c, x - 1, y, 3, 1, col)
				rect(c, x, y - 1, 1, 3, col)
			"ring":
				c.draw_arc(Vector2(x, y), 1.5 + 3.0 * k, 0, TAU, 10, col, 1.0)
			"puff":
				var rr = snap(1 + 2 * k)
				rect(c, x - rr, y - rr, rr * 2, rr * 2, col)
			_:
				rect(c, x, y, 2, 2, col)
	fx_pts = keep

## His fall staged (Skins « Chute »): head first in the ground, a tomb rises beside him, a flower grows from
## the mound, or a little cloud rains on him.
func _fall_fx(c: CanvasItem) -> void:
	if run.skyfall != null and run.skyfall.ph != "planted":   # (0.59) Histoire, the heights: his long fall (0.73: then
		_skyfall_fx(c)                                        # his fall staged as any other)
		return
	if not planted():
		fall_t0 = -1.0
		return
	var fx = Skins.fx("fall")
	if fx.is_empty() and run.skyfall != null:        # (0.74) the long fall: his tomb out of the ground, whatever he wears
		fx = {"pic": "fall-tomb"}
	if fx.is_empty():
		return
	if fall_t0 < 0:
		fall_t0 = t
	var tex: Texture2D = Art.tex.get(str(fx["pic"]))
	if tex == null:
		return
	var k = clampf((t - fall_t0 - 0.25) / 0.45, 0, 1)
	var ox = n(run.sx)
	var gy = n(Game.floor_at(run, run.cam + run.sx))
	var tw = float(tex.get_width())
	var th = float(tex.get_height())
	match str(fx["pic"]):
		"fall-tomb":                                 # out of the ground, behind him to the right
			var shown = snap(th * k)                 # (0.80: PixelLab's, its foot sunk 3 pixels into the grass)
			c.draw_texture_rect_region(tex, Rect2(snap(ox + 8), gy - shown + 3, tw, shown), Rect2(0, 0, tw, shown))
		"fall-flower":                               # it grows on the mound, a little sway
			if k > 0:
				var sc = Vector2(0.3 + 0.7 * k, k)
				c.draw_set_transform_matrix(Transform2D(sin(t * 3) * 0.06, Vector2(snap(ox - 9), gy + 1)).scaled_local(sc))
				c.draw_texture(tex, Vector2(-tw / 2, -th))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
		"fall-cloud":                                # it floats down over him, and rains
			var cy = snap(gy - 46 - 30 * (1 - k) + sin(t * 2) * 1.5)
			c.draw_texture(tex, Vector2(snap(ox - tw / 2), cy - th / 2), Color(1, 1, 1, k))
			if k >= 1:
				for i in 6:
					var dx = (i * 5) % int(maxf(1, tw - 6)) - tw / 2 + 3
					var dy = fmod(t * 70 + i * 13, 40)
					rect(c, snap(ox + dx), cy + th / 2 - 2 + dy, 1, 3, Color(0.6, 0.85, 1, 0.8))

## (0.58) Words said for two (an emote), in a bubble over whoever said them, 2.5 s.
func _say_bubble(c: CanvasItem, e: Dictionary, x: float, y: float) -> void:
	var age = run.t - float(e.get("t", -9.0))
	if age < 0 or age > 2.5:
		return
	var text = str(e["text"]).to_upper()
	var tw = sign_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var bx = snap(x - tw / 2 - 4)
	var by = snap(y - 6 - minf(age, 0.2) * 20)
	var a_ = clampf((2.5 - age) / 0.3, 0, 1)
	rect(c, bx - 1, by - 1, tw + 10, 14, Color(0.1, 0.06, 0.14, a_))
	rect(c, bx, by, tw + 8, 12, Color(1, 0.97, 0.9, a_))
	rect(c, snap(x) - 1, by + 12, 3, 2, Color(1, 0.97, 0.9, a_))
	c.draw_string(sign_font, Vector2(bx + 4, by + 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.1, 0.06, 0.14, a_))

## (0.59) The long fall of level 2: streaks over him as he comes down; once he is under the ground, his tomb,
## out of it at once (a little bounce), twice the size of the fall's cosmetic one.
func _skyfall_fx(c: CanvasItem) -> void:
	var s: Dictionary = run.skyfall
	if s.ph == "down" or s.ph == "fall":             # the wind of his fall: streaks over him
		var ox = n(run.sx)
		var hy = n(run.p.y)
		for i in 7:
			var dx = (i * 7) % 26 - 13
			var len_ = 30 + (i * 13) % 40
			var off = fmod(t * 900 + i * 37, 120)
			rect(c, snap(ox + dx), snap(hy - 60 - len_ - (i * 17) % 50 + off * 0.3), 1, len_, Color(1, 1, 1, 0.5))

## (0.73) The long fall of level 2: what lies between the heights and the forest's floor, drawn above the forest
## (the layers go down by the fall's `dy`, render.show_run): from the top, the heights as they were, the clouds,
## the pinnacles' trunks under them (fall-pinnacles), clouds, the canopy (fall-canopy), the forest's own picture.
const FALL_PICS := ["fall-canopy", "fall-pinnacles"]   # from the forest up
func _draw_skyfall_above(c: CanvasItem) -> void:
	var y = 0.0
	for name in FALL_PICS:
		var im: Texture2D = Art.tex.get(name)
		var h = 384.0 if im == null else float(im.get_height())
		y -= h
		if im != null:
			blit(c, im, snap((view_w - im.get_width()) / 2.0), y)
		else:
			rect(c, 0, y, view_w, h, Color("#5f8c86"))
	var hb: Texture2D = Art.tex.get("heights-bg")   # the heights as he left them, at the top
	var hm: Texture2D = Art.tex.get("heights-mid")
	if hb != null:
		blit(c, hb, 0, y - hb.get_height())
	if hm != null:
		blit(c, hm, 0, y - hm.get_height())
	var mist: Texture2D = Art.tex.get("heights-mist")   # clouds over each seam (they join the pictures)
	if mist != null:
		var seam = 0.0
		for k in FALL_PICS.size() + 1:
			if k > 0:
				var im2: Texture2D = Art.tex.get(FALL_PICS[k - 1])
				seam -= 384.0 if im2 == null else float(im2.get_height())
			var x = -fposmod(t * 12 + k * 97, mist.get_width())
			while x < view_w:
				blit(c, mist, snap(x), snap(seam - mist.get_height() * 0.55))
				x += mist.get_width()

# ---------- 0.60: the eagle (Game.Eagle) ----------
var eagle_dark := 0.0                  # how dark the sky is now (0 clear, 1 dark clouds, 2 the storm), eased
var relic_amber: Texture2D = null

## Its sky: darker with each phase, storm clouds drifting across, the rain and the lightning of the storm.
func _draw_eagle_sky(c: CanvasItem) -> void:
	var e = run.eagle
	var want = 0.0
	if e != null:
		want = {"wings": 1.0, "storm": 2.0, "strike": 2.0, "crash": 1.0}.get(e.phase, 0.0)
	eagle_dark = move_toward(eagle_dark, want, 0.012)
	if eagle_dark <= 0.01:
		return
	var k = minf(eagle_dark, 1.0)
	rect(c, 0, -8, view_w, VH + 16, Color(0.06, 0.07, 0.14, 0.38 * k + 0.2 * maxf(0, eagle_dark - 1)))
	var cl: Texture2D = Art.tex.get("storm-cloud")
	if cl != null:                                   # clouds drifting across the top, more in the storm
		var n_ = 3 + roundi(3 * eagle_dark)
		for i in n_:
			var span = view_w + cl.get_width() * 1.6
			var x = fposmod(i * 157.0 - t * (14 + i * 3) - run.cam / PIXEL * 0.2, span) - cl.get_width() * 0.8
			var y = 4 + (i * 37) % 60
			var sc = 1.2 + (i % 3) * 0.3
			c.draw_texture_rect(cl, Rect2(snap(x), snap(y), cl.get_width() * sc, cl.get_height() * sc), false, Color(1, 1, 1, 0.85 * k))
	if eagle_dark > 1.2:                             # the storm: rain, and lightning now and then
		var r_ = eagle_dark - 1.0
		for i in 90:
			var rx = fposmod(i * 61.7 - t * 140 - run.cam / PIXEL * 0.6, view_w + 40) - 20
			var ry = fposmod(i * 23.3 + t * 520, VH + 40) - 20
			rect(c, snap(rx), snap(ry), 1, 7, Color(0.7, 0.8, 1, 0.45 * r_))
		var flash = fposmod(t, 3.1)
		if flash < 0.18:
			rect(c, 0, -8, view_w, VH + 16, Color(1, 1, 1, 0.22 * (1 - flash / 0.18)))
			_bolt(c, 60 + fposmod(floorf(t / 3.1) * 173.0, view_w - 120), -4, 40 + fposmod(floorf(t / 3.1) * 97.0, 120), GN - 40, floori(t / 3.1), 0.7)
	if e != null and e.bolt >= 0 and e.bolt < 0.5:   # the bolt that ends the fight, onto the eagle
		var ex = e.sx / PIXEL
		_bolt(c, ex + 30, -4, ex, n(e.y), 7, 1.0)
		rect(c, 0, -8, view_w, VH + 16, Color(1, 1, 1, 0.5 * (1 - e.bolt / 0.5)))

## A bolt of lightning from (x0, y0) to (x1, y1): a broken line, white in a pale blue glow.
func _bolt(c: CanvasItem, x0: float, y0: float, x1: float, y1: float, sd: int, a_: float) -> void:
	var pts = PackedVector2Array()
	var n_ = 9
	for i in n_ + 1:
		var u = float(i) / n_
		var jx = 0.0 if i == 0 or i == n_ else (float((sd * 7919 + i * 131) % 29) - 14.0)
		pts.append(Vector2(lerpf(x0, x1, u) + jx, lerpf(y0, y1, u)))
	c.draw_polyline(pts, Color(0.6, 0.8, 1, 0.5 * a_), 5.0)
	c.draw_polyline(pts, Color(1, 1, 1, a_), 2.0)

## The eagle: in its pose of the moment, the lines it threatens (a red band; its wings: the two lines that
## slam, a green arrow at the one left free), the column it crashes into and the amber head waiting on it.
func _draw_eagle(c: CanvasItem) -> void:
	var e = run.eagle
	var hx = n(run.sx)
	var pulse = 0.5 + 0.5 * sin(t * 18)
	if e.phase == "rush" and e.step == "warn":       # its line, from the right edge
		var ly = n(e.y)
		var bh = n(Game.EAGLE_BAND) - n(0)
		rect(c, 0, snap(ly - bh / 2), view_w, snap(bh), Color(1, 0.23, 0.3, 0.12 + 0.12 * pulse))
		warn_mark(c, view_w - 20, ly, e.st)
	if e.phase == "wings" and e.step in ["raise", "slam"]:
		var bh2 = n(Game.EAGLE_BAND) - n(0)
		for k in 3:
			var ly2 = n(Game.GROUND - Game.EAGLE_LANES[k])
			if k == e.lane:                          # the line left free: an arrow, by him
				for i in 3:
					rect(c, snap(hx + 30 + i * 2), snap(ly2 - 4 + i), 2, 2, Color(0.6, 1, 0.55, 0.9))
					rect(c, snap(hx + 30 + i * 2), snap(ly2 + 3 - i), 2, 2, Color(0.6, 1, 0.55, 0.9))
				continue
			var a_ = (0.12 + 0.25 * e.st / Game.EAGLE_RAISE * pulse) if e.step == "raise" else 0.55
			var col = Color(1, 0.23, 0.3, a_) if e.step == "raise" else Color(1, 1, 1, a_)
			rect(c, snap(hx - 60), snap(ly2 - bh2 / 2), 300, snap(bh2), col)
	if e.phase in ["crash", "relic", "land"] or (e.phase == "strike" and e.pillar_x > 0):
		_draw_end_column(c, e)
	var pic = "eagle-fly"
	var sc = 0.85
	match e.phase:
		"rush":
			if e.step == "go":
				pic = "eagle-rush"
				sc = 0.75
		"wings":
			pic = "eagle-wings" if e.step == "raise" else ("eagle-rush" if e.step == "slam" else "eagle-fly")
		"storm":
			pic = "eagle-roar"
		"strike", "crash":
			pic = "eagle-roast"
		"relic", "land":
			return
	if e.phase == "rush" and e.step in ["warn", "pause"]:
		return                                       # (off the screen)
	var ex = e.sx / PIXEL
	var ey = n(e.y) + (sin(t * 3) * 3 if e.phase in ["enter", "wings", "storm"] else 0.0)
	var rot = 0.0
	if e.phase == "crash":
		rot = e.t * 6.0
	var flash = Color(2, 2, 2) if (e.phase == "wings" and e.step == "slam") or (e.phase == "strike" and floori(e.t * 20) % 2 == 0) else Color.WHITE
	if Art.tex.has("storm-fly") and eagle_k == 1.0:  # (0.81) the Oiseau Tempête (tools/make_storm_bird.py)
		var move = "fly"                             # its flight: one flap a second, its bolts crackling
		var fr = floori(t * STORM_FPS)
		match e.phase:
			"rush":
				if e.step == "go":                   # it folds its wings and charges along its line (160 pixels)
					move = "charge"
					fr = floori(e.st * 14.0)
					if fr > 8:
						fr = 7 + fr % 2
			"wings":
				if e.step == "raise":                # its wings up, the bolts gathering, then slammed down
					move = "wings"
					fr = 1 + mini(6, floori(e.st / Game.EAGLE_RAISE * 7.0))
				elif e.step == "slam":
					move = "wings"
					fr = 8
			"storm":                                 # a cry each time it roars (every 2.6 s), its flight between
				var u = fmod(e.t, 2.6)
				if u < 1.0:
					move = "roar"
					fr = floori(u * 8.0)
			"strike":                                # struck: a jolt, then limp
				move = "struck"
				fr = mini(8, floori(e.t / 0.7 * 9.0))
			"crash":
				move = "struck"
				fr = 8
				flash = Color(0.7, 0.7, 0.76)
		var storm: Texture2D = Art.tex.get("storm-" + move)
		var fh = float(storm.get_height())
		fr = fr % roundi(storm.get_width() / fh)
		if e.phase not in ["rush", "crash"]:         # its wings kept on the screen (hovering high, in the storm)
			ey = maxf(ey, fh / 2 - 14)
		c.draw_set_transform_matrix(Transform2D(rot, Vector2(snap(ex), snap(ey))))
		c.draw_texture_rect_region(storm, Rect2(-fh / 2, -fh / 2, fh, fh), Rect2(fr * fh, 0, fh, fh), flash)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var tex: Texture2D = Art.tex.get(pic)
	if tex == null:
		return
	sc *= eagle_k                                    # (0.80) the Oiseau Tempête tried out bigger (bench --storm=)
	c.draw_set_transform_matrix(Transform2D(rot, Vector2(snap(ex), snap(ey))).scaled_local(Vector2(sc, sc)))
	c.draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height() / 2.0), flash)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## The end: the column it crashes into (from the mist up to Game.PILLAR_TOP), the amber head on its top, held
## up by him once he stands there.
func _draw_end_column(c: CanvasItem, e) -> void:
	var pil: Texture2D = Art.tex.get("sky-pillar-0")
	var top = n(Game.GROUND - Game.PILLAR_TOP)
	var x = sx(e.pillar_x)
	if pil != null:
		var sc = (GN + 30 - top) / pil.get_height()
		var w = pil.get_width() * sc
		c.draw_texture_rect(pil, Rect2(snap(x - w / 2), snap(top - 6 * sc), snap(w), snap(pil.get_height() * sc)), false)
	if relic_amber == null and ResourceLoader.exists("res://assets/img/relic/relique-tete-gauche.png"):
		relic_amber = load("res://assets/img/relic/relique-tete-gauche.png")
	if relic_amber == null or e.phase not in ["crash", "relic", "land"]:
		return
	var rx = x
	var ry = top - 30 + sin(t * 3) * 3
	if e.phase == "land":                            # held up over his head
		rx = n(run.sx) + 2
		ry = n(run.p.y) - 70 - minf(e.t, 0.4) * 20
	glow(c, rx, ry, 26 + sin(t * 5) * 3, Color(1, 0.85, 0.35, 0.55))
	var rs = 0.45
	c.draw_texture_rect(relic_amber, Rect2(snap(rx - relic_amber.get_width() * rs / 2), snap(ry - relic_amber.get_height() * rs / 2), relic_amber.get_width() * rs, relic_amber.get_height() * rs), false)

## (0.70) The heights' scenery behind the action, slower than it and darkened: pinnacles (no longer in the way),
## and here and there a piece of scenery (sky-far-*: pillars with a walkway, a wooden hut on a rock, a chunk of
## forest), all standing in the mist. (The temple columns of 0.59 are gone.)
func _draw_sky_far(c: CanvasItem) -> void:
	var pin: Texture2D = Art.tex.get("pinnacle")
	var pics: Array = [Art.tex.get("sky-far-0"), Art.tex.get("sky-far-1"), Art.tex.get("sky-far-2")].filter(func(q): return q != null)
	var off = run.cam / PIXEL * 0.62
	var k0 = floori(off / PILLAR_STEP) - 1
	for k in range(k0, k0 + int(view_w / PILLAR_STEP) + 3):
		var h = absi(hash(k * 7919 + 29))
		var sxp = k * PILLAR_STEP + (h % 120) - off
		var wx = run.cam + sxp * PIXEL
		if Game.biome_at(run, wx) != Game.SKY:
			continue
		var pic: Texture2D = pin
		if not pics.is_empty() and h % 3 == 0:
			pic = pics[(h / 3) % pics.size()]
		if pic == null:
			continue
		var sc = (0.42 + float(h % 5) * 0.05) * (1.0 if pic == pin else 0.9)
		var pw = pic.get_width() * sc
		var ph_ = pic.get_height() * sc
		var foot = GN + 34.0
		if pic == Art.tex.get("sky-far-0") or pic == Art.tex.get("sky-far-1"):   # a chunk of forest floats
			foot = GN - 50.0 - float(h % 70) + sin(t * 0.6 + k) * 3.0
		c.draw_texture_rect(pic, Rect2(snap(sxp - pw / 2), snap(foot - ph_), snap(pw), snap(ph_)), false, Color(0.62, 0.74, 0.76, 0.62))

## (0.70) In front, now and then, a pinnacle as a dark silhouette rising from the bottom edge (never higher than
## a third of the screen), faster than the action.
func _draw_sky_front(c: CanvasItem) -> void:
	var pin: Texture2D = Art.tex.get("pinnacle")
	if pin == null:
		return
	var off = run.cam / PIXEL * 1.35
	var step = 520.0
	var k0 = floori(off / step) - 1
	for k in range(k0, k0 + int(view_w / step) + 3):
		var h = absi(hash(k * 104729 + 7))
		if h % 2 == 0:
			continue
		var sxp = k * step + (h % 200) - off
		var wx = run.cam + (sxp / 1.35) * PIXEL
		if Game.biome_at(run, wx) != Game.SKY:
			continue
		var sc = 0.55 + float(h % 4) * 0.08
		var pw = pin.get_width() * sc
		var ph_ = minf(pin.get_height() * sc, VH * 0.34)
		c.draw_texture_rect_region(pin, Rect2(snap(sxp - pw / 2), VH - ph_ + 4, snap(pw), snap(ph_)), Rect2(0, 0, pin.get_width(), ph_ / sc), Color(0.1, 0.17, 0.2, 0.8))

## (0.59) The heights: whole temple columns standing in the mist far off (PixelLab: sky-pillar-0/1), slower
## than the road (0.55 of it), pale with the distance; never two side by side.
const PILLAR_STEP := 260.0
func _draw_sky_pillars(c: CanvasItem) -> void:
	var pics: Array = [Art.tex.get("sky-pillar-0"), Art.tex.get("sky-pillar-1")].filter(func(p): return p != null)
	if pics.is_empty():
		return
	var off = run.cam / PIXEL * 0.55
	var k0 = floori(off / PILLAR_STEP) - 1
	for k in range(k0, k0 + int(view_w / PILLAR_STEP) + 3):
		var h = absi(hash(k * 7919 + 13))
		if h % 3 == 0:
			continue                                 # (gaps: not a colonnade)
		var sxp = k * PILLAR_STEP + (h % 90) - off
		var wx = run.cam + sxp * PIXEL
		if Game.biome_at(run, wx) != Game.SKY:
			continue
		var pic: Texture2D = pics[h % pics.size()]
		var sc = 0.75 + float(h % 5) * 0.08
		var pw = pic.get_width() * sc
		var ph_ = pic.get_height() * sc
		c.draw_texture_rect(pic, Rect2(snap(sxp - pw / 2), snap(GN + 26 - ph_), snap(pw), snap(ph_)), false, Color(0.82, 0.88, 0.98, 0.8))

## (0.59) The heights: an arrow at the right edge at the height of the way through the next figure, from a
## second and a half before it comes into sight; forgotten once it is in sight.
func _draw_cues(c: CanvasItem) -> void:
	var edge = run.cam + run.view_w
	var lead = maxf(run.speed, 300.0) * 1.5
	run.cues = run.cues.filter(func(q): return float(q["x"]) > edge - 40)
	for q in run.cues:
		var qx = float(q["x"])
		if qx > edge + lead:
			continue
		var y = snap(n(float(q["y"])))
		var a_ = 0.55 + 0.4 * sin(t * 10)
		var x0 = snap(view_w - 16 + sin(t * 8) * 2)
		for i in 3:                                  # a chevron pointing on: three short bars
			rect(c, x0 + i * 2, y - 4 + i, 2, 2, Color(0.6, 1, 0.55, a_))
			rect(c, x0 + i * 2, y + 3 - i, 2, 2, Color(0.6, 1, 0.55, a_))
		rect(c, x0 + 6, y - 1, 2, 3, Color(0.6, 1, 0.55, a_))

## A soap bubble round a fallen hero (world position of its middle): it wobbles and shines.
func bubble(c: CanvasItem, at: Vector2) -> void:
	var cx = sx(at.x)
	var cy = n(at.y)
	var r = Game.BUBBLE_R / PIXEL + sin(t * 5) * 0.8
	c.draw_circle(Vector2(cx, cy), r, Color(0.75, 0.95, 1, 0.16))
	c.draw_arc(Vector2(cx, cy), r, 0, TAU, 40, Color(0.85, 0.97, 1, 0.85), 1.2)
	c.draw_arc(Vector2(cx, cy), r - 2, -2.4, -1.5, 8, Color(1, 1, 1, 0.9), 1.5)
	rect(c, snap(cx + r * 0.35), snap(cy - r * 0.55), 2, 2, Color.WHITE)

## `seat`: where he sits when he rides, {x, y, k} with k going 0 -> 1 while he hops into the saddle.
func draw_hero(c: CanvasItem, st, who = null, at_x: float = NAN, who_leap = null) -> void:
	var p = run.p if who == null else who                 # (who: the partner, at_x where he is on screen)
	var me = who == null
	var leap = run.leap if me else who_leap               # (0.57: another's fall, in a race)
	var R: Dictionary = Art.meta["rig"]
	var dashing = me and run.dash.t > 0
	var ox = n(run.sx) if is_nan(at_x) else at_x
	if p.ball != null and p.ball.tube != 0:          # (0.69) along a pipe's way: where the ball is on it
		ox += n(p.bdx)
	var oy = n(p.y)
	if dashing:                                      # the relic's aura
		glow(c, ox, oy - 18 * SIZE, (30 + sin(t * 30) * 2) * SIZE, Color(1, 211 / 255.0, 92 / 255.0, 0.6))
	var reprieve = me and run.reprieve_t > 0
	if reprieve:                                     # (0.84) the Sursis: a red aura beating faster as it runs out
		var beat = 7.0 if run.reprieve_t > 2.0 else 16.0
		glow(c, ox, oy - 18 * SIZE, (28 + sin(t * beat) * 4) * SIZE, Color(1, 0.3, 0.36, 0.5))
	if me and p.inv > 0 and leap == null and not reprieve and not held and not (st != null and st["k"] < 1) and floori((Game.HURT_INV - p.inv) * 14) % 2 == 1:
		return                                       # blinking while invincible (0.89: by the run's time: seen in the blow's stop)
	if p.ball != null or (me and run.ball_on and leap == null):   # the Sphère (0.65: or its mode): a ball of leaves
		var base: Texture2D = Art.tex.get("hero-ball")
		if base == null:
			return
		var k = minf(1, p.balled / 0.18)
		var s = 0.55 + 0.45 * k + 0.18 * sin(PI * k)
		var h = float(base.get_height())
		var ang = p.roll
		if me:                                       # (0.87) under the Voûte's vault it rolls the other way
			if run.flip != _ball_flip:               # (on from where it was: no jump of its picture)
				_ball_flip = run.flip
				var was = _ball_sgn * p.roll + _ball_off
				_ball_sgn = -_ball_sgn
				_ball_off = was - _ball_sgn * p.roll
			ang = _ball_sgn * p.roll + _ball_off
		c.draw_set_transform_matrix(Transform2D(0, Vector2(ox, oy - h * SIZE / 2 + 1)).rotated_local(ang).scaled_local(Vector2(s, s) * SIZE))
		put(c, "hero-ball", -base.get_width() / 2.0, -h / 2)
		return

	# The pose: body (bx, by = where the bottom of his trunk is, tilt), shoes and fists, far then near.
	var body = "hero-body"
	var B: Dictionary = R["body"]
	var bx = -1.0
	var by = -11.0
	var tilt = 0.0
	var spin = false
	var shoes: Array
	var fists: Array
	if st != null:                                   # riding: sitting, one leg over, both hands on the reins
		var hop = sin(PI * st["k"]) * 14
		ox = lerpf(ox, st["x"], st["k"])
		oy = lerpf(oy, st["y"] + 11, st["k"]) - hop
		shoes = [null, {"x": 4.0, "y": -5.0, "r": 0.25}]
		fists = [{"x": 8.0, "y": -19.0}, {"x": 10.0, "y": -18.0}]
	elif me and run.gulf and run.gulf_s != null and run.gulf_s.vine != null and leap == null:   # (23/12) hanging from a liana
		var om = clampf(run.gulf_s.om, -3.0, 3.0)
		shoes = [{"x": -3 - om * 3.2, "y": 0.0, "r": 0.25 * om}, {"x": 3 - om * 2.4, "y": -2.0, "r": 0.2 * om}]
		fists = [{"x": -1.0, "y": -31.0}, {"x": 1.5, "y": -34.0}]
		by = -7.0
	elif p.flying and leap == null:                  # the leaf rotor: he hangs under it, feet dangling
		var sway = sin(t * 9) * 1.5
		body = "hero-rotor"
		B = R["rotor"]
		spin = true
		shoes = [{"x": -5 - sway, "y": -4.0, "r": 0.15}, {"x": 3 - sway, "y": -5.0, "r": -0.1}]
		fists = [{"x": -9.0, "y": -17 + sway * 0.5}, {"x": 9.0, "y": -17 - sway * 0.5}]
	elif not p.ground:                               # jumping (k = 1) then falling (k = 0)
		var k = clampf(0.5 - p.vy / 900, 0, 1)
		shoes = [{"x": lerpf(-4, -9, k), "y": lerpf(-4, -7, k), "r": lerpf(-0.2, 0.6, k)}, {"x": lerpf(5, 1, k), "y": lerpf(-5, -3, k), "r": lerpf(-0.35, 0.45, k)}]
		fists = [{"x": lerpf(-9, -8, k), "y": lerpf(-33, -19, k)}, {"x": lerpf(10, 9, k), "y": lerpf(-34, -30, k)}]
		tilt = lerpf(0.1, -0.12, k)
	else:                                            # running
		var th = p.phase
		var sq = p.squash * 2
		shoes = [stride(th + PI), stride(th)]
		fists = [{"x": 2 - 7 * cos(th), "y": -21 - 2 * absf(cos(th))}, {"x": 2 + 7 * cos(th), "y": -21 - 2 * absf(cos(th))}]
		by += 1.5 * absf(sin(th)) + sq
		shoes[0]["x"] -= sq
		shoes[1]["x"] += sq
		if me and run.lvl("sprint") > 0:
			shoes = [null, null]                     # Sprint: no strides any more, a wheel of legs (below)

	if leap != null and leap.still:                  # (0.74) the heights' long fall: out cold, limp, arms and legs spread
		shoes = [{"x": -7.0, "y": -3.0, "r": 0.5}, {"x": 6.0, "y": -4.0, "r": -0.4}]
		fists = [{"x": -13.0, "y": -24.0}, {"x": 13.0, "y": -25.0}]
		tilt = 0.0
		if leap.planted:
			by = -11.0
	elif leap != null and leap.planted:              # head first in the ground: upside down, legs kicking, arms flailing
		var kick = sin(t * 19)
		var kick2 = sin(t * 19 + 2.1)
		shoes = [{"x": -5 + 3 * kick, "y": -4.0 - 2 * absf(kick), "r": 0.5 * kick}, {"x": 5 + 3 * kick2, "y": -5.0 - 2 * absf(kick2), "r": -0.5 * kick2}]
		fists = [{"x": -11 + 2 * sin(t * 13), "y": -24.0 + 2 * cos(t * 13)}, {"x": 12 - 2 * sin(t * 13), "y": -24.0 - 2 * cos(t * 13)}]
		tilt = 0.08 * sin(t * 7)
		by = -11.0
	if me and spit_at != null:                       # tied under the spit: on his back, fists and shoes up to it
		shoes = [{"x": 10.0, "y": -3.0, "r": 0.0}, {"x": 11.0, "y": 1.0, "r": 0.0}]
		fists = [{"x": 10.0, "y": -33.0}, {"x": 11.0, "y": -29.0}]
		tilt = 0.0
		by = -11.0
		bx = -1.0
	var xf = Transform2D(0, Vector2(ox, oy))
	if me and spit_at != null:                       # (turned on his back under the pole, swaying as they walk)
		xf = Transform2D(0, spit_at).rotated_local(-PI / 2 + 0.07 * sin(t * 6)).translated_local(Vector2(-11, 22))
	elif leap != null and leap.planted:              # (turned round his middle, then sunk: the head under the floor)
		xf = xf.translated_local(Vector2(0, -22 + PLANT_SINK)).rotated_local(PI + (0.05 if leap.still else 0.06 * sin(t * 5))).translated_local(Vector2(0, 22))
	elif leap != null:                               # knocked out: he tumbles
		xf = xf.translated_local(Vector2(0, -20)).rotated_local(p.roll).translated_local(Vector2(0, 20))
	elif me and run.gulf and run.gulf_s != null and run.gulf_s.vine != null:   # (turned with his liana, about his hands)
		xf = xf.translated_local(Vector2(0, -n(Gulf.HAND))).rotated_local(-0.8 * run.gulf_s.th).translated_local(Vector2(0, n(Gulf.HAND)))
	xf = xf.scaled_local(Vector2(SIZE, SIZE))        # (0.49: 15 % bigger, round his feet)
	if shoes[0] != null:
		part(c, xf, "far-shoe", shoes[0]["x"], shoes[0]["y"], shoes[0]["r"])
	part(c, xf, "far-fist", fists[0]["x"], fists[0]["y"], 0)
	var xb = xf.translated_local(Vector2(snap(bx), snap(by)))
	if tilt != 0:
		xb = xb.rotated_local(tilt)
	c.draw_set_transform_matrix(xb)
	var bw_: float = B["w"]
	var bh_: float = B["h"]
	var tx_: float = B["tx"]
	if spin:                                         # the blades are squeezed sideways, back and forth: they spin
		var blade: float = B["blade"]
		var hx: float = B["hx"]
		var w = 0.25 + 0.75 * absf(cos(t * 26))
		put_region(c, body, 0, 0, bw_, blade, snap(hx - tx_ - hx * w), -bh_, snap(bw_ * w), blade)
		put_region(c, body, 0, blade, bw_, bh_ - blade, -tx_, -bh_ + blade, bw_, bh_ - blade)
		_hero_eyes(c, B, -tx_, -bh_, hero_face(me, p, leap))
	else:
		# His leaves live: the picture is cut in thin rows that the wind moves, more and more towards the
		# tips, pulled back harder the faster he goes. His head, his trunk and the backpack stay still.
		var x0 = snap(-tx_)
		var y0 = -bh_
		var base: Texture2D = Art.tex.get(body)
		var w = float(base.get_width())
		var h = float(base.get_height())
		var hair = roundf(float(B["hy"]) - 6)
		var pack = roundf(float(B.get("pack", float(B.get("gx", 0.0)) + 5)))   # (0.78: none, his leaves go to the left edge)
		var pull = minf(1, run.speed / 700)
		var air = 0.0 if p.ground else clampf(p.vy / 700, -1, 1)
		put_region(c, body, 0, hair, w, h - hair, x0, y0 + hair, w, h - hair)
		put_region(c, body, 0, 0, pack, hair, x0, y0, pack, hair)
		var r = 0.0
		while r < hair:
			var up = 1 - r / hair
			var dx = (sin(t * 8 + r * 0.4) * 1.3 - 1.6 * pull) * up * up
			var dy = -air * 2.5 * up
			put_region(c, body, pack, r, w - pack, 2, x0 + pack + snap(dx), y0 + r + snap(dy), w - pack, 2)
			r += 2
		_hero_eyes(c, B, x0, y0, hero_face(me, p, leap))
	# the relic in his backpack: a soft glow, which flares when it moves the world
	if B.has("gx"):
		var gx = -tx_ + float(B["gx"])
		var gy = -bh_ + float(B["gy"])
		var k = run.relic
		var rr = 7 + 16 * k
		glow(c, gx, gy, rr, Color(160 / 255.0, 250 / 255.0, 1, minf(1, 0.3 + 0.12 * sin(t * 3) + 0.6 * k)))
		if k > 0.2:
			for i in 5:
				var a = t * 3 + i * 1.26
				var d = 6 + 10 * k + 3 * sin(t * 9 + i)
				rect(c, snap(gx + cos(a) * d), snap(gy + sin(a) * d), 1, 1, Color("#eaffff"))
	if shoes[1] != null:
		part(c, xf, "hero-shoe", shoes[1]["x"], shoes[1]["y"], shoes[1]["r"])
	elif shoes[0] == null:                           # the cartoon whirl: shoes chasing each other round a blur
		var a = t * 34
		c.draw_set_transform_matrix(xf.translated_local(Vector2(-1, -7)).scaled_local(Vector2(1, 8 / 11.0)))
		c.draw_circle(Vector2.ZERO, 11, Color(1, 1, 1, 0.28))
		for k in 3:
			var rx = 11 - k * 3.0
			var ry = 8 - k * 2.2
			c.draw_set_transform_matrix(xf.translated_local(Vector2(-1, -7)).scaled_local(Vector2(1, ry / rx)))
			var a0 = a * (1 + k * 0.3) + k * 2
			c.draw_arc(Vector2.ZERO, rx, a0, a0 + 1.9, 10, Color(1, 1, 1, 0.8), 1.5)
		for k in 4:
			var bb = a + k * PI / 2
			part(c, xf, "hero-shoe", -1 + cos(bb) * 8, -7 + sin(bb) * 5.5, bb + PI / 2, Color(1, 1, 1, 0.85))
	part(c, xf, "hero-fist", fists[1]["x"], fists[1]["y"], 0)

# ---------- mounts ----------

## Picture `frame` of a mount's sheet (one row, or (0.86) "cols" pictures a row, each "w" x "h").
static func mount_src(im: Texture2D, M: Dictionary, frame: int) -> Rect2:
	if M.has("cols"):
		var w = float(M["w"])
		var h = float(M["h"])
		return Rect2((frame % int(M["cols"])) * w, (frame / int(M["cols"])) * h, w, h)
	var cw = im.get_width() / float(M["frames"])
	return Rect2(cw * frame, 0, cw, im.get_height())

## Draws one frame of a mount standing on `floor` (its saddle above x) and returns where a rider's trunk rests.
func draw_mount(c: CanvasItem, kind: String, frame: int, x: float, floor_y: float, bob: float, mod: Color = Color.WHITE):
	var im: Texture2D = Art.tex.get("mount-" + kind)
	if im == null:
		return null
	var M: Dictionary = Art.meta["mounts"][kind]
	var R = mount_src(im, M, frame)
	var top = floor_y + 1 - R.size.y + bob
	var seat: Array = M["seats"][frame % M["seats"].size()] if M.has("seats") else [M["seatX"], M["seatY"]]   # (0.86:
	var left = snap(x - float(M["seatX"]))           # the gorilla: its back moves, its picture stays put)
	if c != null:
		region(c, im, R.position.x, R.position.y, R.size.x, R.size.y, left, snap(top), R.size.x, R.size.y, mod)
	var seat_y = float(M["seatsY"][frame % M["seatsY"].size()]) if M.has("seatsY") else float(seat[1])   # (0.73: its
	return {"x": x + float(seat[0]) - float(M["seatX"]), "y": top + seat_y - 3}                             # back moves)

## A flying mount is placed by its saddle: the floor to give draw_mount so that the saddle is at `seat_y`.
func seat_floor(kind: String, seat_y: float) -> float:
	var im: Texture2D = Art.tex.get("mount-" + kind)
	if im == null:
		return seat_y
	return seat_y - float(Art.meta["mounts"][kind]["seatY"]) + 2 + im.get_height()

## The gorilla hanging from the vines: its gripping fist stays put at the top, the body swings under it.
func draw_hang(c: CanvasItem, frame: int, x: float):
	var im: Texture2D = Art.tex.get("mount-gorilla-hang")
	if im == null:
		return null
	var M: Dictionary = Art.meta["mounts"]["gorilla-hang"]
	var cw = im.get_width() / float(M["frames"])
	var left = snap(x + 12 - float(M["seatX"]))
	if c != null:
		region(c, im, cw * (frame % int(M["frames"])), 0, cw, im.get_height(), left, 5, cw, im.get_height())
	var st: Array = M["seats"][frame % int(M["frames"])]
	return {"x": left + float(st[0]), "y": float(st[1]) + 2}

## (0.86, redrawn on 19/12: « refais le gorille pour que les animations soient correctes ») The gorilla under the
## vines, a real swing from hold to hold: hung by one hand its body swings under it and past it, it lets go, flies to
## the next hold and takes it with the other hand (26 pictures for 280 art px, tools/prep_gorilla.py). Its holds stay
## put in the world (the liana, the dungeon's chain, the city's cable): the picture is the one nearest how far it has
## gone since it took its first hold; while a hand holds, the top of its arms bends by what is left (the rows above
## "bend"), so that the fist stays on its hold to the pixel. Only the picture: the game still holds it at HANG_Y.
const BR_AT := 21.0                 # its body's middle, right of the hero's column
var _br_front: Array = []           # this frame's [picture, left, top, bend]: its near arm, drawn over the rider
var _br_x0 := 0.0                   # where (art px, in the world) it took its first hold

## Its picture `i` from the sheet's rows at `row0` (0: the whole gorilla; M["front"]: its near arm alone), its
## top-left on (left, top); its fists' rows shifted by `e`, the rows under them less and less down to "bend".
func _br_draw(c: CanvasItem, im: Texture2D, M: Dictionary, i: int, row0: float, left: float, top: float, e: float, mod: Color) -> void:
	var w = float(M["w"])
	var h = float(M["h"])
	var sx0 = (i % int(M["cols"])) * w
	var sy0 = row0 + (i / int(M["cols"])) * h
	var bend = int(M["bend"])
	var full = float(M["grip"]) + 8.0              # the fists' bottom row
	var y = 0
	while y < bend:                                  # a band per whole pixel of shift
		var o = roundf(e * clampf((bend - y) / maxf(1.0, bend - full), 0.0, 1.0))
		var y2 = y + 1
		while y2 < bend and roundf(e * clampf((bend - y2) / maxf(1.0, bend - full), 0.0, 1.0)) == o:
			y2 += 1
		region(c, im, sx0, sy0 + y, w, y2 - y, left + o, top + y, w, y2 - y, mod)
		y = y2
	region(c, im, sx0, sy0 + bend, w, h - bend, left, top + bend, w, h - bend, mod)

func draw_brachiate(c: CanvasItem, x: float):
	var im: Texture2D = Art.tex.get("mount-gorilla-brachiate")
	var M: Dictionary = Art.meta["mounts"].get("gorilla-brachiate", {})
	if im == null or not M.has("u"):
		return draw_hang(c, floori(run.p.phase / TAU * 4) % 4, x)
	var X = run.cam / PIXEL + x                      # how far it is, in the world (art px)
	var cyc = float(M["cycle"])
	var P = fposmod(X - _br_x0, cyc)
	var us: Array = M["u"]
	var i = 0
	var d = INF
	for k in us.size():                              # how far it is past the spot picture k was drawn for: the nearest
		var dk = fposmod(P - float(us[k]) + cyc / 2.0, cyc) - cyc / 2.0
		if absf(dk) < absf(d):
			d = dk
			i = k
	var G = roundf((run.vine - 1) * 50) + 14         # the support's middle row (draw_vines)
	var at = x + BR_AT - float(M["sx"])
	var left = snap(at)
	var top = G - float(M["grip"])
	var e = at - left - d if int(M["held"][i]) == 1 else 0.0   # its fist back onto its hold (none between two holds)
	_br_front = [i, left, top, e]
	if c != null:
		_br_draw(c, im, M, i, 0.0, left, top, e, Color.WHITE)
	var st: Array = M["seat"][i]
	return {"x": snap(left + float(st[0])), "y": snap(top + float(st[1]))}

## Its near arm, over the rider (after him).
func draw_brachiate_front(c: CanvasItem) -> void:
	var im: Texture2D = Art.tex.get("mount-gorilla-brachiate")
	var M: Dictionary = Art.meta["mounts"].get("gorilla-brachiate", {})
	if run.mount == null or run.mount.kind != "gorilla":
		return
	if not run.p.hang:                               # (0.86) reaching up for the vines: the same
		var G: Dictionary = Art.meta["mounts"]["gorilla"]
		if _g_frame >= 0 and G.has("fronts") and G["fronts"].has(str(_g_frame)):
			draw_mount(c, "gorilla", int(G["fronts"][str(_g_frame)]), n(run.sx), n(run.p.y) + _g_low(run.p), 0.0)
		return
	if im == null or not M.has("front") or _br_front.size() < 4:
		return
	_br_draw(c, im, M, _br_front[0], float(M["front"]), _br_front[1], _br_front[2], _br_front[3], Color.WHITE)

## The pose of the ridden mount this frame, and so where the hero sits (`c` null: only worked out).
func _mount(c: CanvasItem):
	var M = run.mount
	if M == null or (run.dead and not show_dead) or not Art.ready:
		return null
	var p = run.p
	var hx = n(run.sx)
	var s = null
	if p.hang:                                       # hand over hand under the vines
		if not _g_hang:                              # (0.86) it takes its first hold here
			_g_hang = true
			_br_x0 = run.cam / PIXEL + hx
		s = draw_brachiate(c, hx)
	elif Game.MOUNTS[M.kind].get("fly", false):
		s = draw_mount(c, M.kind, floori(t * 18) % 4, hx, seat_floor(M.kind, n(p.y) - 34), 0)
	else:                                            # it gallops under him; in the air it stretches out
		var nrun = int(Art.meta["mounts"][M.kind].get("run", 4))   # (0.73: the rhino runs on 8 pictures)
		var frame = (3 if M.kind == "gorilla" else 0) if not p.ground else floori(p.phase / TAU * nrun) % nrun
		var bob = -absf(sin(p.phase * 2)) * 1.5 if p.ground else 0.0
		if M.kind == "gorilla":
			frame = _gorilla_frame(p, hx)
			bob = 0.0                                # (0.86: its gallop rises and sinks by itself)
		var time: float = Game.MOUNTS[M.kind].get("time", 0.0)
		var left: float = time - M.t if time > 0 else 9.0     # the rhino's time running out: it blinks
		var mod = Color(1, 1, 1, 0.45) if (left < 1.5 and floori(t * 10) % 2 == 1) else Color.WHITE
		s = draw_mount(c, M.kind, frame, hx, n(p.y) + (_g_low(p) if M.kind == "gorilla" else 0.0), bob, mod)
	if s == null:
		return null
	s["k"] = minf(1, M.t / 0.32)
	return s

func _seat():
	return _mount(null)

## (0.86, redrawn on 19/12) The gorilla's picture out of the vines. On the floor, its gallop by how far it has gone
## (a stride of 128 art px: hands and feet stay where they come down); in the air, its leap by how fast it goes up or
## down; back on the floor, its landing, by how far too (its hands take it and slide back with the ground), then its
## gallop from its hind feet's push; up to the vines, both hands reaching; and letting go of them.
var _g_ground := true
var _g_hang := false
var _g_off := -9.0                   # when it left the floor, or the vines (t)
var _g_drop := false                 # it came down from the vines
var _g_x := 0.0                      # where its gallop began (art px)
var _g_land := -999.0                # where it came down
var _g_frame := -1
const G_HANG_LOW := 70.0             # how much lower its body hangs than it stands at HANG_Y (art px)

## Between the floor and the vines its picture goes from its feet on the floor to its hands on the vines: the game's
## y has its feet far higher there (0.87), so it is drawn lower and lower the higher it is, without a jump either way.
func _g_low(p) -> float:
	if _g_ground or not (p.vine_leap or _g_drop):
		return 0.0
	var fl = Game.floor_at(run, run.cam + run.sx)
	if p.vine_leap:
		return G_HANG_LOW * clampf((fl - p.y) / maxf(1.0, fl - Game.HANG_Y), 0.0, 1.0)
	var top: float = Game.CEIL + Game.MOUNTS["gorilla"]["tall"]   # (letting go, the game puts it back under the ceiling)
	var y = maxf(p.y, top)
	return n(y) - n(p.y) + (G_HANG_LOW - (n(top) - n(Game.HANG_Y))) * clampf((fl - y) / maxf(1.0, fl - top), 0.0, 1.0)

const G_LAND := 18.0                 # art px a picture of its landing (4 pictures)
const G_AFTER := 0.75                # where in its stride the gallop goes on after it
func _gorilla_frame(p, hx: float) -> int:
	var G: Dictionary = Art.meta["mounts"]["gorilla"]
	var nrun = int(G["run"])
	var stride = float(G["stride"])
	var X = run.cam / PIXEL + hx
	if X < _g_land - 50 or X < _g_x - 2 * stride:    # (another run)
		_g_land = -999.0
		_g_x = X
	if _g_hang:                                      # (here, it hangs no more)
		_g_hang = false
		_g_drop = true
		_g_off = t
		_g_ground = false
	var down: bool = p.ground and p.vy == 0.0        # (the frame it lets go, the game may still call it on the floor)
	if down != _g_ground:
		_g_ground = down
		if down:
			_g_drop = false
			_g_land = X
			_g_x = X + 4 * G_LAND - G_AFTER * stride
		else:
			_g_off = t
	var f: int
	if down:
		var D = X - _g_land
		if D < 4 * G_LAND:
			f = nrun + 6 + clampi(floori(D / G_LAND), 0, 3)
		else:
			f = floori(fposmod((X - _g_x) / stride, 1.0) * nrun) % nrun
	elif p.vine_leap:                                # reaching for the vines
		f = nrun + (0 if t - _g_off < 0.05 else (10 if p.vy < -700 else 11))
	elif _g_drop and t - _g_off < 0.2:               # letting go of them
		f = nrun + (12 if t - _g_off < 0.1 else 13)
	elif t - _g_off < 0.07 and not _g_drop:
		f = nrun                                     # pushing off
	elif p.vy < -420:
		f = nrun + 1
	elif p.vy < 0:
		f = nrun + 2
	elif p.vy < 260:
		f = nrun + 3
	elif p.vy < 560:
		f = nrun + 4
	else:
		f = nrun + 5
	_g_frame = f
	return f

# ---------- the world behind the hero ----------

func _draw_back(c: CanvasItem) -> void:
	if run == null or not Art.ready:
		rect(c, 0, 0, view_w, VH, Color("#0b2530"))
		return
	if bare:
		_draw_bare(c)
		return
	var cam = run.cam / PIXEL
	var now: Dictionary = Art.scene[run.biome]
	var edge = snap(run.biome_x / PIXEL - cam)

	rect(c, 0, -8, view_w, VH + 16, now["sky"])
	if run.skyfall != null and float(run.skyfall.get("dy", 0.0)) > 0:
		_draw_skyfall_above(c)                       # (0.73) what he falls past, above the forest
	split(c, edge)                                   # (0.83) side by side, what stands there hides where they meet
	Ambient.draw_sky(c, t, view_w)

	draw_falls(c)                                    # (0.76) the forest's great waterfall, behind the hills
	_trans_back(c, edge)                             # (0.83) the landmark, or the mist, where the sceneries meet
	draw_panos(c, false)                             # (0.86) the Panos, behind the hills (the dungeon's)
	draw_hills(c)                                    # dark hills behind the path
	_draw_sky_far(c)                                 # (0.70) the heights: pinnacles and pieces of scenery far off
	draw_panos(c, true)                              # (0.86) the heights' Panos, in front of what is far off
	if run.eagle != null or eagle_dark > 0.01:       # (0.60) the eagle: its sky, then itself
		_draw_eagle_sky(c)
	if run.eagle != null:
		_draw_eagle(c)
	if run.boss != null:
		draw_vorace(c)                               # behind the floor: its legs plunge into it
	draw_props(c)
	draw_hanging_vines(c)
	for dc in run.decor:                             # the scenery that can be smashed; with Brise-tout it glints
		var im: Texture2D = Art.decor[dc.biome]
		if dc.broken or im == null:
			continue
		var x = snap(sx(dc.x + Game.DECOR_W / 2) - im.get_width() / 2.0)
		var y = floor_px(x + im.get_width() / 2.0) - im.get_height() + 3
		if x > view_w or x + im.get_width() < 0:
			continue
		if dc.biome == 2 and Art.tex.has("city-crate-a"):
			_crate_heap(c, dc, x, y)
		else:
			blit(c, im, x, y)
		if run.lvl("breaker") > 0 and sin(t * 4 + dc.x) > 0.7:
			var gx = snap(x + im.get_width() * 0.7)
			var gy = y + 4
			rect(c, gx, gy - 2, 1, 5, Color("#fff8d8"))
			rect(c, gx - 2, gy, 5, 1, Color("#fff8d8"))
	var temple: Texture2D = Art.tex.get("temple")
	var templeX = snap(TEMPLE_X - cam)
	var in_temple = temple != null and templeX > -temple.get_width()
	if in_temple:                                    # (0.50) the pyramid, behind the floor
		blit(c, temple, templeX, GN - TEMPLE_FLOOR)
	if not run.signs.is_empty():                     # (0.73) behind the floor: their post comes out of the ground
		_draw_signs(c)
	_trans_gate_back(c, edge)                        # (0.83) a gate's back, over the props, under the floor
	var bottom = VH + 8 + lift                       # each floor in its stretch, meeting along a ragged line
	_by_pieces(edge, func(S, x0, x1, y0, y1): draw_ground(c, S["ground"], x0, x1, bottom, y0, y1), func(_A, _B, e): return [[minf(floor_px(e), GN) - 40, VH + 8.0]], SEAM_ROW, 0)
	if Art.lava_on():                                # (0.84) bubbles, smoke and embers over the lava floor
		_lava_life(c, cam)
	if lift > 0:                                     # (0.68) the earth shown under the lifted floor, sinking into the dark
		var k = lift / HOME_LIFT
		for band in 4:
			var y0 = GN + 18 + band * 12
			rect(c, 0, y0, view_w, VH + lift - y0, Color(10 / 255.0, 6 / 255.0, 24 / 255.0, 0.16 * k))
	var cliff: Texture2D = Art.tex.get("cliff")
	var cliff_a: Texture2D = Art.tex.get("cliff-a")
	if cliff_a != null:                              # (0.72) « falaise A », alive: there and back through its pictures
		var cw = cliff_a.get_width() / 8.0
		var i = floori(t * 5) % 14
		var fr = i if i < 8 else 14 - i
		if run.cliff_x > -INF:                       # the forest's end, its moss's edge where the floor ends
			var lip = snap((run.cliff_x + Game.CLIFF_LIP) / PIXEL - cam)
			if lip - CLIFF_A_LIP < view_w and lip - CLIFF_A_LIP + cw > 0:
				region(c, cliff_a, cw * fr, 0, cw, cliff_a.get_height(), lip - CLIFF_A_LIP, n(Game.GROUND - Game.CLIFF_H) - CLIFF_A_ROW, cw, cliff_a.get_height())
		if run.prev_biome in VOIDS and not run.biome in VOIDS:   # the heights' end: the same, the other way round,
			var start = snap(run.biome_x / PIXEL - cam)             # the next place's floor out of the mist
			var lx = start - (cw - 1 - CLIFF_A_LIP)
			if lx < view_w and lx + cw > 0:
				c.draw_set_transform(Vector2(lx + cw, floor_px(start + 8) - CLIFF_A_ROW), 0.0, Vector2(-1, 1))
				region(c, cliff_a, cw * fr, 0, cw, cliff_a.get_height(), 0, 0, cw, cliff_a.get_height())
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
	elif cliff != null and run.cliff_x > -INF:       # (0.54) the forest's end: its cliff over the heights' mist
		var ex = snap(run.cliff_x / PIXEL - cam)     # (its rock face where the forest's floor is cut)
		if ex - CLIFF_FACE < view_w and ex - CLIFF_FACE + cliff.get_width() > 0:
			blit(c, cliff, ex - CLIFF_FACE, n(Game.GROUND - Game.CLIFF_H) - CLIFF_TOP_ROW)
	Ambient.draw_life(c, cam, t, view_w, floor_px)
	draw_dirt(c)
	_trans_floor(c, edge)                            # (0.83) over the floors' meeting: spray or mist

	if in_temple:                                    # the porch, on the floor
		var boulders: Texture2D = Art.tex.get("temple-mid")
		if run.exploded:                             # blown out: the boulders are gone, a few lie outside
			draw_blast(c, templeX)
		elif boulders != null:
			region(c, boulders, 0, 0, boulders.get_width(), TEMPLE_FLOOR - PORCH_CUT, templeX, GN - TEMPLE_FLOOR, boulders.get_width(), TEMPLE_FLOOR - PORCH_CUT)

	if not run.cues.is_empty():                      # (0.59) the heights: where the way through the next figure is
		_draw_cues(c)
	_draw_zones(c)
	_draw_plats(c)
	_draw_tube_ends(c)                               # (0.69) the dungeon in two: its pipes' mouths, over the deck
	for co in run.coins:
		if co.tight != "log":
			coin_at(c, co)
	if run.vine > 0:
		draw_vines(c, run.vine)
	_draw_items(c)
	_draw_obstacles(c)
	draw_guards(c)
	draw_slimes(c)                                   # (0.59) Histoire, the dungeon

	if not run.dead or show_dead:
		var p = run.p
		var hx = n(run.sx)
		var floor_y = n(Game.top_at(p.plat, run.cam + run.sx)) if p.plat != null else floor_px(hx)
		var M = run.mount
		var aloft: bool = M != null and (p.hang or Game.MOUNTS[M.kind].get("fly", false))
		if (not in_temple or hx > DOOR_X - run.cam / PIXEL + 8) and not run.sky and (run.caught == null or run.caught.t < Game.CATCH_LEAP):
			var w = 26.0 if aloft else (62.0 if M != null else maxf(8, 20 - (int(floor_y - n(p.y)) >> 3)))
			shadow(c, hx - 2 + (8 if M != null and not aloft else 0), floor_y - 1, w)
		if run.gone != null:                         # the mount that just took a blow: it tumbles back, shrinks and fades
			var g = run.gone
			var k = minf(1, g.t / 0.7)
			var key: String = g.kind + ("-hang" if g.hang else "")
			var im: Texture2D = Art.tex.get("mount-" + key)
			if im != null:
				var R = mount_src(im, Art.meta["mounts"][key], 0)
				var cw = R.size.x
				var ch = R.size.y
				var xf = Transform2D(0, Vector2(sx(g.x), n(g.y) - ch / 2.0 - 46 * sin(k * PI * 0.6))).rotated_local(-k * 1.4).scaled_local(Vector2(1 - 0.55 * k, 1 - 0.55 * k))
				c.draw_set_transform_matrix(xf)
				region(c, im, 0, 0, cw, ch, -cw / 2, -ch / 2.0, cw, ch, Color(1, 1, 1, 1 - k * k))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_mount(c)

## Tight places, for the ball only. The hollow trunk stands behind the path: its openings show what rolls
## inside. The gallery is a burrow cut into the earth under the path.
func log_windows(z, x0: float) -> Array:
	var out: Array = []
	var x = x0 + 34
	while x + LOG_WINDOW < x0 + n(z.w) - 30:
		out.append(x)
		x += LOG_WINDOW + LOG_RIB
	return out

## The trunk again, over what is inside: between the openings, and its roof.
func ribs(c: CanvasItem, z, roof: bool) -> void:
	var im: Texture2D = Art.scene[Game.biome_at(run, z.x)]["tunnel"]
	if im == null:
		return
	var x = sx(z.x)
	var y = n(Game.GROUND - Game.LOG_H) - 8
	var w = float(im.get_width())
	var h = float(im.get_height())
	if roof:
		region(c, im, 0, 0, w, LOG_ROOF, x, y, w, LOG_ROOF)
	var from_x = x
	var stops = log_windows(z, x)
	stops.append(x + w)
	for wx in stops:
		region(c, im, from_x - x, LOG_ROOF, wx - from_x, h - LOG_ROOF, from_x, y + LOG_ROOF, wx - from_x, h - LOG_ROOF)
		from_x = wx + LOG_WINDOW

func _draw_zones(c: CanvasItem) -> void:
	for z in run.zones:
		var x = sx(z.x)
		var w = n(z.w)
		var bi = Game.biome_at(run, z.x)
		var S: Dictionary = Art.scene[bi]
		if (x > view_w or x + w < -CULL) and not (z.tube != 0 and x + w > -80 and x < view_w + 80):
			continue
		if z.kind == "log":
			var y = n(Game.GROUND - Game.LOG_H)
			blit(c, S["tunnel"], x, y - 8)
			var top = y - 8 + LOG_ROOF
			var h = LOG_FLOOR - LOG_ROOF
			var hol: Array = S["hollow"]
			for wx in log_windows(z, x):             # each opening: a rounded hole with a dark rim, the far wall, the floor
				for pass_ in [[0, INK], [1, hol[0]], [2, hol[1]]]:
					var inset: float = pass_[0]
					var col: Color = pass_[1]
					rect(c, wx + inset + 3, top + inset, LOG_WINDOW - 2 * inset - 6, h - 2 * inset, col)
					rect(c, wx + inset + 1, top + inset + 1, LOG_WINDOW - 2 * inset - 2, h - 2 * inset - 2, col)
					rect(c, wx + inset, top + inset + 3, LOG_WINDOW - 2 * inset, h - 2 * inset - 6, col)
				rect(c, wx + 5, top + 2, LOG_WINDOW - 10, 5, hol[3])      # shade under the roof
				rect(c, wx + 5, top + h - 5, LOG_WINDOW - 10, 3, hol[2])  # the worn floor inside
			for co in run.coins:
				if co.tight == "log" and co.x >= z.x and co.x < z.x + z.w:
					coin_at(c, co)
			ribs(c, z, false)
		elif z.kind == "chute":                      # (0.59) the dungeon: a mouth in the air, down to the floor
			_draw_chute(c, z, x, w, S)
		elif z.tube != 0:                            # (0.69) the dungeon in two: its pipes, behind the deck
			_draw_tube(c, z, S)
		else:
			if z.im == null or z.of != bi:          # the burrow is drawn once, then kept with its zone
				var deep = roundi(Game.GALLERY / PIXEL)
				var rampw = roundi(70 / PIXEL)
				var hol: Array = S["hollow"]
				var W = ceili(w)
				var im = Art.blank(W, deep + 4)
				var k = 0
				while k < W:
					var kk = clampf(minf(float(k) / rampw, float(W - k) / rampw), 0, 1)
					var bottom = 2 + roundi(deep * kk)
					var top = maxi(1, bottom - 23)
					im.fill_rect(Rect2i(k, top - 1, 2, bottom - top + 2), INK)
					im.fill_rect(Rect2i(k, top, 2, bottom - top), hol[1])
					im.fill_rect(Rect2i(k, top, 2, 2), hol[0])
					im.fill_rect(Rect2i(k, bottom - 2, 2, 2), hol[2])
					k += 2
				z.im = Art.make(im)
				z.of = bi
			blit(c, z.im, x, GN)
			if z.launch:                             # (0.59) out of it thrown up high: arrows at its far end
				var ex = snap(x + w - 10)
				for i in 3:
					var a_ = 0.45 + 0.45 * sin(t * 8 - i * 1.2)
					var cy = snap(GN - 6 - i * 7)
					rect(c, ex - 3, cy, 7, 2, Color(1, 0.83, 0.36, a_))
					rect(c, ex - 1, cy - 2, 3, 2, Color(1, 0.83, 0.36, a_))
			if z.wall:                               # (0.59) the way under the wisps: its top glows, an arrow
				var a2 = 0.35 + 0.35 * sin(t * 6)    # over its start
				rect(c, x, GN - 1, w, 2, Color(0.47, 1, 0.86, a2))
				var ax = snap(x + 30)
				for i in 3:
					rect(c, ax - 4 + i, snap(GN - 26 + i * 3 + sin(t * 7) * 2), 9 - 2 * i, 2, Color(0.47, 1, 0.86, 0.9))

## (0.69) A pipe of the dungeon in two, along its way (Zone.path): a dark outline, the pipe, its shade and its
## glint, ribbed every few points; the two of a cycle cross in an X. Its ends come later, over the deck
## (_draw_tube_ends).
func _draw_tube(c: CanvasItem, z, S: Dictionary) -> void:
	var hol: Array = S["hollow"]
	var pts = PackedVector2Array()
	for q in z.path:
		pts.append(Vector2(sx(q.x), n(q.y)))
	var th = 22.0
	for pass_ in [[th + 4, INK], [th, hol[0]], [th - 8, hol[3]]]:
		c.draw_polyline(pts, pass_[1], pass_[0], true)
	var hi = PackedVector2Array()
	for q in pts:
		hi.append(q + Vector2(0, -th * 0.32))
	c.draw_polyline(hi, Color(hol[2], 0.8), 2.0, true)
	for i in range(3, pts.size() - 2, 5):           # its rings
		var d = (pts[i + 1] - pts[i - 1]).normalized()
		var nrm = Vector2(-d.y, d.x) * (th / 2 + 1)
		c.draw_line(pts[i] - nrm, pts[i] + nrm, INK, 3.0)
		c.draw_line(pts[i] - nrm * 0.9, pts[i] + nrm * 0.9, hol[2], 1.0)

## (0.69) The ends of the pipes of the dungeon in two, over the deck: the mouth (a dark round opening, a gold
## glint and arrows over it while he is rolled up: roll over it to go in) and the way out.
func _draw_tube_ends(c: CanvasItem) -> void:
	for z in run.zones:
		if z.tube == 0 or z.path.is_empty():
			continue
		var S: Dictionary = Art.scene[Game.biome_at(run, z.x)]
		var hol: Array = S["hollow"]
		var m = Vector2(sx(z.path[0].x), n(z.path[0].y))
		var e = Vector2(sx(z.path[z.path.size() - 1].x), n(z.path[z.path.size() - 1].y))
		if m.x > view_w + 30 or e.x < -CULL:
			continue
		for end in [e, m]:
			c.draw_circle(end, 15, INK)
			c.draw_circle(end, 13, hol[0])
			c.draw_circle(end, 9, hol[1])
			c.draw_arc(end, 13, -2.6, -0.6, 10, hol[2], 2.0)
		if run.ball_on:                              # rolled up: this way in
			var a_ = 0.45 + 0.45 * sin(t * 7)
			for i in 3:
				var ay = snap(m.y - 24 - i * 5 + sin(t * 6) * 1.5)
				rect(c, snap(m.x - 3 + i), ay, 7 - 2 * i, 2, Color(1, 0.83, 0.36, a_))

## (0.59) A pipe of the dungeon whose mouth is in the air (Zone.mouth over the floor): its mouth, the slope
## down to the floor, then along it to its way out. In the scenery's own pipe colours (S["hollow"]).
func _draw_chute(c: CanvasItem, z, x: float, w: float, S: Dictionary) -> void:
	var hol: Array = S["hollow"]
	var gy = n(Game.floor_at(run, z.x))
	var my = n(Game.floor_at(run, z.x) - z.mouth)
	var sl = n(Game.PIPE_SLOPE)
	var th = 20.0
	var pts = PackedVector2Array([Vector2(x + 6, my), Vector2(x + sl, gy - th / 2), Vector2(x + w, gy - th / 2)])
	for pass_ in [[th + 4, INK], [th, hol[0]], [th - 6, hol[3]], [3.0, hol[2]]]:
		c.draw_polyline(pts, pass_[1], pass_[0])
	c.draw_circle(Vector2(x + 6, my), th * 0.55 + 2, INK)                 # the mouth: a dark ring, open to the left
	c.draw_circle(Vector2(x + 6, my), th * 0.55, hol[0])
	c.draw_circle(Vector2(x + 4, my), th * 0.4, hol[1])
	rect(c, snap(x + w - 3), snap(gy - th), 5, th, hol[1])                # its way out, at the floor
	var a_ = 0.4 + 0.4 * sin(t * 6)                                       # a glint on the mouth: in here
	rect(c, snap(x - 6), snap(my - 1), 4, 2, Color(1, 0.83, 0.36, a_))

# 0.49: the forest's two platforms: the middle of what is walked on, and how far its top stands above it (art pixels).
const ISLE_PICS := {"isle-forest-1": {"mid": 54.5, "top": 13}, "isle-forest-2": {"mid": 75.5, "top": 14}}

var sloped := {}                       # 0.50: a sloped platform's picture, made once: "pic@fall@w" -> {tex, up}

## The picture of a platform sloping by `fall` art pixels over the `w` it is walked on: each column moved down
## (or up) by its share of it, whole pixels, as a pixel-art ramp is drawn. `up`: where its top row now stands.
func _sloped(pic: String, fall: int, w: float) -> Dictionary:
	var key = "%s@%d@%d" % [pic, fall, roundi(w)]
	if sloped.has(key):
		return sloped[key]
	var src: Image = Art.img[pic]
	var IM: Dictionary = ISLE_PICS[pic]
	var left = float(IM["mid"]) - w / 2
	var up = mini(0, fall)
	var im = Image.create(src.get_width(), src.get_height() + absi(fall), false, Image.FORMAT_RGBA8)
	for cx in src.get_width():
		var dy = roundi(fall * clampf((cx + 0.5 - left) / w, 0.0, 1.0))
		im.blit_rect(src, Rect2i(cx, 0, 1, src.get_height()), Vector2i(cx, dy - up))
	sloped[key] = {"tex": Art.make(im), "up": up}
	return sloped[key]

## (0.83) The dungeon's deck held up all along (his remark of 05/12: it floated): heavy chains up out of sight
## (his choice of 05/12, over skull pillars on the floor). On a grid of the world (the same places whatever the
## slabs), and near the deck's own two ends.
const DECK_CHAIN_EVERY := 360.0   # world pixels between two chains
const DECK_END_ROOM := 150.0      # no grid one this near the deck's own end (one hangs there already)

func _deck_holds(c: CanvasItem, pl, y: float, S: Dictionary) -> void:
	var open_l = true                            # its own ends (not where two of its slabs meet)
	var open_r = true
	for o in run.plats:
		if o != pl and o.kind == "slab" and absf(o.y - pl.y) < 2.0:
			if absf(o.x + o.w - pl.x) < 2.0:
				open_l = false
			if absf(pl.x + pl.w - o.x) < 2.0:
				open_r = false
	var wxs: Array = []
	for k in range(ceili(pl.x / DECK_CHAIN_EVERY), ceili((pl.x + pl.w) / DECK_CHAIN_EVERY)):
		var wx = k * DECK_CHAIN_EVERY
		if (open_l and wx < pl.x + DECK_END_ROOM) or (open_r and wx > pl.x + pl.w - DECK_END_ROOM):
			continue
		wxs.append(wx)
	if open_l:
		wxs.append(pl.x + 50.0)
	if open_r:
		wxs.append(pl.x + pl.w - 50.0)
	var top: float = y - S["slab_top"]
	for wx in wxs:
		var cx = snap(sx(wx))
		if cx < -CULL or cx > view_w + 20:
			continue
		chain(c, cx, top + 2)
		rect(c, cx - 5, top - 3, 11, 5, INK)          # its iron ring, bolted on the deck
		rect(c, cx - 4, top - 2, 9, 3, Color("#5c5a6c"))
		rect(c, cx - 4, top - 2, 9, 1, Color("#9a98aa"))

# (19/12) The forest's walkway (tools/prep_branch.py): a left end, middle pieces in any order, a right end.
const BRANCH := {"l": 24.0, "tile": 16.0, "n": 14, "r": 30.0, "top": 13.0, "rope": 620.0}

func _draw_branch(c: CanvasItem, pl: Game.Plat, x: float, y: float, w: float) -> void:
	_branch_pieces(c, Art.tex["branch-forest"], pl, x, y, w)
	if _draw_tufts(c, pl) and Art.tex.has("branch-moss"):
		_branch_pieces(c, Art.tex["branch-moss"], pl, x, y, w)   # (over the tufts' flat tops)

func _branch_pieces(c: CanvasItem, im: Texture2D, pl: Game.Plat, x: float, y: float, w: float) -> void:
	var ih = float(im.get_height())
	var top: float = y - BRANCH["top"]
	region(c, im, 0, 0, BRANCH["l"], ih, x, top, BRANCH["l"], ih)
	var at: float = x + BRANCH["l"]
	var end: float = x + w - BRANCH["r"]
	var k = int(pl.ph * 1000.0)
	while at < end - 0.5:
		k = (k * 5 + 3) % 8192                       # (its pieces: drawn from the walkway's own number)
		var pw = minf(BRANCH["tile"], end - at)
		region(c, im, BRANCH["l"] + BRANCH["tile"] * ((k >> 4) % int(BRANCH["n"])), 0, pw, ih, at, top, pw, ih)
		at += pw
	region(c, im, im.get_width() - BRANCH["r"], 0, BRANCH["r"], ih, x + w - BRANCH["r"], top, BRANCH["r"], ih)

# (19/12) The dungeon's gangway (tools/prep_gang.py): its planks hung from chains: a left end, middle pieces (a band and
# its planks each), a right end; a chain at both ends and about every "hold" game units, on an iron clamp.
const GANG := {"l": 25.0, "tile": 20.0, "n": 4, "r": 9.0, "rw": 12.0, "clamp": 11.0, "top": 24.0, "chains": [6.0, 3.0], "hold": 560.0}

func _draw_gang(c: CanvasItem, pl: Game.Plat, x: float, y: float, w: float) -> void:
	var im: Texture2D = Art.tex.get("gang")
	if im == null:
		return
	var ih = float(im.get_height())
	var top: float = y - GANG["top"]
	var tile: float = GANG["tile"]
	var l: float = GANG["l"]
	var many = roundi((w - l - float(GANG["r"])) / tile)
	var rx = l + tile * int(GANG["n"])                # (in the picture: the right end, then the clamp)
	_hung_spikes(c, pl)
	chain(c, x + float(GANG["chains"][0]), top + 1)
	chain(c, x + w - float(GANG["r"]) + float(GANG["chains"][1]), top + 1)
	region(c, im, 0, 0, l, ih, x, top, l, ih)
	var k = int(pl.ph * 1000.0)
	for i in many:
		k = (k * 5 + 3) % 8192
		region(c, im, l + tile * ((k >> 4) % int(GANG["n"])), 0, tile, ih, x + l + i * tile, top, tile, ih)
	region(c, im, rx, 0, GANG["rw"], ih, x + w - float(GANG["rw"]), top, GANG["rw"], ih)
	var holds = ceili(pl.w / float(GANG["hold"]))     # between the two ends, each on a band
	for h in range(1, holds):
		var at = x + l + tile * roundi(float(many) * h / holds) - 3
		chain(c, at + 4, top + 1)
		region(c, im, rx + float(GANG["rw"]), 0, GANG["clamp"], ih, at, top, GANG["clamp"], ih)

## The irons hanging under a gangway (its "r": do not jump there): behind its planks, their points as low as they hurt.
func _hung_spikes(c: CanvasItem, pl: Game.Plat) -> void:
	var im: Texture2D = Art.tex.get("dungeon-spikes")
	if im == null:
		return
	var iw = float(im.get_width())
	var ih = float(im.get_height())
	for o in run.obs:
		if o.kind != "hover" or not o.tuft or o.gone or o.ghost or o.x + o.w < pl.x or o.x > pl.x + pl.w:
			continue
		if absf(o.y + o.h / 2 + Game.FOREST_SKIM - Game.FLOOR_H - pl.y) > 4.0:
			continue
		var cx = sx(o.x + o.w / 2)
		if cx < -60 or cx > view_w + 60:
			continue
		var y = snap(n(pl.y) + TUFT_DROP - ih)
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, 2 * y + ih)))
		region(c, im, 0, 0, iw, ih, snap(cx - iw / 2), y, iw, ih)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

## (19/12) The tufts of brambles hanging under a walkway, round it: they come out from under its moss.
const TUFTS := 4
const TUFT_DROP := 27.0                # art pixels from the walkway's top down to a tuft's last thorn

func _draw_tufts(c: CanvasItem, pl: Game.Plat) -> bool:
	var im: Texture2D = Art.tex.get("bramble-tuft")
	var any = false
	if im == null:
		return any
	var fw = im.get_width() / float(TUFTS)
	for o in run.obs:
		if o.kind != "hover" or not o.tuft or o.gone or o.ghost or o.x + o.w < pl.x or o.x > pl.x + pl.w:
			continue
		if absf(o.y + o.h / 2 + Game.FOREST_SKIM - Game.FLOOR_H - pl.y) > 4.0:
			continue
		var cx = sx(o.x + o.w / 2)
		if cx < -60 or cx > view_w + 60:
			continue
		var k = posmod(floori(o.x / 37.0), TUFTS)
		region(c, im, k * fw, 0, fw, im.get_height(), snap(cx - fw / 2), n(pl.y) + TUFT_DROP - im.get_height(), fw, im.get_height())
		any = true
	return any

## (19/12) Brambles on the ground: clumps one over the other, as many as it takes.
const CLUMPS := 3

func _draw_bramble(c: CanvasItem, o: Game.Obs, x: float) -> void:
	var im: Texture2D = Art.tex.get("bramble")
	if im == null:
		return
	var fw = im.get_width() / float(CLUMPS)
	var fh = float(im.get_height())
	var w = n(o.w) + 14
	var many = maxi(1, ceili((w - fw) / (fw * 0.72)) + 1)
	var step = (w - fw) / maxf(1.0, many - 1)
	for pas in 2:                                    # every other one first: the rest in front of them
		for i in range(pas, many, 2):
			var px = snap(x - 7 + (step * i if many > 1 else (w - fw) / 2))
			var fl = floor_px(px + fw / 2)
			var k = posmod(floori(o.ph) + i, CLUMPS)
			region(c, im, k * fw, 0, fw, fh, px, fl - fh + 2 + (pas - 1), fw, fh)

## The vines the walkways hang from, behind everything on the road.
func _draw_ropes(c: CanvasItem) -> void:
	if not Art.tex.has("vine-rope"):
		return
	var im: Texture2D = Art.tex["vine-rope"]
	var rw = float(im.get_width())
	var rh = float(im.get_height())
	for pl in run.plats:
		if pl.kind != "branch":
			continue
		var x = sx(pl.x)
		var w = n(pl.w)
		if x > view_w + 20 or x + w < -CULL:
			continue
		var many = maxi(1, roundi(pl.w / float(BRANCH["rope"])))
		for i in many + 1:
			var rx = snap(lerpf(x + 12, x + w - 14, float(i) / many) - rw / 2)
			var yy = n(pl.y) + 2
			while yy > 0:
				var part = minf(rh, yy)
				region(c, im, 0, rh - part, rw, part, rx, yy - part, rw, part)
				yy -= rh

func _draw_plats(c: CanvasItem) -> void:
	_draw_walls(c)                                   # (0.87) behind the vault's slabs
	_draw_ropes(c)
	_draw_lianas(c)
	for pl in run.plats:
		var x = sx(pl.x)
		var y = n(pl.y)
		var w = n(pl.w)
		var S: Dictionary = Art.scene[Game.biome_at(run, pl.x)]
		var kind: String = pl.kind if pl.kind != "" else Game.PLAT_KIND[Game.biome_at(run, pl.x)]
		if x > view_w + 20 or x + w < -CULL:
			continue
		if kind == "branch":
			_draw_branch(c, pl, x, y, w)
		elif kind == "gang":
			_draw_gang(c, pl, x, y, w)
		elif kind == "slab":                         # a bridge over the hollow, the cave below in its shade
			var k = 0.0
			while k < w:
				var f = floor_px(x + k + 2)
				if f > y + 18:
					rect(c, x + k, y + 18, minf(SLICE, w - k), f - y - 18, Color(12 / 255.0, 8 / 255.0, 30 / 255.0, 0.4))
				k += SLICE
			var pillar: Texture2D = S["pillar"]
			if pl.vault:                             # (0.83) the dungeon's vault: held up all along
				_deck_holds(c, pl, y, S)
			elif pillar != null:
				for px in [x + 2, x + w - pillar.get_width() - 2]:   # a pillar under each end, down to the floor
					var h = minf(pillar.get_height(), floor_px(px + pillar.get_width() / 2.0) - y - 12)
					if h > 0:
						region(c, pillar, 0, 0, pillar.get_width(), h, px, y + 14, pillar.get_width(), h)
			# both ends of the drawing are kept whole, its middle is repeated in between
			var im: Texture2D = S["slab"]
			if im == null:
				continue
			var cap = 26.0
			var mid = im.get_width() - 2 * cap
			var top: float = y - S["slab_top"]
			var ih = float(im.get_height())
			var open_l = true                        # (08/12) slabs end to end: one drawing, its ends only at the
			var open_r = true                        # row's own (never a notch where two meet)
			for o in run.plats:
				if o != pl and o.kind == "slab" and absf(o.y - pl.y) < 2.0:
					if absf(o.x + o.w - pl.x) < 2.0:
						open_l = false
					if absf(pl.x + pl.w - o.x) < 2.0:
						open_r = false
			if open_l:
				region(c, im, 0, 0, cap, ih, x, top, cap, ih)
			var r0 = sx(pl.x if is_nan(pl.row) else pl.row) + cap   # where the row's middle begins: its repeat goes on across
			var p_ = x + (cap if open_l else 0.0)
			var b_ = x + w - (cap if open_r else 0.0)
			while p_ < b_ - 0.01:
				var ph = fposmod(p_ - r0, mid)
				if mid - ph < 0.01:                  # (09/12) a hair under a whole repeat (the float's error, far
					ph = 0.0                         # from the row's start): a new one, or p_ never moves again
				var part_w = minf(mid - ph, b_ - p_)
				region(c, im, cap + ph, 0, part_w, ih, p_, top, part_w, ih)
				p_ += part_w
			if open_r:
				region(c, im, im.get_width() - cap, 0, cap, ih, x + w - cap, top, cap, ih)
			if pl.vault:                             # (0.87) the ball's rail under it
				_vault_rail(c, x, y, w, r0 - cap)
		elif kind == "isle":
			var pic: String = ("isle-forest-2" if pl.size == 2 else "isle-forest-1") if Game.biome_at(run, pl.x) in [0, Gulf.ID] else ""
			if pic != "" and Art.tex.has(pic):     # 0.49: the forest's own, cut from its mound (PixelLab)
				var IM: Dictionary = ISLE_PICS[pic]
				var fall = roundi(pl.slope / PIXEL)
				if fall == 0 or not Art.img.has(pic):
					blit(c, Art.tex[pic], snap(x + w / 2 - IM["mid"]), y - IM["top"])
				else:                                # 0.50: sloped, its columns moved up or down (_sloped)
					var sl: Dictionary = _sloped(pic, fall, w)
					blit(c, sl["tex"], snap(x + w / 2 - IM["mid"]), y - IM["top"] + sl["up"])
			elif S["isles"].size() > 0:
				blit(c, S["isles"][pl.size], x, y - S["gtop"])
		elif kind == "walk" and Art.tex.has("walkway"):  # the dungeon: planks hanging from two chains
			var M: Dictionary = Art.meta["walkway"]
			var x0 = snap(x + w / 2 - float(M["w"]) / 2)
			var top = y - float(M["top"])
			for ch in M["chains"]:
				chain(c, x0 + ch, top + 1)
			blit(c, Art.tex["walkway"], x0, top)
		elif kind == "hover" and Art.tex.has("hover-plat"):   # the city: levitating on its thrusters
			var M: Dictionary = Art.meta["hoverplat"]
			var x0 = snap(x + w / 2 - float(M["w"]) / 2)
			var top = y - float(M["top"]) - 1
			var last = -99.0
			for j in M["jets"]:
				if j - last < 10:
					continue
				last = j
				var gx: float = x0 + j
				var gy: float = top + float(M["h"]) + 2
				glow(c, gx, gy + 3, 12, Color(90 / 255.0, 240 / 255.0, 1, 0.35 + 0.2 * sin(t * 9 + j)))
			blit(c, Art.tex["hover-plat"], x0, top)
		else:                                        # a giant lily pad flying on its own: wings beating, a blink now and then
			var im: Texture2D = Art.tex.get("lilypad")
			if im == null or not Art.meta.has("lilypad"):
				blit(c, S["platform"], x, y - S["plat_top"])
				continue
			var L: Dictionary = Art.meta["lilypad"]
			var ph: float = pl.ph
			var blink = fmod(t * 0.9 + ph, 3.4) < 0.13
			var frame = 2 if blink else floori(t * 9 + ph * 3) % 2
			var cx = x + w / 2
			var f = floor_px(cx)
			if f - y > 14:
				shadow(c, cx, f - 1, roundf(w * 0.55))
			var lw = float(L["w"])
			region(c, im, frame * lw, 0, lw, float(L["h"]), snap(cx - lw / 2), y - float(L["top"]), lw, float(L["h"]))

# ---------- (0.87) level 3's corridor with the Sphère ----------

## The Brèches' cracked walls, before the vault is drawn: their top goes up behind its slabs (never cut in sight);
## the amber light of their cracks beats. (08/12) The Voûte's portcullises too: from behind the slab down to their
## spearheads, or out of the floor (their foot a little into it) up to them.
func _draw_walls(c: CanvasItem) -> void:
	_draw_herses(c)
	var im: Texture2D = Art.tex.get("dungeon-breach")
	if im == null or not Art.meta.has("gates"):
		return
	var B: Dictionary = Art.meta["gates"]["breach"]
	var iw = float(im.get_width())
	var ih = float(im.get_height())
	for o in run.obs:
		if o.kind != "wall" or o.gone:
			continue
		var x = snap(sx(o.x))
		if x > view_w + 10 or x < -CULL:
			continue
		var foot = n(o.y + o.h) + 3                  # its bottom row a little into the floor
		var top = n(o.y) - 10                        # its top behind the vault's slab
		var hgt = minf(ih, foot - top)
		region(c, im, 0, ih - hgt, iw, hgt, x, foot - hgt, iw, hgt)
		for gp in B["glow"]:
			var gy = foot - (ih - float(gp[1]))
			if gy < top + 6:
				continue
			var beat = 0.5 + 0.5 * sin(t * 5.0 + o.x * 0.01 + float(gp[1]) * 0.1)
			glow(c, x + float(gp[0]), gy, 10 + 4 * beat, Color(1, 0.55, 0.12, 0.25 + 0.3 * beat))

func _draw_herses(c: CanvasItem) -> void:
	var im: Texture2D = Art.tex.get("dungeon-herse")
	if im == null or not Art.meta.has("gates") or not Art.meta["gates"].has("herse"):
		return
	var iw = float(Art.meta["gates"]["herse"]["w"])
	var ih = float(im.get_height())
	for o in run.obs:
		if o.kind != "herse" or o.gone:
			continue
		var x = snap(sx(o.x))
		if x > view_w + 10 or x < -CULL:
			continue
		if o.up:                                     # hanging: its spearheads at its bottom, its top behind the slab
			var tips = roundf(n(o.y + o.h))
			var hgt = minf(ih, tips - (roundf(n(o.y)) - 10))
			region(c, im, 0, ih - hgt, iw, hgt, x, tips - hgt, iw, hgt)
		else:                                        # out of the floor: its spearheads at its top
			var tips = roundf(n(o.y))
			var hgt = minf(ih, roundf(n(o.y + o.h)) + 3 - tips)
			region(c, im, iw, 0, iw, hgt, x, tips, iw, hgt)

## A bed (a strip) of spikes: its two ends whole, its middle repeated whole (add_spikes makes it fit); under the
## vault, points down.
func _draw_spikes(c: CanvasItem, o) -> void:
	var im: Texture2D = Art.tex.get("dungeon-spikes")
	if im == null or not Art.meta.has("gates") or o.gone:
		return
	var G: Dictionary = Art.meta["gates"]["spikes"]
	var cap = float(G["cap"])
	var mid = float(G["mid"])
	var ih = float(im.get_height())
	var x = snap(sx(o.x))
	var w = roundf(n(o.w))
	var y = snap(n(o.y + o.h) - ih) if not o.up else snap(n(o.y))
	if o.up:
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, 2 * y + ih)))
	region(c, im, 0, 0, cap, ih, x, y, cap, ih)
	var k = cap
	while k + mid <= w - cap + 0.5:
		region(c, im, cap, 0, mid, ih, x + k, y, mid, ih)
		k += mid
	region(c, im, cap + mid, 0, cap, ih, x + k, y, cap, ih)
	if o.up:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

## The Voûte's iron rail along the underside of the vault (where the ball sticks), its magnets glowing faintly.
func _vault_rail(c: CanvasItem, x: float, y: float, w: float, a: float) -> void:   # (a: where its row begins)
	var under = y + roundf(Game.SLAB_T / PIXEL) - 2
	var x0 = maxf(x, -4.0)
	var x1 = minf(x + w, view_w + 4)
	if x1 <= x0:
		return
	rect(c, x0, under - 1, x1 - x0, 5, INK)
	rect(c, x0, under, x1 - x0, 3, Color("#5c5a6c"))
	rect(c, x0, under, x1 - x0, 1, Color("#9a98aa"))
	var step = 18.0
	var first = ceilf((x0 - a) / step) * step + a  # (08/12: from the row's start, even across its slabs)
	var k = first
	while k < x1:
		var wx = snap(k)
		rect(c, wx, under + 1, 2, 1, Color("#1a1024"))       # a rivet
		var beat = 0.5 + 0.5 * sin(t * 4.0 + (k - a) * 0.05)
		rect(c, wx - 3, under + 3, 8, 1, Color(0.5, 0.85, 1, 0.25 + 0.35 * beat))   # the magnet's glow under it
		k += step

func coin_at(c: CanvasItem, co) -> void:
	var bob = roundf(sin(t * 5 + co.x * 0.02) * 1.5)
	var im: Texture2D = null
	if co.heart:
		im = Art.tex.get("heart")
	elif co.gem != "":
		im = Art.tex.get("gem-" + co.gem, Art.tex.get("gem"))
	big(c, sx(co.x), n(co.y))
	if im != null:
		blit(c, im, sx(co.x) - (im.get_width() >> 1), n(co.y) - (im.get_height() >> 1) + bob)
		unbig(c)
		return
	var ct: Texture2D = Art.tex.get("coin")
	if ct == null:
		unbig(c)
		return
	var f = int(Art.meta["coin"]["frames"])
	var fw = ct.get_width() / f
	sheet(c, ct, f, floori(t * 10 + co.x * 0.01) % f, sx(co.x) - (fw >> 1), n(co.y) - (ct.get_height() >> 1) + (0.0 if f > 1 else bob))
	unbig(c)

## Mounts waiting on the path: a warm glow and a bouncing arrow say "come here", not "watch out".
## The rare floating things: a life (a heart) or a brake (an hourglass) in a glowing bubble.
var slow_icon: Texture2D = null
func _draw_bonuses(c: CanvasItem) -> void:
	if slow_icon == null and ResourceLoader.exists("res://assets/img/ico-slow.png"):
		slow_icon = load("res://assets/img/ico-slow.png")
	for it in run.bonuses:
		var x = sx(it.x)
		if x > view_w + 30 or x < -CULL:
			continue
		var y = n(it.y)
		if it.kind == "feather" or it.kind == "urn":   # 0.47: a toucan's feather, an urn (golden glow, rocking)
			var urn = it.kind == "urn"
			glow(c, x, y, (26 if urn else 20) + 2 * sin(t * 5), Color(1, 0.8, 0.3, 0.5 if urn else 0.35))
			var pic: Texture2D = Art.tex.get("pick-" + it.kind)
			if pic != null:
				c.draw_set_transform(Vector2(x, y), (0.12 if urn else 0.3) * sin(t * 3 + it.ph), Vector2(SIZE, SIZE))
				c.draw_texture(pic, Vector2(-pic.get_width() / 2.0, -pic.get_height() / 2.0))
				c.draw_set_transform(Vector2.ZERO)
			if sin(t * 6 + it.ph * 3) > 0.6:         # a glint
				rect(c, x + 6, y - 9, 1, 3, Color.WHITE)
				rect(c, x + 5, y - 8, 3, 1, Color.WHITE)
			continue
		var life = it.kind == "life"
		var tint = Color(1, 0.3, 0.42) if life else Color(0.45, 0.85, 1)
		if not life:                                 # the hourglass: bigger, out of any bubble, rocking
			glow(c, x, y, 22 + 2 * sin(t * 5), Color(tint.r, tint.g, tint.b, 0.35))
			if slow_icon != null:
				c.draw_set_transform(Vector2(x, y), 0.18 * sin(t * 3 + it.ph), Vector2(SIZE, SIZE))
				c.draw_texture_rect(slow_icon, Rect2(-12, -12, 24, 24), false)
				c.draw_set_transform(Vector2.ZERO)
			continue
		glow(c, x, y, 20 + 2 * sin(t * 5), Color(tint.r, tint.g, tint.b, 0.45))
		big(c, x, y)
		c.draw_circle(Vector2(x, y), 10, Color(1, 1, 1, 0.16))
		c.draw_arc(Vector2(x, y), 10, 0, TAU, 24, Color(1, 1, 1, 0.75), 1)
		var im: Texture2D = Art.tex.get("heart") if life else slow_icon
		if im != null:
			c.draw_texture_rect(im, Rect2(x - 7, y - 7, 14, 14), false)
		unbig(c)
		if sin(t * 6 + it.ph * 3) > 0.6:             # a glint
			rect(c, x + 5, y - 8, 1, 3, Color.WHITE)
			rect(c, x + 4, y - 7, 3, 1, Color.WHITE)

## The fire round a flying arrow: a glow, flames streaming behind it, its shaft white-hot.
func _flames(c: CanvasItem, x0: float, fw: float, cy: float, ph: float) -> void:
	glow(c, x0 + fw * 0.6, cy, 22, Color(1, 0.45, 0.08, 0.55))
	var flick = floori(t * 24 + ph * 7)
	var cols = [Color("#ff2e1f"), Color("#ff7a1a"), Color("#ffd23c"), Color("#fff3a0")]
	for k in 7:
		var fh = maxf(2, 18 - k * 2.4 + float((flick + k) % 3) * 2)
		var fx = snap(x0 + fw * 0.3 + k * 6)
		rect(c, fx, snap(cy - fh / 2), 7, fh, cols[(k + flick) % 3])
	rect(c, snap(x0 + 2), snap(cy - 1), fw * 0.8, 2, cols[3])

func _draw_items(c: CanvasItem) -> void:
	_draw_bonuses(c)
	for it in run.items:
		var x = sx(it.x)
		var f = floor_px(x)
		var im: Texture2D = Art.tex.get("mount-" + it.kind)
		if x > view_w + 80 or x < -CULL or im == null:
			continue
		var bounce = roundf(absf(sin(t * 5)) * 6)
		var warm = Color(1, 224 / 255.0, 120 / 255.0, 0.42 + 0.14 * sin(t * 5))
		if it.kind == "gorilla":
			var H: Texture2D = Art.tex.get("mount-gorilla-hang")
			if H == null:
				continue
			var M: Dictionary = Art.meta["mounts"]["gorilla-hang"]
			var cw = H.get_width() / float(M["frames"])
			var top = f - n(Game.PERCH) - H.get_height()
			var left = snap(x + 12 - float(M["seatX"]))
			glow(c, left + cw * 0.45, top + H.get_height() * 0.55, 72, warm)
			rect(c, snap(x + 11), -8, 4, top + 14, INK)                 # the vine it hangs from
			rect(c, snap(x + 12), -8, 2, top + 14, Color("#5d8a2c"))
			region(c, H, cw * (floori(t * 6 + it.ph) % int(M["frames"])), 0, cw, H.get_height(), left, top, cw, H.get_height())
			chevron(c, x + 12, top + H.get_height() + 8 + bounce, -1, Color("#ffd35c"), 6)   # an arrow under it: up there
			continue
		if it.kind == "rhino":                       # head down in the grass, nibbling
			glow(c, x + 6, f - 28, 60, warm)
			shadow(c, x + 12, f - 1, 64)
			c.draw_set_transform_matrix(Transform2D(0.03 * sin(t * 6 + it.ph), Vector2(x - 30, f)))
			draw_mount(c, "rhino", int(Art.meta["mounts"]["rhino"].get("graze", 1)), 30, 0, 0)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			for k in 3:
				var up = fmod(t * 9 + k * 2.3 + it.ph, 3)
				rect(c, snap(x + 30 + k * 3), f - 3 - roundf(up * 2), 1, 3, Color("#7bd13c"))
			chevron(c, x + 6, f - im.get_height() - 6 - bounce, 1, Color("#ffd35c"), 6)
			continue
		var foot = seat_floor(it.kind, n(it.y) - 10)   # the dragonfly, zigzagging on ahead
		glow(c, x + 6, n(it.y) - 14, 60, warm)
		shadow(c, x + 6, f - 1, 30)
		draw_mount(c, it.kind, floori(t * 16) % 4, x, foot, 0)
		chevron(c, x + 6, n(it.y) - 52 - bounce, 1, Color("#ffd35c"), 6)

func _draw_obstacles(c: CanvasItem) -> void:
	var stack := {}                                  # warnings on one line: side by side, none hiding another
	var lines: Array = []
	for o in run.obs:
		if o.kind == "dart" and o.state == "warn" and not o.gone:
			var ly = n(o.y) + n(o.h) / 2
			var k = 0
			for q_ in lines:
				if absf(q_ - ly) < 30:
					k += 1
			lines.append(ly)
			stack[o] = k
	for o in run.obs:
		var x = sx(o.x)
		var y = n(o.y)
		var foot = n(o.y + o.h)
		if (x > view_w + 10 and not (o.kind == "dart" and o.state == "warn")) or x < -CULL:
			continue                                 # a fonceur waiting off screen still shows its warning
		if o.kind == "eagle":                        # (0.60) the eagle's boxes: it is drawn by _draw_eagle
			continue
		if o.kind == "hail":                         # ... the storm's hail
			var hl: Texture2D = Art.tex.get("hail")
			if hl != null and not o.gone:
				var hs = (o.w / PIXEL) / hl.get_width() * 1.25
				c.draw_set_transform_matrix(Transform2D(t * 2 + o.x, Vector2(sx(o.x + o.w / 2), n(o.y + o.h / 2))).scaled_local(Vector2(hs, hs)))
				c.draw_texture(hl, Vector2(-hl.get_width() / 2.0, -hl.get_height() / 2.0))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		if o.kind == "acid":                         # the plant's acid: a glowing ball in the air, a bubbling puddle on the floor
			var w = n(o.w)
			var cx = x + w / 2
			if o.drop:                               # its shadow on the floor shows where it will land
				var f = floor_px(cx)
				var k = clampf((y + 60) / (f + 20), 0, 1)
				rect(c, snap(cx - 4 - 10 * k), f - 2, snap(8 + 20 * k), 3, Color(20 / 255.0, 40 / 255.0, 6 / 255.0, 0.25 + 0.4 * k))
				rect(c, snap(cx - 2 - 6 * k), f - 1, snap(4 + 12 * k), 1, Color(168 / 255.0, 1, 60 / 255.0, 0.2 + 0.4 * k))
			if o.puddle:
				c.draw_texture_rect(Art.radial, Rect2(x - w * 0.2, foot - 30, w * 1.4, 34), false, Color(168 / 255.0, 1, 60 / 255.0, 0.35 + 0.15 * sin(t * 6 + o.x)))
				rect(c, x + 4, foot - 11, w - 8, 12, INK)
				rect(c, x, foot - 8, w, 9, INK)
				rect(c, x + 5, foot - 10, w - 10, 10, Color("#5cd23c"))
				rect(c, x + 1, foot - 7, w - 2, 7, Color("#5cd23c"))
				rect(c, x + 7, foot - 10, w - 14, 3, Color("#a8ff3c"))
				rect(c, x + 10, foot - 10, w - 20, 1, Color("#e8ffb0"))
				for k in 4:
					var up = fmod(t * 2.5 + k * 0.29 + o.x * 0.01, 1.0)
					rect(c, snap(x + 8 + k * (w - 16) / 3), foot - 12 - roundf(up * 12), 3, 3, Color("#e8ffb0", 1 - up))
			else:
				var r = w / 2
				var cy = y + r
				glow(c, cx, cy, r + 6, Color("#8cf03c", 0.6))
				c.draw_circle(Vector2(cx, cy), r + 1, INK)
				c.draw_circle(Vector2(cx, cy), r, Color("#2f9a2a"))
				c.draw_circle(Vector2(cx - 1, cy - 1), r * 0.72, Color("#8cf03c"))
				c.draw_circle(Vector2(cx - 2, cy - 2), r * 0.32, Color("#f4ffc8"))
				for k in range(1, 4):                # dripping trail
					rect(c, snap(cx + k * 6), snap(cy - 1 + sin(t * 20 + k) * 2), 3, 3, Color(168 / 255.0, 1, 60 / 255.0, 0.5))
			continue
		if o.kind == "spikes":                       # (0.87) level 3's spikes
			_draw_spikes(c, o)
			continue
		if o.kind == "bramble":
			_draw_bramble(c, o, x)
			continue
		if o.kind == "shroom":                       # (19/12) the bouncing mushroom: pressed, stretched, at rest
			var sh: Texture2D = Art.tex.get("shroom-cave" if o.biome == 3 else "shroom")
			if sh != null:
				var fw_ = sh.get_width() / 3.0
				var fr = 1 if o.squash > 0.72 else (2 if o.squash > 0.3 else 0)
				var hop_ = 1.0 if fr == 0 and sin(t * 5 + o.x) > 0.55 else 0.0   # (alive: the cap breathes)
				shadow(c, x + n(o.w) / 2, foot - 1, fw_ - 10)
				region(c, sh, fr * fw_, 0, fw_, sh.get_height(), snap(x + n(o.w) / 2 - fw_ / 2), foot - sh.get_height() + 5 + hop_, fw_, sh.get_height())
			continue
		if o.kind == "hover" and o.tuft and not o.ghost:   # (_draw_tufts)
			continue
		if o.kind == "wall" or o.kind == "herse":    # (0.87) drawn before the vault (_draw_walls)
			continue
		if o.kind == "pinnacle":                     # (0.53) a rock pinnacle out of the heights' mist
			var pin: Texture2D = Art.tex.get("pinnacle")
			if pin != null:
				blit(c, pin, snap(x + n(o.w) / 2 - pin.get_width() / 2.0), y - 16)
			continue
		if not ROLE.has(o.kind):
			continue
		var name: String = ROLE[o.kind][o.biome]
		if o.plant and o.biome == 0 and Art.haz.has("snapper"):   # (19/12) the ground of its sections: the plants
			name = "snapper"
		if o.kind == "hover" and o.biome == 0:          # the forest's hanging dangers: its spiders
			name = "spider-mid" if o.mid else "spider-low"
		if name == "sky-lily" and o.big and Art.haz.has("sky-lily-big"):
			name = "sky-lily-big"                        # (0.74) a big one, wide
		elif name == "sky-lily" and (o.amp > 0 or o.osc > 0) and Art.haz.has("sky-lily-am"):
			name = "sky-lily-am"                         # (0.72) a mobile one (AM): the red lily pad (0.74: it swings)
		if not Art.haz.has(name):
			continue
		var H: Dictionary = Art.haz[name]
		var im: Texture2D = H["ghost"] if o.ghost else H["tex"]
		var pad = 1 if o.ghost else int(H["pad"])
		var frames = int(H["frames"])
		var fw = im.get_width() / float(frames)
		var cx = x + n(o.w) / 2
		var cy = y + n(o.h) / 2
		var mod = Color(1, 1, 1, 0.78 + 0.1 * sin(t * 6 + o.x)) if o.ghost else Color.WHITE
		if o.kind == "hover" and o.biome != 0 and (o.amp > 0 or o.beat > 0) and not o.ghost and not name.begins_with("sky-lily"):
			mod = Color(1.0, 0.5, 0.42)              # (0.64) a mobile one (AM): a drone or a bat in red, as the forest's red spiders
		if o.kind == "spiky":                        # on the floor
			var shut = name == "beartrap" and absf(cx - n(run.sx)) < 30    # the trap snaps as he goes over it
			var hop = -1.0 if (name == "spiky" and sin(t * 6 + o.x) > 0.6) else 0.0
			shadow(c, cx, foot - 1, (fw - 2 * pad) * SIZE)
			big(c, cx, foot)
			var fr = 1 if shut else 0
			if name == "snapper":
				fr = _snap_frame(o, cx - n(run.sx))
				hop = 0.0
			sheet(c, im, frames, fr, snap(cx - fw / 2), foot - im.get_height() + pad + hop + SINK.get(name, 0), mod)
			unbig(c)
			if name == "spikebot" and sin(t * 8 + o.x) > 0:   # its eye, blinking
				glow(c, cx, foot - im.get_height() + 3, 9, Color(90 / 255.0, 240 / 255.0, 1, 0.8))
		elif o.kind == "dart":                       # a "!" at the edge, at its height; then across in one go
			if o.state == "warn":
				warn_mark(c, (roundf(view_w * 0.64) if shift else view_w - 20 - (acts_w if cy > 236 else 0.0)) - stack.get(o, 0) * 27, cy, o.t)
				if name == "rocket" and not shift:   # (0.59) the heights: a pygmy on his glider, who fires it
					var gl: Texture2D = Art.tex.get("glider")
					if gl != null:
						blit(c, gl, snap(view_w - 30 - stack.get(o, 0) * 27), snap(cy - gl.get_height() - 4 + sin(t * 4 + o.ph) * 2), true)
			elif o.state == "go":
				var frame = floori(t * (14 if name == "fly" else (12 if name == "rocket" else 9)) + o.ph) % frames if frames > 1 else 0
				var x0 = snap(cx - fw / 2)
				big(c, cx, cy)
				for k in 3:                          # the wind it leaves behind
					rect(c, x0 + fw - 4 + k * 6, snap(cy - 6 + k * 6), 14 + k * 4, 1, Color(1, 1, 1, 0.45))
				if name == "missile" or name == "rocket":
					rect(c, x0 + fw - 2, snap(cy - 2), 4 + roundf(randf() * 4), 4, Color("#ffd35c") if floori(t * 30) % 2 == 1 else Color("#ff7a2a"))
				if name == "arrow":                  # the dungeon's arrows burn: taller and brighter against the dark
					_flames(c, x0, fw, cy, o.ph)
				sheet(c, im, frames, frame, x0, snap(cy - im.get_height() / 2.0), mod)
				unbig(c)
		else:                                        # hanging still in mid-air, alive all the same
			var bob = sin(t * 3 + o.ph) * 2
			var top = snap(cy - im.get_height() / 2.0 + bob)
			var frame = 0
			if name.begins_with("spider"):               # (its thread down to its back, it is 15 % bigger: 0.49)
				var from = -8.0
				for pl in run.plats:                   # (19/12) from the walkway it hangs under, if any
					if pl.kind == "branch" and pl.y < o.y + o.h / 2 and o.x + o.w / 2 > pl.x + 20 and o.x + o.w / 2 < pl.x + pl.w - 20:
						from = maxf(from, n(pl.y) + 10)
				rect(c, snap(cx), from, 1, snap(cy - (im.get_height() / 2.0 - bob) * SIZE) + 2 - from, Color(235 / 255.0, 240 / 255.0, 1, 0.8))
				frame = floori(t * 3 + o.ph) % 2
			if name == "bat":
				frame = 1 + (floori(t * 12 + o.ph) & 1)
			if name.begins_with("sky-lily"):          # (0.72) its leaf wings beating, drops falling
				frame = floori(t * 11 + o.ph * 5) % frames
			if name == "idol":                       # the glow of its eyes and runes
				glow(c, cx, top + im.get_height() * 0.4, 20, Color(1, 150 / 255.0, 40 / 255.0, 0.35 + 0.15 * sin(t * 4 + o.ph)))
			var fl = floor_px(cx)
			if o.biome != Game.SKY and not run.gulf:   # (no shadow on the heights' mist)
				shadow(c, cx, fl - 1, maxf(8, 20 - (int(fl - top) >> 4)))
			big(c, cx, cy)
			sheet(c, im, frames, frame, snap(cx - fw / 2), top, mod)
			if name == "drone":
				var w = 6 + roundf(absf(sin(t * 40)) * 5)
				rect(c, snap(cx - fw / 2 + 2), top + 1, w, 1, Color(220 / 255.0, 240 / 255.0, 1, 0.5))
				rect(c, snap(cx + fw / 2 - 2 - w), top + 1, w, 1, Color(220 / 255.0, 240 / 255.0, 1, 0.5))
			unbig(c)
		if o.ghost:                                  # tipsy and harmless: hiccuping bubbles
			for k in 3:
				var up = fmod(t * 14 + k * 9 + o.x, 22)
				rect(c, snap(cx - 8 + k * 7 + sin(up * 0.6 + k) * 2), y - 2 - up, 2, 2, Color("#eafcff", 0.7 * (1 - up / 22)))

# ---------- in front of the hero ----------

func _draw_front(c: CanvasItem) -> void:
	if run == null or not Art.ready:
		return
	if bare:                                         # (0.73) the preview's floor, over what sinks into it
		rect(c, -view_w, n(Game.GROUND), view_w * 3, VH, Color("#0c1219"))
		rect(c, -view_w, n(Game.GROUND), view_w * 3, 1, Color("#2b3b2f"))
		return
	plant_mound(c)
	_trans_front(c)                                  # (0.83) the gate's front: he goes in through it
	var cam = run.cam / PIXEL
	var mist: Texture2D = Art.tex.get("heights-mist")
	if run.gulf or run.prev_biome == Gulf.ID:        # (23/12) the Gulf's mist, in front of him too
		var gm: Texture2D = Art.tex.get("gulf-mist")
		var gx = view_w if run.biome == Gulf.ID else clampf(run.biome_x / PIXEL - cam, 0, view_w)
		if gm != null and gx > 0:
			strip(c, gm, cam * 1.25, GN - 2, Rect2(0, -400, gx, 1200))
	if mist != null and (run.biome == Game.SKY or run.prev_biome == Game.SKY):   # (0.53) the heights' mist, in front:
		var bx = run.biome_x / PIXEL - cam                                       # he sinks into it
		var x0 = clampf(bx, 0, view_w) if run.biome == Game.SKY else 0.0
		var x1 = view_w if run.biome == Game.SKY else clampf(bx, 0, view_w)
		if x1 > x0:
			strip(c, mist, cam * 1.2, GN - 6, Rect2(x0, -400, x1 - x0, 1200))
	var pillars: Texture2D = Art.tex.get("temple-front")    # (0.50) the temple's jaguar pillars, in front of him
	if pillars != null and snap(TEMPLE_X - cam) > -pillars.get_width():
		region(c, pillars, 0, 0, pillars.get_width(), TEMPLE_FLOOR - PORCH_CUT, snap(TEMPLE_X - cam), GN - TEMPLE_FLOOR, pillars.get_width(), TEMPLE_FLOOR - PORCH_CUT)
	draw_home_scene(c)                               # (0.66) the pygmies by the temple (0.68: in front of its pillars,
	# which hid them)
	if run.p.ball != null and run.p.ball.kind == "log" and not run.dead:
		ribs(c, run.p.ball, true)                    # he rolls inside the trunk, not in front of it
	_draw_swarm(c)
	for qp in run.parts:
		if qp.shard >= 0:                            # a quarter of the smashed scenery's own picture, spinning
			var im: Texture2D = Art.decor[qp.biome]
			if im == null:
				continue
			var hw = im.get_width() / 2.0
			var hh = im.get_height() / 2.0
			c.draw_set_transform_matrix(Transform2D(qp.rot, Vector2(sx(qp.x), n(qp.y))))
			region(c, im, (qp.shard % 2) * hw, (qp.shard >> 1) * hh, hw, hh, -hw / 2, -hh / 2, hw, hh, Color(1, 1, 1, minf(1, 3 * (1 - qp.life / qp.span))))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		if qp.shard <= -3:                           # (0.87) a stone of a broken wall of the Brèches (its own, cut
			var wb: Texture2D = Art.tex.get("dungeon-breach")   # out of its picture), tumbling
			var stones: Array = Art.meta.get("gates", {}).get("breach", {}).get("stones", [])
			var k = -3 - qp.shard
			if wb != null and k < stones.size():
				var st: Array = stones[k]
				var w = float(st[2])
				var h = float(st[3])
				c.draw_set_transform_matrix(Transform2D(qp.rot, Vector2(sx(qp.x), n(qp.y))))
				region(c, wb, float(st[0]), float(st[1]), w, h, -w / 2, -h / 2, w, h, Color(1, 1, 1, minf(1, 3 * (1 - qp.life / qp.span))))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		if qp.shard == -2:                           # a stick of TNT, spinning, its fuse lit
			c.draw_set_transform_matrix(Transform2D(qp.rot, Vector2(sx(qp.x), n(qp.y))))
			rect(c, -1.5, -6, 3, 12, Color("#d8352a"))
			rect(c, -1.5, -6, 3, 2, Color("#f4f0e0"))
			rect(c, -0.5, -9, 1, 3, Color("#3a2a1a"))
			if floori(t * 30) % 2 == 0:
				rect(c, -1, -11, 2, 2, Color("#ffd35c"))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		var col: Color = qp.c
		col.a = clampf(1 - qp.life / qp.span, 0, 1)
		var s = maxf(1, roundf(qp.s / PIXEL))
		rect(c, sx(qp.x), n(qp.y), s, s, col)
	var mk: Texture2D = Art.tex.get("monkey")
	if mk != null:
		for m in run.monkeys:                        # up in the vines at the top of the frame; they wave once greeted
			var fw = mk.get_width() / 2.0
			var greeted: bool = m.seen >= 0 and run.t - m.seen < 2.5
			var frame = floori(t * (7 if greeted else 1.6) + m.ph) % 2
			region(c, mk, frame * fw, 0, fw, mk.get_height(), sx(m.x) - floorf(fw / 2), (-2 + (3 if frame == 1 else 0)) if greeted else -2.0, fw, mk.get_height())
	# closest layer: weather, then the leaves along the bottom and top edges. The faster the run, the
	# fainter these leaves: they race past the eye and would hide what is coming.
	Ambient.draw_weather(c, cam, t, view_w)
	if run.biome == Game.SKY or run.prev_biome == Game.SKY:
		_draw_sky_front(c)                           # (0.70) pinnacles in front: silhouettes only
	var fast = clampf((run.speed - 480) / 380, 0, 1)
	var mod = Color(1, 1, 1, (1 - 0.7 * fast) * (1 - lift / HOME_LIFT))   # (0.73: none on the home screen, where the
	# lifted floor brought the bottom ones into the earth between the panels: dark shapes there)
	var edge = snap(run.biome_x / PIXEL - cam)       # (0.83) each scenery's leaves in its stretch, a ragged line
	_by_pieces(edge, func(S, x0, x1, y0, y1): edges(c, S["fore"], Rect2(x0, y0, x1 - x0, y1 - y0), mod), _fore_bands, 2.0, 1)   # where they meet
	_draw_dive(c)                                    # (23/12) through the mist, down to the Gulf
	_draw_shots(c)                                   # Fana de TNT: the sticks in the air
	if hitbox and not run.dead:
		_draw_hitboxes(c)

const HIT_COLOURS := {"hero": Color("#ff3b4e"), "danger": Color("#ff9f1a"), "ghost": Color("#7fd8ff"), "waiting": Color(1, 0.62, 0.1, 0.45), "coins": Color("#ffe36a"), "ledge": Color("#7bd13c")}

func _draw_hitboxes(c: CanvasItem) -> void:
	var H = Game.hitboxes(run)
	var cam = run.cam / PIXEL
	var pts = PackedVector2Array()
	var x = 0.0
	while x <= view_w:                               # the floor
		pts.append(Vector2(x, Game.floor_at(run, (cam + x) * PIXEL) / PIXEL))
		x += 4
	c.draw_polyline(pts, Color(0.36, 0.95, 0.88, 0.7), 1)
	for b in H["boxes"]:
		var col: Color = HIT_COLOURS[b["kind"]]
		if b["kind"] == "ledge":
			c.draw_line(Vector2(b["L"] / PIXEL - cam, b["T"] / PIXEL), Vector2(b["R"] / PIXEL - cam, b["T"] / PIXEL), col, 1)
		else:
			c.draw_rect(Rect2(b["L"] / PIXEL - cam, b["T"] / PIXEL, (b["R"] - b["L"]) / PIXEL, (b["B"] - b["T"]) / PIXEL), col, false, 1)
	if H["coin"] != null:
		c.draw_arc(Vector2(H["coin"]["x"] / PIXEL - cam, H["coin"]["y"] / PIXEL), H["coin"]["r"] / PIXEL, 0, TAU, 32, HIT_COLOURS["coins"], 1)

func edges(c: CanvasItem, F: Dictionary, clip: Rect2, mod: Color) -> void:
	var cam = run.cam / PIXEL
	var lay = func(im: Texture2D, par: float, y: float) -> void:
		var off = cam * par
		var w = float(im.get_width())
		var i = floori((off + clip.position.x) / w)
		while i * w - off < clip.end.x:
			region_clip(c, im, Rect2(0, 0, w, im.get_height()), Rect2(snap(i * w - off), y, w, im.get_height()), clip, false, mod)
			i += 1
	lay.call(F["high"][0], 1.1, -3)
	lay.call(F["low"][0], 1.15, VH - F["low"][0].get_height() + 2)
	lay.call(F["high"][1], 1.45, -5)
	lay.call(F["low"][1], 1.6, VH - F["low"][1].get_height() + 3)

## The follower monsters: one per lane taken, a flashing band along each of those lanes, then the rush;
## in the city, drones that stay put and fire a laser along their lanes.
func _draw_swarm(c: CanvasItem) -> void:
	var f = run.fm
	if f == null:
		return
	var soon = Game.laser_in(f)                      # (0.56) the floor's lane aimed at: when to jump, over him
	var threat = Game.fm_threat(run)                 # (0.74) a lane aimed at crosses him: a red « ! » over him
	if soon < JUMP_CUE and soon > -Game.LASER_LIVE and not run.dead and Game.laser_jump(run):
		var hx = n(run.sx)
		var hy = n(run.p.y) - 70
		label(c, "SAUTE !", hx + 10, hy - 3 * pow(sin(t * 18), 2), Color("#ffd35c") if floori(t * 12) % 2 == 0 else Color("#ff5a6e"), false, true, 16)
	elif threat and f.t > 0.15:
		var hx2 = n(run.sx)
		var hy2 = n(run.p.y - (Game.BALL_TALL if run.ball_on else Game.HERO_H)) - 14
		if hy2 < 16:                                 # (up under the ceiling: beside his head, not off the screen)
			hy2 = maxf(16.0, hy2 + 30)
			hx2 += 26
		var on = floori(t * 10) % 2 == 0
		glow(c, hx2, hy2, 16, Color(1, 0.25, 0.3, 0.45 if on else 0.25))
		label(c, "!", hx2 - 3, hy2 - 9 - 2 * pow(sin(t * 18), 2), Color("#ff3b4e") if on else Color("#ffd35c"), false, true, 20)
	var name: String = ROLE["swarm"][f.biome]
	var H = Art.haz.get(name)
	var cx = n(f.sx)
	var aiming: bool = f.phase == "aim"
	var step = n(Game.FM_STEP)
	var pulse = pow(sin(t * 12), 2)
	for k in f.act.size():
		if not f.act[k] or cx < -CULL:
			continue
		var cy = n(Game.fm_y(k, f.wide))             # (0.80: spread up to the ceiling when he can fly)
		var band = (step - 6) * Game.FM_THICK        # thinner than a lane (Game.FM_THICK), in its middle
		var top = cy - band / 2 - 3
		var mine = threat and absf(Game.fm_y(k, f.wide) - (run.p.y - Game.HERO_H / 2)) < Game.FM_STEP * 0.75
		if aiming and f.t > 0.3 and not f.ghost:     # a band that fades in from the left, runs under them, and fades out behind
			var end = cx + 40
			var a = (0.12 + 0.1 * pulse) * (2.2 if mine else 1.0)   # (0.74) his own lane: twice as bright
			var red0 = Color(1, 70 / 255.0, 70 / 255.0, 0)
			var red = Color(1, 70 / 255.0, 70 / 255.0, a)
			var s2 = maxf(0.5, 1 - 60 / end) * end
			hgrad(c, 0, end * 0.5, top + 3, band, red0, red)
			hgrad(c, end * 0.5, s2, top + 3, band, red, red)
			hgrad(c, s2, end, top + 3, band, red, red0)
			var x = -fmod(t * 60, 16)
			while x < end:
				var fade = clampf(minf(x / (end * 0.5), (end - x) / 60), 0, 1)
				var col = Color(1, 96 / 255.0, 96 / 255.0, (0.55 + 0.35 * pulse) * fade)
				rect(c, snap(x), snap(top + 3), 9, 2, col)
				rect(c, snap(x), snap(top + band + 1), 9, 2, col)
				x += 16
		var due = Game.laser_in(f)                   # (0.56) a ring closing on the drone: the beam burns when it is shut
		if f.biome == 2 and not f.ghost and due > 0 and due <= Game.LASER_TICKS[0]:
			var rr = 5 + 34 * due / Game.LASER_TICKS[0]
			c.draw_arc(Vector2(cx, cy), rr, 0, TAU, 28, Color(1, 0.35, 0.45, 0.9), 2.0)
			c.draw_arc(Vector2(cx, cy), rr + 3, 0, TAU, 28, Color(1, 1, 1, 0.35), 1.0)
		if f.phase == "fire" and not f.ghost:        # the laser: a flicker while it charges, then the beam
			var h = n(Game.LASER_H)
			var x1 = cx - 18
			if f.t < Game.LASER_ON:
				if floori(t * 40) % 2 == 1:
					rect(c, 0, snap(cy), x1, 1, Color(1, 90 / 255.0, 120 / 255.0, 0.8))
			elif f.t < Game.LASER_END:
				var k2: float = 1.0 if f.t < Game.LASER_OFF else 1 - (f.t - Game.LASER_OFF) / (Game.LASER_END - Game.LASER_OFF)
				var hh = h * k2
				rect(c, 0, snap(cy - hh / 2 - 2), x1, hh + 4, Color(1, 40 / 255.0, 90 / 255.0, 0.45 * k2))
				rect(c, 0, snap(cy - hh / 4), x1, hh / 2, Color(1, 140 / 255.0, 170 / 255.0, 0.9 * k2))
				rect(c, 0, snap(cy - 1), x1, 2, Color(1, 1, 1, k2))
		var alpha = 0.78 if f.ghost else 1.0
		var jx = sin(t * 9 + k * 2.1) * 2.5
		var jy = cos(t * 11 + k * 1.7) * 2.5
		if name == "wisp" or H == null:              # a will-o'-the-wisp: a flame of pale light
			var r = 9 + sin(t * 9 + k) * 1.5
			glow(c, cx + jx, cy + jy, r * 2, Color(120 / 255.0, 1, 220 / 255.0, 0.85 * alpha))
			glow(c, cx + jx, cy + jy, r, Color(230 / 255.0, 1, 250 / 255.0, 0.95 * alpha))
			rect(c, snap(cx + jx - 4), snap(cy + jy - 2), 2, 3, INK)    # two dark eyes
			rect(c, snap(cx + jx + 2), snap(cy + jy - 2), 2, 3, INK)
		else:
			var im: Texture2D = H["ghost"] if f.ghost else H["tex"]
			var frames = int(H["frames"])
			var fw = im.get_width() / float(frames)
			var frame = 0
			if name == "sky-toucan":                 # (0.72) the toucans: a whole beat of their wings, faster as they fire
				frame = floori(t * (13 if aiming else 20) + k * 3) % frames
			elif frames > 1:
				frame = [0, 1, 2, 1][floori(t * 22 + k) % 4] if aiming else (3 if floori(t * 24 + k) % 2 == 1 else 1)
			var still = 0.4 if name == "drone-big" else 1.0
			var sc = clampf(Game.FM_THICK / 0.65, 0.5, 1.5) * 0.8 * SIZE   # (smaller with the band: 0.8 of its picture at 65 %)
			if name == "sky-toucan":
				sc *= 0.8                            # (its picture is bigger than a mosquito's)
			c.draw_set_transform_matrix(Transform2D(0, Vector2(cx + jx * still, cy + jy * still)).scaled_local(Vector2(sc, sc)))
			sheet(c, im, frames, frame, -fw / 2, -im.get_height() / 2.0, Color(1, 1, 1, alpha))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			if name == "wasp":
				rect(c, snap(cx + jx - 4), snap(cy + jy - im.get_height() / 2.0 - 2 + (floori(t * 30) % 2) * 2), 10, 2, Color(235 / 255.0, 245 / 255.0, 1, 0.55 * alpha))

# ---------- full screen, never shaken ----------

func _draw_over(c: CanvasItem) -> void:
	if run == null or bare:
		return
	if not run.rivals.is_empty():
		_draw_rival_names(c)
	if not run.board.is_empty():
		_draw_race_board(c)
	_draw_dir(c)                                     # (0.82) P.I.F. and Pépito on the way: over the scenery, crisp
	_draw_pops(c)                                    # (12/12) « Frôlé ! »...: over him, crisp
	if run.boom > 0:
		rect(c, 0, 0, view_w, VH, Color(1, 244 / 255.0, 214 / 255.0, run.boom * 0.8 * flash_k))
	if run.flash > 0 and not show_dead:                 # (not in the photo of the fall)
		var fl = run.flash * flash_k                 # (0.89) a blow reddens the frame's edges, barely its middle: the road
		rect(c, 0, 0, view_w, VH, Color(1, 70 / 255.0, 90 / 255.0, fl * 0.08))   # ahead still read
		edge_glow(c, Color(1, 70 / 255.0, 90 / 255.0, fl * 0.62), 0.2, 0.28, 0.06)
	if run.slow.t > 0:                               # the Sablier: the world tinted blue; in its last seconds the tint
		var left = run.slow.t                       # blinks faster and faster, the edges flash and a count rises over him
		var u = Game.SLOW_WARN - left
		var on = left > Game.SLOW_WARN or floori(2 * (3 * u + 3 * u * u)) % 2 == 0
		if flash_k < 1.0:                            # (11/12) calmer flashes: a steady beat, once a second
			on = left > Game.SLOW_WARN or floori(2 * u) % 2 == 0
		rect(c, 0, 0, view_w, VH, Color(120 / 255.0, 200 / 255.0, 1, 0.16 if on else 0.05))
		if left <= Game.SLOW_WARN:
			if on:
				var pale = Color(214 / 255.0, 244 / 255.0, 1, 0.85)
				rect(c, 0, 0, view_w, 3, pale)
				rect(c, 0, VH - 3, view_w, 3, pale)
				rect(c, 0, 0, 3, VH, pale)
				rect(c, view_w - 3, 0, 3, VH, pale)
			draw_digit(c, ceili(left), n(run.sx), n(run.p.y) - 64, 3)
	if run.glitch > 0:                               # time tear
		var g = run.glitch
		rect(c, 0, 0, view_w, VH, Color(1, 1, 1, g * 0.45 * flash_k))
		for k in 6:
			rect(c, 0, roundf(randf() * VH), view_w, 1 + roundf(randf() * 6), Color(92 / 255.0, 242 / 255.0, 224 / 255.0, g * 0.5))

# ---------- (23/12) level 3, the Gulf (gulf.gd): its lianas ----------
const DRY := Color(2.6, 1.35, 0.6)     # a liana that will not hold
const IDLE := 44.0                     # how much of a liana hangs from its branch, waiting (art pixels)

## A braided liana from (x0, y0) to (x1, y1).
func _liana(c: CanvasItem, x0: float, y0: float, x1: float, y1: float, mod := Color.WHITE) -> void:
	var im: Texture2D = Art.tex.get("vine-rope")
	if im == null:
		return
	var w = float(im.get_width())
	var h = float(im.get_height())
	var ln = Vector2(x1 - x0, y1 - y0).length()
	c.draw_set_transform_matrix(Transform2D(atan2(-(x1 - x0), y1 - y0), Vector2(x0, y0)))
	var y = 0.0
	while y < ln:
		var part_ = minf(h, ln - y)
		region(c, im, 0, 0, w, part_, -w / 2, y, w, part_, mod)
		y += part_
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## Each liana's piece of branch, held from above, and what hangs from it; the one a press would take, lit.
func _draw_lianas(c: CanvasItem) -> void:
	if run.vines.is_empty():
		return
	var s = run.gulf_s
	var aim = null
	if s != null and s.vine == null and not s.ground and run.leap == null:
		aim = Gulf.target(s, run.vines)
	var bw = float(BRANCH["l"]) + float(BRANCH["r"]) + 4.0
	for v in run.vines:
		var x = snap(sx(v.x))
		if x < -80 or x > view_w + 80:
			continue
		var y = n(v.y)
		var mod = DRY if v.dry else Color.WHITE
		_liana(c, x - bw * 0.3, -8, x - bw * 0.3, y - 6)
		_liana(c, x + bw * 0.3, -8, x + bw * 0.3, y - 6)
		if v == aim:
			glow(c, x, y, 30 + 4 * sin(t * 9), Color(0.8, 1.0, 0.45, 0.75))
		if v.pl == null:
			v.pl = Game.Plat.new()
			v.pl.kind = "branch"
			v.pl.ph = v.ph
		_branch_pieces(c, Art.tex["branch-forest"], v.pl, snap(x - bw / 2), y - 8, bw)
		var used = s != null and s.vine == v
		if v.broke < 0 and not used:
			var a = 0.10 * sin(t * 1.7 + v.ph)
			var shake_ = 0.0
			_liana(c, x, y, x + sin(a) * IDLE + shake_, y + cos(a) * IDLE, mod)
		if v == aim:                                 # from his hands to it: what a press will do
			var hx = n(run.sx)
			var hy = n(run.p.y - Gulf.HAND)
			for i in range(1, 7):
				var u = fposmod(i / 7.0 + t * 0.9, 1.0)
				rect(c, snap(lerpf(hx, x, u)), snap(lerpf(hy, y, u)), 2, 2, Color(0.9, 1.0, 0.6, 0.75 * sin(PI * u)))

## The one he holds, taut from its branch to his hands (dry: it shivers before it goes).
func _draw_grip(c: CanvasItem) -> void:
	if not run.gulf or run.gulf_s == null or run.gulf_s.vine == null or run.leap != null:
		return
	var s = run.gulf_s
	var v = s.vine
	var x = snap(sx(v.x))
	var mod = Color.WHITE
	if v.dry:
		mod = DRY.lerp(Color(1.0, 0.35, 0.25), clampf(s.held_t / Gulf.DRY, 0, 1))
		x += roundf(sin(t * 60) * 1.5 * clampf(s.held_t / Gulf.DRY, 0, 1))
	_liana(c, x, n(v.y), n(run.sx), n(run.p.y - Gulf.HAND) + 3, mod)

## The dive: the mist comes up from below, all round him, then goes away over him.
func _draw_dive(c: CanvasItem) -> void:
	if run.plunge < 0:
		return
	var mist: Texture2D = Art.tex.get("heights-mist")
	if mist == null:
		return
	var h = float(mist.get_height())
	var white = Color("#dfeeea")
	var k = run.plunge / Gulf.DIVE
	if k < 1:
		var e = k * k * (3 - 2 * k)
		var y = lerpf(VH, -h, e)
		rect(c, 0, y + h * 0.7, view_w, VH * 2, white)
		strip(c, mist, run.cam / PIXEL * 1.1, y, Rect2(0, -400, view_w, 1200))
	else:
		var u = clampf((run.plunge - Gulf.DIVE) / (Gulf.FOG - Gulf.DIVE), 0, 1)
		var y = lerpf(VH + h, -h, u * u * (3 - 2 * u))
		rect(c, 0, -VH, view_w, VH + y - h * 0.7, white)
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, y)))
		strip(c, mist, run.cam / PIXEL * 1.1, 0, Rect2(0, -400, view_w, 1200))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
