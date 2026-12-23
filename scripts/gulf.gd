class_name Gulf
# (23/12, « fabriquer un nouveau LvL 3 ») Histoire, level 3: the Gulf, under the heights' mist. No floor: lianas.
# One command all along, the same press as everywhere: on something, it jumps; in the air, held, he hangs from the
# nearest liana ahead and swings; let go, he flies off with the speed he has. Falling out of the picture is a blow,
# and P.I.F. throws him back up.
#
# step() is the whole of his movement, on a small state of its own, without a single die: the game (move()) and the
# robot that checks the road (tests/gulf_086.gd) play by the very same rules.

const ID := 4                          # its number among the sceneries (Art.BIOMES)
const HAND := 80.0                     # his hands over his feet, hanging
const TOP := -40.0                     # his hands never higher than this (world y)
const DEEP := Game.GROUND + 90.0       # his feet lower than this: fallen
static var LENGTH := 1300.0            # metres of the level
static var GRAV := 1250.0
static var REACH := 470.0              # how far a liana can be taken
static var AHEAD := 430.0              # ... and how far in front of him
static var ROPE := [135.0, 300.0]      # the liana's length, shortest and longest
static var LOW := 480.0                # his hands never swing lower than this: a long liana pulls him up to it
static var REEL := 850.0               # ... at this speed
static var PUSH := 420.0               # what he adds with his legs, swinging forward
static var FAST := 1.5                 # his speed at the bottom of a swing at most, times the level's pace
static var KICK := 120.0               # a last push up as he lets go, past the bottom
static var CAP := 540.0                # the level's pace at most (units/s)
static var DRY := 1.15                 # seconds a dry liana holds
const JUMP := 690.0
const FALL_MAX := 900.0

class St:
	var x := 0.0
	var y := 0.0                       # his feet
	var vx := 0.0
	var vy := 0.0
	var ground := false
	var plat = null
	var off := 0.0                     # seconds since he left the ground (just off an edge, a press still jumps)
	var vine = null                    # the liana he hangs from
	var len_ := 0.0
	var th := 0.0                      # its angle (0 straight down, + forward)
	var om := 0.0
	var held_t := 0.0                  # how long he has been on it
	var last = null                    # the one he just left, not taken again at once
	var last_t := 9.0
	var want := false                  # the press not served yet: a liana as soon as one is in reach
	var ev := ""                       # what just happened: "jump", "grab", "let", "snap", "land"
	func copy() -> St:
		var s = St.new()
		s.x = x; s.y = y; s.vx = vx; s.vy = vy; s.ground = ground; s.plat = plat; s.off = off; s.vine = vine; s.len_ = len_
		s.th = th; s.om = om; s.held_t = held_t; s.last = last; s.last_t = last_t; s.want = want
		return s

class Vine:
	var x := 0.0
	var y := 0.0                       # its knot
	var dry := false                   # it holds DRY seconds only
	var broke := -1.0                  # when it snapped (run.t)
	var ph := 0.0
	var pl = null                      # its piece of branch, as render.gd draws it

## The liana a press takes now: the one ahead, neither under his nose nor too far, over his hands.
static func target(s: St, vines: Array):
	var best = null
	var score = INF
	var hy = s.y - HAND
	for v in vines:
		var dx = v.x - s.x
		if dx < -40.0 or dx > AHEAD or v.broke >= 0 or (v == s.last and s.last_t < 0.45):
			continue
		var dy = hy - v.y
		if dy < 40.0 or dx * dx + dy * dy > REACH * REACH:
			continue
		var k = absf(dx - 190.0) + absf(dy - 230.0) * 0.35
		if k < score:
			score = k
			best = v
	return best

static func _take(s: St, v) -> void:
	var dx = s.x - v.x
	var dy = s.y - HAND - v.y
	s.vine = v
	s.len_ = clampf(sqrt(dx * dx + dy * dy), ROPE[0], REACH)
	s.th = atan2(dx, dy)
	var along = s.vx * cos(s.th) - s.vy * sin(s.th)
	if s.vx > 0:                                     # (his fall becomes swing: nothing of it is lost for the player)
		along = maxf(along, 0.8 * sqrt(s.vx * s.vx + s.vy * s.vy))
	s.om = along / s.len_
	s.held_t = 0.0
	s.ground = false
	s.plat = null
	s.want = false
	s.ev = "grab"

