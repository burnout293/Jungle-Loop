extends SceneTree
# Road lab: writes the road of one run, frame by frame, as JSON lines for tools/road_lab/lab.py.
# Only Game and Tune are used (main.gd is never loaded): no save file, no debug file, no network.
#
#   Record (god run, no input at all, fixed dt = 1/60):
#     godot --headless --path . -s tools/road_lab/dump_road.gd -- --bac --record --mode=story --seed=1 --metres=1600
#   Replay (a real run, not god, the hold flags of a file: one 0/1 per line and per frame, from frame 0):
#     godot --headless --path . -s tools/road_lab/dump_road.gd -- --bac --replay=FILE --mode=story --seed=1 --metres=1600
#
# Options (both modes):
#   --mode=story|endless   --seed=N   --metres=M (stops once the distance reaches M)   --out=PATH (.jsonl)
#   --up=doubleJump,flight (upgrades, level 1; "name:2" for another level)
#   --from=M0 (record: only write the frames from that distance on; the run itself still starts at 0)
#   --try=N --chap=N (Histoire: which attempt and chapter the talks are taken for; default 1 and 0)
#   --mounts=off|on (default off: run.mounts = [], the game's own « Montures : off » setting)
#   --bonus=off|on  (default off: the hourglasses and urns are taken off the road as soon as they are laid)
#   --section=NAME (only that section of reglages/foret.txt or donjon.txt, again and again)
#   --biome=3 (the dungeon, or any scenery, from the start to the end)
#   --view=W (the screen's width in world units, default 1280 as in the tests)   --tmax=S (safety, seconds)
#
# Why the record can stand for every input (what lab.py assumes): on foot, the world (camera, speed, what is
# laid and where it moves) does not depend on the hero's height. What does read his height, and what is done
# about it here, is listed in tools/road_lab/README.md; the frames where such a thing acts are flagged ("fx").
# In the record his blinking is kept on (p.inv) so that no blow ever happens: a blow, even in god mode, takes
# the obstacle off the road (hit() sets o.gone), which would make the record differ from a run that dodged it.

const DT := 1.0 / 60.0

