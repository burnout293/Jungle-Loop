class_name GulfBot
# (23/12) A player for the Gulf (gulf.gd), for the bench's films and for tests/gulf_086.gd: ten times a second it
# tries a few plans in its head (when to press, when to let go) by the game's own rules, and takes the one that goes
# furthest unhurt. `slip`: how late or early its hand is (seconds): 0 a very good player, 0.07 an ordinary one.

var slip := 0.0
var look := 1.9
var plan := [0.0, 0.6, 0.3]
var clock := 0.0
var since := 0.0
var held := false
var on_was := -1
var err := 0.0
var wait_ := 0.0
var dice := RandomNumberGenerator.new()

static func hurts(s: Gulf.St, obs: Array, t: float) -> bool:
	if s.y > Gulf.DEEP:
		return true
	for o in obs:
		if o.x > s.x + 70 or o.x + o.w < s.x - 70 or o.gone:
			continue
		var y = o.y0 + o.beat * sin(t * 2.3 + o.ph) if o.beat > 0 else o.y
		if o.x + 6 < s.x + Game.HERO_HALF and o.x + o.w - 6 > s.x - Game.HERO_HALF and y + 6 < s.y - 2 and y + o.h - 6 > s.y - Game.HERO_H + 6:
			return true
	return false

## What a plan [seconds before the press, angle to let go at] presses now, `at` seconds after it was made.
static func hand(s: Gulf.St, p: Array, at: float, vines: Array, first: bool) -> bool:
	if s.vine != null:
		return s.th < (p[1] if first else 0.6)
	if at < p[0]:
		return false
	if s.ground:
		return s.x > s.plat.x + s.plat.w - 90.0 or p[0] < 0.6
	return s.off > (0.2 if first else p[2]) and Gulf.target(s, vines) != null

func think(s0: Gulf.St, was: bool, vines: Array, plats: Array, obs: Array, t: float, pace: float) -> void:
	var vs = vines.filter(func(v): return v.x > s0.x - 500 and v.x < s0.x + 2200)
	var ps = plats.filter(func(q): return q.x < s0.x + 2200 and q.x + q.w > s0.x - 100)
	var os = obs.filter(func(o): return o.x < s0.x + 2200 and o.x + o.w > s0.x - 100)
	var best = -INF
	var pick = plan
	var tries = []
	if s0.vine != null:
		for a in [0.15, 0.4, 0.6, 0.8, 1.0]:
			for n in [0.2, 0.4, 0.6]:
				tries.append([0.0, a, n])
	else:
		for g in [0.0, 0.1, 0.2, 0.3, 0.45, 0.6]:
			for a in [0.35, 0.65, 0.95]:
				tries.append([g, a, 0.3])
	for p in tries:
		var s = s0.copy()
		var h = was
		var at = 0.0
		var first = true
		var score = 0.0
		while at < look:
			var now = hand(s, p, at, vs, first)
			if s0.vine != null and s.vine == null:
				first = false
			Gulf.step(s, 1.0 / 30, now and not h, now, vs, ps, pace)
			h = now
			at += 1.0 / 30
			if hurts(s, os, t + at):
				score = -5000.0 + at * 2000.0
				break
		if score >= 0:
			score = s.x - s0.x - maxf(0.0, s.y - 480.0) * 1.5 + (120.0 if s.vine != null else 0.0)
		if score > best:
			best = score
			pick = p
	plan = pick
	since = 0.0

## The frame's hand: true while he presses.
func play(run, d: float) -> bool:
	var s: Gulf.St = run.gulf_s
	clock -= d
	since += d
	if clock <= 0:
		clock = 0.1
		think(s, held, run.vines, run.plats, run.obs, run.t, Gulf.pace_at(run, s.x))
	var on = 0 if s.ground else (1 if s.vine == null else 2)
	if on != on_was:                                 # (one slip a move: late or early, once)
		on_was = on
		err = dice.randfn(0, slip)
		wait_ = maxf(0.0, dice.randfn(slip, slip))
	wait_ -= d
	var now = hand(s, [plan[0], plan[1] + err * 2.6, plan[2]], since, run.vines, true)
	held = now and (s.vine != null or held or wait_ <= 0)
	return held