static func _let(s: St, pace: float, snapped := false) -> void:
	var v = s.om * s.len_
	s.vx = clampf(v * cos(s.th), -400.0, 1250.0)
	s.vy = clampf(-v * sin(s.th), -950.0, 900.0)
	if s.om > 0 and not snapped:
		s.vx = maxf(s.vx, pace * 0.6)
		if s.th > 0.1:
			s.vy -= KICK
	s.last = s.vine
	s.last_t = 0.0
	s.vine = null
	s.off = 1.0
	s.ev = "snap" if snapped else "let"

static func step(s: St, d: float, pressed: bool, hold: bool, vines: Array, plats: Array, pace: float) -> void:
	s.ev = ""
	s.last_t += d
	if pressed:
		s.want = true
	if not hold and not pressed:
		s.want = false
	if s.vine != null:
		s.held_t += d
		var v = s.vine
		if v.dry and s.held_t > DRY:
			_let(s, pace, true)
			s.want = hold
		elif not hold:
			_let(s, pace)
	elif s.want:
		if s.ground or s.off < 0.1:
			s.vy = -JUMP
			s.ground = false
			s.plat = null
			s.off = 0.1
			s.ev = "jump"
		elif s.off > 0.24 or s.vy > -200:            # (a press held through a jump goes on to the liana)
			var t = target(s, vines)
			if t != null:
				_take(s, t)
	if s.vine != null:
		var v = s.vine
		var goal = clampf(s.len_, ROPE[0], minf(ROPE[1], LOW - v.y))
		var ln = move_toward(s.len_, goal, REEL * d)
		s.om *= s.len_ / ln                          # (pulled in: the same speed along)
		s.len_ = ln
		s.om -= GRAV / ln * sin(s.th) * d
		if s.om > 0 and s.th < 0.5 and s.om * ln < pace * FAST:
			s.om += PUSH / ln * d
		s.th += s.om * d
		if absf(s.th) > 1.4:
			s.th = clampf(s.th, -1.4, 1.4)
			s.om = 0.0
		s.x = v.x + ln * sin(s.th)
		s.y = v.y + ln * cos(s.th) + HAND
		s.vx = s.om * ln * cos(s.th)
		s.vy = -s.om * ln * sin(s.th)
		return
	if s.ground:
		s.vx = move_toward(s.vx, pace, 1400 * d)
		s.x += s.vx * d
		s.y = Game.top_at(s.plat, s.x)
		if s.x < s.plat.x - Game.HERO_HALF or s.x > s.plat.x + s.plat.w + Game.HERO_HALF:
			s.ground = false
			s.plat = null
			s.off = 0.0
			s.vy = 0.0
		return
	s.off += d
	var was = s.y
	s.vx = lerpf(s.vx, pace, 0.35 * d)
	s.vy = minf(FALL_MAX, s.vy + GRAV * d)
	s.x += s.vx * d
	s.y += s.vy * d
	if s.y - HAND < TOP:
		s.y = TOP + HAND
		s.vy = maxf(s.vy, 0.0)
	if s.vy > 0:
		for pl in plats:
			var top = Game.top_at(pl, s.x)
			if was <= top + 2.0 and s.y >= top and s.x > pl.x - Game.HERO_HALF and s.x < pl.x + pl.w + Game.HERO_HALF:
				s.y = top
				s.vy = 0.0
				s.ground = true
				s.plat = pl
				s.vx = clampf(s.vx, pace * 0.8, pace * 1.25)
				s.ev = "land"
				return

# ---------- the road ----------
# Laid liana by liana, each cell from a liana to the next, from the road's dice alone. A cell is one idea; the
# level goes from cells over islands (who falls lands and runs on) to dangers in the void.
#   calm     its coins along the swing                    net      an island under it: a fall is no fall
#   high     a spider at the top of the flight: let go early      low   ... at the bottom: let go late
#   plant    a carnivorous plant on an island under the swing: take the liana short
#   branch   a walkway to run on, a hedgehog on it, then the leap to the next liana
#   dry      a liana that gives way                       bats     one going up and down on the way
#   far      a long flight                                two      two lianas, gems for the one up high
const CELLS := {
	1: ["calm", "net", "net", "high", "branch", "low"],
	2: ["high", "low", "plant", "branch", "bats", "dry", "far", "two"],
	3: ["high", "low", "plant", "bats", "dry", "far", "two", "gate", "gate"],
}
static var SPACE := [430.0, 520.0]     # from a liana to the next: at the start, at the end
static var EASY := [0.5, 0.22]         # how often a cell without danger instead: at the start, at the end
static var only := ""                  # tests, films: this cell again and again