var A := {}                 # the options
var ids := {}               # Obs / Plat / Item / Swarm -> a number, in the order they are first seen
var next_id := 0
var out: FileAccess


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv = a.substr(2).split("=", true, 1)
			A[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var replay_path: String = A.get("replay", "")
	var rec := replay_path == ""
	if rec and not A.has("record"):
		print("usage: dump_road.gd -- --bac --record [options]   or   -- --bac --replay=FILE [options]")
		quit(2)
		return
	var mode: String = A.get("mode", "story")
	var sd := int(A.get("seed", "1"))
	var metres := float(A.get("metres", "1500"))
	var from_m := float(A.get("from", "0"))
	var tmax := float(A.get("tmax", "900"))
	var mounts_on: bool = A.get("mounts", "off") == "on"
	var bonus_on: bool = A.get("bonus", "off") == "on"
	var view_w := float(A.get("view", "1280"))
	var tag := "%s%d" % [mode, sd]
	var out_path: String = A.get("out", "res://tools/road_lab/out/%s.%s.jsonl" % [tag, "record" if rec else "replay"])

	# the inputs of a replay: one 0/1 per frame (lines starting with # are skipped)
	var holds := PackedByteArray()
	if not rec:
		if not FileAccess.file_exists(replay_path):
			print("no such inputs file: ", replay_path)
			quit(2)
			return
		for line in FileAccess.get_file_as_string(replay_path).split("\n"):
			var s = line.strip_edges()
			if s == "" or s.begins_with("#"):
				continue
			holds.append(1 if s == "1" else 0)

	# the game's own settings, as main.gd loads them (equilibrage, patterns, the talks of Histoire)
	Tune.load_file()
	if not Tune.problems.is_empty():
		print("equilibrage.txt: ", Tune.problems)
	Game.set_shapes(FileAccess.get_file_as_string("res://reglages/patterns.txt"))
	Game.set_talks(FileAccess.get_file_as_string("res://reglages/dialogues.txt"))
	var up := {}
	if mode == "story":                              # Histoire: its imposed kit and this attempt's talks (main.gd)
		Game.STORY_TRY = int(A.get("try", "1"))
		Game.STORY_CHAP = int(A.get("chap", "0"))
		up = Game.story_kit(Game.STORY_CHAP)
	for k in str(A.get("up", "")).split(",", false):
		var kv = k.split(":")
		up[kv[0]] = int(kv[1]) if kv.size() > 1 else 1

	seed(sd)                                         # the global dice (particles, P.I.F.'s lines): not the road's
	var r = Game.new_run(up, mode, sd)
	r.view_w = view_w
	if not mounts_on:
		r.mounts = []
	r.god = rec
	Game.launch(r)
	if A.has("biome"):                               # (19/12) that scenery from the start to the end, no talk, no Vorace
		r.biome = int(A["biome"])
		r.prev_biome = r.biome
		r.next_biome_at = INF
		r.boss_at = INF
		r.talks = []
		r.talk_zones = []

	if out_path.begins_with("res://"):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path.get_base_dir()))
	else:
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	out = FileAccess.open(out_path, FileAccess.WRITE)
	if out == null:
		print("cannot write ", out_path)
		quit(2)
		return
	out.store_line(_json(_header(r, rec, mode, sd, metres, from_m, up, mounts_on, bonus_on, replay_path)))

	var inp = Game.Controls.new()
	var prev_h := 0
	var f := 0
	var written := 0
	var blow := -1
	var reason := "metres"
	var hearts0: int = r.hearts
	var max_f := int(tmax / DT)
	var fx_count := {}
	var secs: Array = []
	var seen_secs := {}
	Game.road_only = A.get("section", "")
	while true:
		if r.dist >= metres:
			break
		if f >= max_f:
			reason = "tmax"
			break
		var h := 0
		if not rec:
			h = holds[f] if f < holds.size() else 0
		inp.pressed = h == 1 and prev_h == 0         # a press is the edge 0 -> 1 (main.gd: press() then _taps_done())
		inp.hold = h == 1
		prev_h = h
		# Histoire's lines: alone (not god) each one waits for a touch, and a touch while a line shows is eaten
		# (game.gd, update: input.pressed = false). The replay keeps the record's timing: god for that frame
		# (each line its line_time), and the press eaten as the real game would.
		var eat: bool = r.saying != ""
		var talk_now: bool = r.saying != "" or not r.say_queue.is_empty()
		var pressed_raw: bool = inp.pressed
		if rec:
			r.p.inv = 1000.0                         # no blow at all: the road keeps everything it laid
		else:
			r.god = talk_now
			if eat:
				inp.pressed = false
		var pre_hero := _hero(r)
		var pre_obs: Array = r.obs.duplicate()
		var pre_bon: Array = r.bonuses.duplicate()
		var pre_items: Array = r.items.duplicate()
		var ts := 1.0
		if r.slow.t > 0:                             # (the Sablier: never used here, flagged if it ever is)
			ts = Game.SLOW_PACE + (1 - Game.SLOW_PACE) * maxf(0, 1 - r.slow.t / Game.SLOW_EASE)
		Game.update(r, DT, inp)
		if not rec:
			r.god = false
		var ev: Array = r.events.duplicate()
		r.events.clear()
		var px: float = r.cam + r.sx
		var row := {
			"f": f, "t": r.t, "d": DT * ts, "px": px, "sp": r.speed, "dist": r.dist,
			"fl": Game.floor_at(r, px), "ph": 1 if r.wait <= 0 else 0, "eat": 1 if eat else 0,
			"talk": 1 if Game.talking(r) else 0, "rh": 1 if Game.road_held(r) else 0,
			"boss": 1 if r.boss != null else 0, "fm": 1 if r.fm != null else 0, "bio": r.biome,
			"hero": _hero(r), "bx": _boxes(r, px, pre_obs), "pl": _plats(r, px),
		}
		var caps := []                               # the bouncing mushrooms under him: [id, its cap's top, bottom]
		for o in r.obs:
			if o.kind == "shroom" and absf(px - o.x - o.w / 2) < o.w / 2 - 8:
				caps.append([_id(o), o.y, o.y + o.h])
		if not caps.is_empty():
			row["sh"] = caps
		var fx := _effects(r, ev, ts)
		if not fx.is_empty():
			row["fx"] = fx
			for k in fx:
				fx_count[k] = fx_count.get(k, 0) + 1
		var bands := _bands(r, px, pre_bon, pre_items, ev, bonus_on, mounts_on)
		if not bands.is_empty():
			row["band"] = bands
		if not ev.is_empty():
			row["ev"] = ev
		if not rec:
			row["in"] = h
			row["pr"] = 1 if inp.pressed else 0      # the press the game was given (after a line ate it)
			row["raw"] = 1 if pressed_raw else 0
		if not bonus_on:                             # off the road as soon as laid: nothing to pick up, ever
			r.bonuses.clear()
		var blown := false
		if not rec:
			blown = r.p.inv > 0.0 or ev.has("hurt") or r.leap != null or r.dead or r.hearts < hearts0 or r.caught != null
		if r.dist >= from_m or not rec:
			if written == 0:
				row["pre"] = pre_hero                # his state before this frame (lab.py starts from it)
			out.store_line(_json(row))
			written += 1
		if blown:
			blow = f
			reason = "blow"
			break
		if rec and ev.has("mount"):
			reason = "mounted"                       # on an animal's back: no longer a road on foot
			break
		for q in r.secs:                             # the forest's sections, where each one lies
			if not seen_secs.has(q["x0"]):
				seen_secs[q["x0"]] = true
				secs.append(q)
		if r.dead:
			reason = "dead"
			break
		f += 1
	out.store_line(_json({"type": "end", "secs": secs, "frames": written, "last_f": f, "reason": reason, "blow": blow,
		"dist": r.dist, "t": r.t, "fx": fx_count}))
	out.close()
	print("%s: %d frames written to %s (stop: %s at %.1f m, t %.2f s%s)" % ["record" if rec else "replay", written,
		out_path, reason, r.dist, r.t, (", blow at frame %d" % blow) if blow >= 0 else ""])
	if not fx_count.is_empty():
		print("frames where his height can change the world: ", fx_count)
	quit(0)


