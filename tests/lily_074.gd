extends SceneTree
# 0.74: the heights' lily pads on lines (the user's « 2 lignes de dispo minimum, la certitude absolue »). Wherever
# he is in the heights, the lily pads (the red ones over their whole swing) leave two lines free one above the
# other; the nests are full (lily pads everywhere), the big ones and the swinging red ones are there; the swarm
# has its top lane when he can fly; knocked out up there in the Course illimitée: the long fall, never caught.

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

## The longest free stretch (world units, from the ceiling to the mist) at x, the lily pads as they touch.
func free_at(r, x: float) -> float:
	var spans: Array = []
	for o in r.obs:
		if o.kind != "hover" or o.gone or o.ghost:
			continue
		if o.x + o.w - 6 < x - Game.HERO_HALF or o.x + 6 > x + Game.HERO_HALF:
			continue
		var y0 = o.y0 if o.osc > 0 else o.y
		var y1 = y0 + o.odir * o.osc if o.osc > 0 else o.y
		spans.append([minf(y0, y1) + 6, maxf(y0, y1) + o.h - 6])
	spans.sort_custom(func(a, b): return a[0] < b[0])
	var top = Game.CEIL
	var best = 0.0
	for sp in spans:
		best = maxf(best, sp[0] - top)
		top = maxf(top, sp[1])
	return maxf(best, Game.GROUND + Game.MIST_SINK - top)

func _init() -> void:
	var inp = Game.Controls.new()
	var worst = INF
	var columns = 0
	var lilies = 0
	var bigs = 0
	var reds = 0
	var moved = false
	for seed_ in range(1, 9):
		var r = Game.new_run({"flight": 1}, "endless", seed_)
		r.god = true
		Game.launch(r)
		for i in 300:
			Game.update(r, 1.0 / 60, inp)
		r.biome = Game.SKY
		r.prev_biome = Game.SKY
		r.biome_x = r.cam + r.view_w + 400
		r.next_biome_at = INF
		r.sky_ok = true
		r.p.cruise = 0
		r.next_fm = INF                              # (the swarms apart: tested below)
		var seen := {}
		for i in 60 * 70:                            # seventy seconds up there
			Game.update(r, 1.0 / 60, inp)
			if i % 6 == 0:
				var x = r.cam + r.view_w * 0.5
				while x < r.cam + r.view_w:
					if x > r.biome_x + 600:
						worst = minf(worst, free_at(r, x))
					x += 16.0
			for o in r.obs:
				if o.kind == "hover" and not seen.has(o):
					seen[o] = o.y
					lilies += 1
					bigs += 1 if o.big else 0
					reds += 1 if o.osc > 0 else 0
				elif o.kind == "hover" and o.osc > 0 and absf(o.y - seen[o]) > 40:
					moved = true
		columns += r.sky_n
	check(worst >= 2 * Game.LILY_LINE, "toujours deux lignes libres l'une sur l'autre (au plus serré : %.0f, deux lignes : %.0f)" % [worst, 2 * Game.LILY_LINE])
	check(lilies > 600, "des nénuphars partout (%d en 8 x 70 s)" % lilies)
	check(bigs > 20, "des gros nénuphars (%d)" % bigs)
	check(reds > 40 and moved, "des rouges qui bougent pour de vrai (%d, bougent : %s)" % [reds, moved])
	# the swarm's top lane: up under the ceiling with the Vol, he is struck too
	var hit_top = 0
	var waves = 0
	for seed_ in range(1, 13):
		var r = Game.new_run({"flight": 1}, "endless", 100 + seed_)
		Game.launch(r)
		for i in 300:
			Game.update(r, 1.0 / 60, inp)
		r.next_fm = 0.0
		var hold = Game.Controls.new()
		for i in 60 * 12:
			hold.hold = true
			hold.pressed = i % 8 == 0
			Game.update(r, 1.0 / 60, hold)
			if r.fm != null and r.fm.phase == "aim" and r.fm.t < 0.05 and r.fm.t > 0.0:
				var top = r.fm.act.size() - 1
				if Game.fm_lane_of(r, top + 1) == top:   # (up under the ceiling as it comes)
					waves += 1
					if r.fm.act[top] and Game.fm_threat(r):
						hit_top += 1
			if r.dead or r.leap != null:
				break
		check(r.fm == null or (r.fm.act.size() == Game.FM_LANES and r.fm.wide), "nuée %d : cinq lignes jusqu'au plafond avec le Vol (0.80)" % seed_)
	check(waves > 0 and hit_top == waves, "collé au plafond, sa ligne est toujours frappée (%d / %d vagues)" % [hit_top, waves])
	# (0.80) the lowest lane always strikes him on the floor (the Sphère too, on the floor and on the mist), the
	# highest always strikes him flying with his head against the ceiling; the middle ones never both of them
	var half = Game.FM_H * Game.FM_THICK / 2 - 6
	var meets = func(k: int, top: float, bot: float) -> bool:
		var m = Game.fm_y(k, true)
		return m - half <= bot and m + half >= top
	for fl in [Game.GROUND, Game.GROUND + Game.MIST_SINK]:
		check(meets.call(0, fl - Game.BALL_TALL + 6, fl - 2), "ligne 1 : touche la Sphère au sol (sol %d)" % fl)
		check(meets.call(0, fl - Game.HERO_H + 6, fl - 2), "ligne 1 : touche Pépito debout (sol %d)" % fl)
	check(meets.call(Game.FM_LANES - 1, Game.CEIL + 6, Game.CEIL + Game.HERO_H - 2), "ligne 5 : touche Pépito en vol, la tête au plafond")
	check(not meets.call(1, Game.GROUND - Game.HERO_H + 6, Game.GROUND - 2), "ligne 2 : passe au-dessus de Pépito debout")
	check(not meets.call(Game.FM_LANES - 2, Game.CEIL + 6, Game.CEIL + Game.HERO_H - 2), "ligne 4 : passe sous Pépito collé au plafond")
	# knocked out in the heights, Course illimitée: the long fall, no pygmies
	var k = Game.new_run({"flight": 1, "swiss": 1}, "endless", 7)
	Game.launch(k)
	for i in 300:
		Game.update(k, 1.0 / 60, inp)
	k.biome = Game.SKY
	k.prev_biome = Game.SKY
	k.biome_x = -INF
	k.next_biome_at = INF
	k.sky_ok = true
	k.p.cruise = 0
	k.p.inv = 0
	Game.hit(k, null)
	check(k.skyfall != null and k.leap != null and k.leap.still, "Sans fin, assommé là-haut : la longue chute, inerte")
	var caught = false
	for i in 60 * 8:
		Game.update(k, 1.0 / 60, inp)
		caught = caught or k.caught != null
		if k.dead:
			break
	check(k.dead and not caught, "... jusqu'au bout, sans capture par les pygmées")
	print("BILAN nénuphars 0.74 : %d vérifications, %d échecs" % [n, fails])
	quit()