static func vine(run, x: float, y: float, dry := false):
	var v = Vine.new()
	v.x = x
	v.y = y
	v.dry = dry
	v.ph = Game.wrnd(0, TAU)
	run.vines.append(v)
	return v

static func pace_at(run, x: float) -> float:
	return clampf(400.0 + (x - run.gulf_x0) / (LENGTH * Game.PPM) * 140.0, 400.0, CAP)

## A danger hanging or flying there, its middle at (x, y); `amp`: how far up and down (a bat).
static func _foe(run, x: float, y: float, amp := 0.0):
	var o = Game.add_obs(run, x - Game.HOVER_W / 2, y - Game.HOVER_H / 2, Game.HOVER_W, Game.HOVER_H, "hover", false)
	o.biome = 3 if amp > 0 else 0                  # (a bat, or a spider on its thread)
	o.y0 = o.y
	o.amp = 0.0
	o.ph = Game.wrnd(0, TAU)
	o.beat = amp
	return o

static func _swing_coins(run, v, n := 5) -> void:
	var R = 235.0
	for i in n:
		var a = lerpf(-0.62, 0.7, i / float(n - 1))
		Game.coin(run, v.x + R * sin(a), minf(v.y + R, LOW - 20) + 40.0 - R * (1 - cos(a)))

static func _hop_coins(run, x: float, y: float, n := 3) -> void:
	for i in n:
		var u = i / float(n - 1) * 2 - 1
		Game.coin(run, x + u * 90, y + 40 * u * u)

static func lay(run, x: float) -> void:
	var W = Game.W
	if run.gulf_n == 0:                              # the first liana, right where he comes down
		vine(run, x + 40, 70.0)
		_swing_coins(run, run.vines[-1])
		run.gulf_n = 1
		run.gulf_y = 70.0
		run.next_x = x + 40
		return
	var k = clampf((x - run.gulf_x0) / (LENGTH * Game.PPM), 0.0, 1.0)
	var end = run.biome_x if run.biome != ID else INF   # where the next place's floor begins
	var calm = run.gulf_n < 3 or x > end - 1500.0 or x < run.calm_until
	var gap = lerpf(SPACE[0], SPACE[1], k) * W.randf_range(0.94, 1.06)
	var kind = "net" if run.gulf_n < 3 else "calm"
	if not calm:
		run.gulf_rest -= 1
		if run.gulf_rest <= 0:                       # a breath: a big island, coins, a crate
			run.gulf_rest = 6 + W.randi() % 3
			kind = "rest"
		else:
			var set_: Array = CELLS[clampi(1 + floori(k * 2.6 + W.randf() * 0.7), 1, 3)].filter(func(c): return c != run.gulf_last)
			kind = set_[W.randi() % set_.size()]
			if W.randf() < lerpf(EASY[0], EASY[1], k):   # (room to breathe between two dangers)
				kind = "net" if k < 0.4 else "calm"
	if only != "" and not calm:
		kind = only if run.gulf_n % 2 == 1 else "calm"
	run.gulf_last = kind
	run.gulf_n += 1
	var y = clampf(run.gulf_y + W.randf_range(-90.0, 90.0), 40.0, 170.0)
	if absf(y - run.gulf_y) < 25:
		y = 40.0 + fposmod(y + 65.0 - 40.0, 130.0)
	if x + gap > end - 180.0:                        # the last one: he lets go of it over the city's floor
		if end - x > 330.0:
			vine(run, end - 230.0, 80.0)
		run.next_x = maxf(end + 40.0, x + 60)
		return
	if kind == "far":
		gap *= 1.2
		y = maxf(y, 90.0)
	var at = x + gap                                 # the next liana
	var mid = x + gap * 0.5                          # between the two: he is flying
	match kind:
		"net":
			var pl = Game.add_isle(run, x + gap * 0.1, 575.0, 1)
			pl.x = mid - pl.w / 2
			_hop_coins(run, mid, 300.0)
		"high": _foe(run, mid + W.randf_range(-30, 40), W.randf_range(150.0, 195.0))
		"low":
			_foe(run, mid + W.randf_range(-40, 30), W.randf_range(560.0, 580.0))
			_hop_coins(run, mid, 250.0)
		"plant":
			var pl = Game.add_isle(run, 0.0, 600.0, 0)
			pl.x = at - pl.w / 2
			var o = Game.add_obs(run, at - Game.SPIKY_W / 2, 600.0 - Game.SPIKY_H, Game.SPIKY_W, Game.SPIKY_H, "spiky", false)
			o.biome = 0
			o.plant = true
			y = minf(y, 110.0)
		"branch":
			var w = 700.0 + 180.0 * W.randf()
			var by = W.randf_range(430.0, 500.0)
			var pl = Game.add_branch(run, x + 250.0, w, 1)
			pl.y = by
			var hx = pl.x + pl.w * 0.6
			var o = Game.add_obs(run, hx - Game.SPIKY_W / 2, by - Game.SPIKY_H, Game.SPIKY_W, Game.SPIKY_H, "spiky", false)
			o.biome = 0
			for i in 3:
				Game.coin(run, pl.x + 60 + i * 44, by - 40)
				Game.coin(run, pl.x + pl.w - 60 - i * 44, by - 40)
			at = pl.x + pl.w + 190.0
			y = 60.0 + 30.0 * W.randf()
		"bats": _foe(run, mid, 300.0, W.randf_range(120.0, 170.0))
		"gate":                                      # two spiders, the way through between them
			var c = W.randf_range(285.0, 325.0)
			_foe(run, mid, c - 185.0)
			_foe(run, mid, c + 245.0)
			Game.coin(run, mid, c, Game.gem(run) if W.randf() < 0.5 else "")
		"two":
			vine(run, at + 30.0, 20.0)
			_hop_coins(run, mid + 60, 120.0)
			Game.coin(run, at + 170.0, 130.0, Game.gem(run))
			y = 170.0
		"rest":
			var pl = Game.add_isle(run, 0.0, 545.0, 2)
			pl.x = x + 260.0
			pl.bob = 1.0                             # (its mark: _happened)
			for i in 6:
				Game.coin(run, pl.x + 60 + i * 44, 505.0)
			if W.randf() < 0.8 and run.hearts < run.max_hearts:
				Game.coin(run, pl.x + pl.w - 70, 470.0).heart = true
			at = pl.x + pl.w + 170.0
			y = 90.0
	var v = vine(run, at, y, kind == "dry")
	if kind in ["calm", "dry", "far", "high"]:
		_swing_coins(run, v, 5 if kind == "calm" else 3)
	run.gulf_y = y
	run.next_x = at
	run.block_end = maxf(run.block_end, at)