func _json(v) -> String:
	return JSON.stringify(v, "", false, true)        # full precision: lab.py redoes the same sums


func _id(o) -> int:
	if not ids.has(o):
		ids[o] = next_id
		next_id += 1
	return ids[o]


## The hero: y, vy, ground, platform id (-1: none), jumps, coyote, buffer, cruise, rotor, flew.
func _hero(r) -> Array:
	var p = r.p
	return [p.y, p.vy, 1 if p.ground else 0, _id(p.plat) if p.plat != null else -1, p.jumps, p.coyote, p.buf,
		p.cruise, 1 if p.rotor else 0, 1 if p.flew else 0]


## The dangers near him, as game.gd's hitboxes() makes them (kind danger / waiting, never ghosts):
## [id, kind, L, R, T, B, hx, src]. hx: whether this frame's blow test can reach it at all, worked out with the
## game's own comparisons along x (obstacles: closed, swarm: strict, laser: no x test), so that only the height
## is left to lab.py. src: o (obstacle), s (swarm), l (laser). An obstacle laid this frame is not tested before
## the next one (hx 0); one taken off the road this frame (cleared by Vorace's arrival...) was tested: kept.
func _boxes(r, px: float, pre_obs: Array) -> Array:
	var out_ := []
	var half: float = Game.HERO_HALF
	var bl: float = px - half
	var br: float = px + half
	var pre := {}
	for o in pre_obs:
		pre[o] = true
	var seen := {}
	var both: Array = []
	for o in r.obs:
		seen[o] = true
		if not o.gone:
			both.append([o, pre.has(o)])
	for o in pre_obs:
		if not seen.has(o):
			both.append([o, true])
	for pair in both:
		var o = pair[0]
		if o.ghost or o.x + o.w < px - 200 or o.x > px + 1500:
			continue
		var kind: String = "waiting" if o.kind == "dart" and o.state != "go" else "danger"
		var hx: bool = pair[1] and not (o.x + 6 > br or o.x + o.w - 6 < bl)
		out_.append([_id(o), o.kind if kind == "danger" else "dart-waiting", o.x + 6, o.x + o.w - 6, o.y + 6,
			o.y + o.h - 6, 1 if hx else 0, "o"])
	var fs = r.fm
	if fs != null and not fs.ghost and not fs.hit and r.leap == null:
		var n := _id(fs)
		for k in fs.act.size():
			if not fs.act[k]:
				continue
			if fs.phase == "fire":
				var y0: float = Game.fm_y(k, fs.wide) - Game.LASER_H / 2
				var on: bool = fs.t > Game.LASER_ON and fs.t < Game.LASER_OFF
				out_.append(["L%d.%d.%d" % [n, fs.waves, k], "laser" if on else "laser-waiting", r.cam - 200,
					r.cam + fs.sx, y0 + 4, y0 + Game.LASER_H - 4, 1 if on else 0, "l"])
			else:
				var x0: float = r.cam + fs.sx - Game.FM_W / 2
				var y1: float = Game.fm_y(k, fs.wide) - Game.FM_H * Game.FM_THICK / 2
				var rush: bool = fs.phase == "rush"
				var hx2: bool = rush and x0 + 8 < br and x0 + Game.FM_W - 8 > bl
				out_.append(["S%d.%d.%d" % [n, fs.waves, k], "swarm" if rush else "swarm-waiting", x0 + 8,
					x0 + Game.FM_W - 8, y1 + 6, y1 + Game.FM_H * Game.FM_THICK - 6, 1 if hx2 else 0, "s"])
	return out_


## The platforms near him, in run.plats' own order (a falling hero lands on the first that catches him):
## [id, x, w, y (its top at the left end, this frame: a pad's bob included), slope, t (a cave roof's
## thickness, 0 for none), vault, bobbing].
func _plats(r, px: float) -> Array:
	var out_ := []
	for pl in r.plats:
		if pl.x + pl.w + Game.HERO_HALF < px - 400 or pl.x - Game.HERO_HALF > px + 1500:
			continue
		out_.append([_id(pl), pl.x, pl.w, pl.y, pl.slope, pl.t, pl.vault, 1 if pl.bobbing else 0])
	return out_


## What his height may change this frame (lab.py reports these frames; on foot with the default kit, none).
func _effects(r, ev: Array, ts: float) -> Array:
	var fx := []
	for o in r.obs:
		if o.kind == "dart" and not o.gone:
			if o.aim and o.state == "warn" and not o.own:
				fx.append("aim")                     # an aimed flyer's height follows his (tier 2: the Vol)
				break
	for o in r.obs:
		if o.kind == "dart" and o.own and not o.gone:
			fx.append("camp")                        # a flyer sent at his height (camp(): the Vol only)
			break
	if r.camp_t > 0 and not fx.has("camp"):
		fx.append("camp")
	if ev.has("fm") and r.fm != null and r.fm.wide:
		fx.append("wide")                            # a swarm's wave up high: his own lane is struck (the Vol)
	if ts != 1.0:
		fx.append("slow")
	var p = r.p
	if p.ball != null or r.ball_on:
		fx.append("unsup:ball")
	if r.soar > 0:
		fx.append("unsup:soar")
	if r.flip:
		fx.append("unsup:flip")
	if p.hang:
		fx.append("unsup:hang")
	if r.mount != null:
		fx.append("unsup:mount")
	if p.diving:
		fx.append("unsup:dive")
	if r.sky:
		fx.append("unsup:sky")
	if r.leap != null or r.caught != null:
		fx.append("unsup:ko")
	return fx