# ---------- in the run ----------

const DIVE := 0.95                     # seconds from the column to the heart of the mist
const FOG := 1.9                       # ... and until it has cleared, below

## Off the column of the heights, the storm bird beaten: he dives, his rotor soaked.
static func dive(run) -> void:
	run.plunge = 0.0
	run.p.ground = false
	run.p.plat = null
	run.p.vy = -560.0
	run.p.cruise = 0
	run.escort = 0.0
	run.guards = []
	run.events.append("leap")

## True while the frame is the dive's own (nothing else moves him).
static func dive_step(run, d: float, px: float) -> bool:
	run.plunge += d
	var p = run.p
	if run.plunge < DIVE:
		p.rotor = false
		p.flying = false
		p.vy += 1900 * d
		p.y += p.vy * d
		if randf() < 0.5:
			Game.part(run, px + Game.rnd(-40, 40), p.y - Game.rnd(0, 80), Game.rnd(-30, 30), -Game.rnd(400, 800), Game.rnd(0.2, 0.4), Color(1, 1, 1, 0.6), Game.rnd(3, 6), 0)
		return true
	if not run.gulf:
		run.events.append("whoosh")
		enter(run, px)
		return true
	if run.plunge > FOG:
		run.plunge = -1.0
	return false

## Under the mist: the Gulf all round, a long branch to land on.
static func enter(run, px: float) -> void:
	run.gulf = true
	run.biome = ID
	run.prev_biome = ID
	run.biome_x = -INF
	run.trans_calm = Vector2.ZERO
	run.strip_biome = -1
	run.sky = false
	run.cliff_x = -INF
	for k in ["obs", "coins", "plats", "zones", "hills", "pits", "decor", "bonuses", "items", "signs", "vines", "monkeys", "secs", "slimes", "guards", "cues"]:
		run.set(k, [])
	run.sec = null
	run.mount = null
	run.terrain = [Vector2(px - 6000, Game.GROUND), Vector2(px + 9000, Game.GROUND)]
	run.gulf_x0 = px
	run.gulf_n = 0
	run.gulf_rest = 7
	run.gulf_last = ""
	run.calm_until = px + 1500
	run.easy_until = 0
	run.zone_t = run.pace_t
	run.brake = 0.0
	run.ball_on = false
	run.flip = false
	run.wait = 0
	run.out = 2
	if run.mode == "story":
		run.next_biome_at = run.dist + LENGTH
	var pl = Game.add_branch(run, px + 60, 1150.0, 1)
	pl.y = 500.0
	for i in 12:
		Game.coin(run, pl.x + 420 + i * 48, 460.0)
	run.next_x = pl.x + pl.w + 130.0
	var s = St.new()
	s.x = px
	s.y = -20.0
	s.vx = 330.0
	s.vy = 380.0
	run.gulf_s = s
	run.p.y = s.y
	run.p.inv = maxf(run.p.inv, 0.6)
	run.relic = 1
	run.events.append("biome")
	run.dir_biome = ID
	run.dir_queue.clear()
	run.dir_line = {}
	run.dir_place_t = run.t + FOG - DIVE        # (« arrivee-gouffre », the mist cleared)