## What his height would pick up this frame (only with --bonus=on or --mounts=on): [what, lo, hi, must].
## The world stays the record's only if he picks up exactly what the record's hero did, when he did: lo..hi is
## the band of p.y (after this frame's move) where the game takes it (game.gd: bonuses and mounts); must 1:
## the record took it this frame (a path must be in the band), must 0: it did not (a path must stay out).
func _bands(r, px: float, pre_bon: Array, pre_items: Array, ev: Array, bonus_on: bool, mounts_on: bool) -> Array:
	var out_ := []
	if bonus_on:
		for it in pre_bon:
			if it.gone and not (ev.has(it.kind)):
				continue
			var reach: float = (52.0 if it.kind == "brake" else 40.0) * Game.SIZE
			if absf(px - it.x) > reach:
				continue
			var tall_b: float = Game.HERO_H
			out_.append([it.kind + "#" + str(_id(it)), it.y - 10, it.y + tall_b + 30, 1 if it.gone else 0])
	if mounts_on and r.mount == null:
		for it in pre_items:
			var tame: int = r.lvl(it.kind + "Tamed")
			if absf(px - it.x) > Game.TAME_REACH[mini(tame, Game.TAME_REACH.size() - 1)]:
				continue
			var fl_i: float = Game.floor_at(r, it.x)
			var lo := -1.0e9
			var hi := 1.0e9
			if it.kind == "gorilla":                 # p.y - HERO_H < f - PERCH + 24 + TAME_UP * tame
				hi = fl_i - Game.PERCH + 24 + Game.TAME_UP * tame + Game.HERO_H
			elif it.kind == "rhino":                 # p.y > f - 50 - TAME_RHINO * tame
				lo = fl_i - 50 - Game.TAME_RHINO * tame
			else:                                    # |p.y - HERO_H / 2 - it.y| < 64 + TAME_UP * tame
				lo = it.y + Game.HERO_H / 2 - 64 - Game.TAME_UP * tame
				hi = it.y + Game.HERO_H / 2 + 64 + Game.TAME_UP * tame
			out_.append([it.kind + "#" + str(_id(it)), lo, hi, 1 if it.gone else 0])
	return out_


func _header(r, rec: bool, mode: String, sd: int, metres: float, from_m: float, up: Dictionary, mounts_on: bool,
		bonus_on: bool, replay_path: String) -> Dictionary:
	return {
		"type": "header", "kind": "record" if rec else "replay", "mode": mode, "seed": sd, "metres": metres,
		"from": from_m, "up": up, "mounts": mounts_on, "bonus": bonus_on, "view_w": r.view_w, "dt": DT,
		"inputs": replay_path, "try": Game.STORY_TRY, "chap": Game.STORY_CHAP,
		"lvl": {"doubleJump": r.lvl("doubleJump"), "flight": r.lvl("flight"), "spring": r.lvl("spring"),
			"battery": r.lvl("battery"), "boots": r.lvl("boots"), "gravUp": r.lvl("gravUp"),
			"gravDown": r.lvl("gravDown"), "lavaFloor": r.lvl("lavaFloor"), "drunk": r.lvl("drunk"),
			"sphere": r.lvl("sphere")},
		"tier": Game.tier_of(r), "hearts": r.hearts,
		"c": {
			"GROUND": Game.GROUND, "CEIL": Game.CEIL, "PPM": Game.PPM, "HERO_H": Game.HERO_H,
			"HERO_HALF": Game.HERO_HALF, "JUMP_V": Game.JUMP_V, "JUMP_GRAVITY": Game.JUMP_GRAVITY,
			"JUMP_HELD": Game.JUMP_HELD, "JUMP_DOUBLE": Game.JUMP_DOUBLE, "COYOTE": Game.COYOTE,
			"JUMP_BUF": Game.JUMP_BUF, "SPRING_K": Game.SPRING_K, "VOL_STOP": Game.VOL_STOP,
			"VOL_DROP": Game.VOL_DROP, "FLAP": Game.flap(r), "CRUISE_H": Game.CRUISE_H, "SHROOM_V": Game.SHROOM_V, "grav": r.grav(),
			"spring": 1.0 + Game.SPRING_K * r.lvl("spring"),
		},
	}