## On the city's floor: running again.
static func leave(run) -> void:
	var s: St = run.gulf_s
	run.gulf = false
	run.p.vy = s.vy
	run.p.ground = false
	run.p.plat = null
	run.p.jumps = 1
	run.p.cruise = 0.0
	run.p.flew = false
	run.speed = clampf(s.vx, 400.0, 900.0)
	run.events.append("whoosh")

static func drive(run, d: float, input) -> void:
	var s: St = run.gulf_s
	var p = run.p
	var pace = pace_at(run, s.x)
	step(s, d, input.pressed, input.hold, run.vines, run.plats, pace)
	if s.ev != "":
		_happened(run, s)
	if s.y > DEEP:
		_fell(run, s, pace)
	# the camera: it goes at his speed, eased, and gives back his place on the screen little by little
	var want = run.view_w * 0.25
	run.gulf_cam = lerpf(run.gulf_cam, maxf(0.0, s.vx), 1.0 - exp(-3.0 * d))
	var c = maxf(0.0, run.gulf_cam + (run.sx - want) * 1.5)
	var sx = clampf(s.x - (run.cam + c * d), 70.0, run.view_w * 0.5)
	run.cam = s.x - sx
	run.sx = sx
	run.speed = pace
	run.road_speed = pace
	p.y = s.y
	p.vy = s.vy
	p.ground = s.ground
	p.plat = s.plat
	p.rotor = false
	p.flying = false
	p.jumps = 1
	if s.ground:
		p.phase += (1.75 + (s.vx - 360) / 600) * TAU * d
	else:
		run.air_t = run.t

static func _happened(run, s: St) -> void:
	match s.ev:
		"jump": run.events.append("jump")
		"grab":
			run.events.append("grab")
			run.gulf_grabs += 1
			if s.vine.dry:
				Game.dir_maybe(run, "gouffre-seche", 0.7)
			elif run.gulf_grabs > 1:
				Game.dir_maybe(run, "gouffre-liane", 0.15)
			Game.burst(run, s.vine.x, s.vine.y, Color("#c9f27a"), 6, 160)
		"let":
			run.events.append("whoosh")
		"snap":
			s.last.broke = run.t
			run.shake = maxf(run.shake, 0.25)
			run.events.append("snap")
			Game.burst(run, s.last.x, s.last.y, Color("#b08a58"), 14, 260)
		"land":
			run.p.squash = 1
			run.events.append("land")
			if s.plat.kind == "isle" and s.plat.size == 2 and s.plat.bob > 0:   # an island of rest: unhurt since the last one?
				s.plat.bob = 0.0
				if run.gulf_clean:
					Game._clean(run, 2)
				run.gulf_clean = true

## Out of the picture: a blow, and P.I.F. throws him back up, a liana never far.
static func _fell(run, s: St, pace: float) -> void:
	if run.p.inv <= 0:
		Game.hit(run, null)
		if run.leap != null or run.dead:
			run.p.y = s.y
			return
	Game.dir_maybe(run, "gouffre-chute", 0.9, true)
	s.y = DEEP - 10
	s.vy = -1130.0
	s.vx = pace
	s.vine = null
	s.ground = false
	s.plat = null
	s.off = 1.0
	s.want = false
	run.p.inv = maxf(run.p.inv, 1.6)
	run.events.append("spring")
	Game.burst(run, s.x, s.y - 60, Color("#7fd8ff"), 22, 380)
	if not run.vines.any(func(v): return v.broke < 0 and v.x > s.x + 180 and v.x < s.x + 700):
		var v = Vine.new()
		v.x = s.x + 420.0
		v.y = 90.0
		run.vines.append(v)
