extends SceneTree
# 0.82: Histoire, P.I.F. and Pépito talking on the way (« route » in reglages/dialogues.txt, Game.dir_update). Each
# situation has its lines; a line stays its length's time between the minimum and the maximum (« SAUTE !!! » about
# 1 s, « Si ! À pas sentir ton haleine de chacal » about 3 s); out of the temple the first exchange comes once; the
# TNT's outcome follows the throw; a situation is not commented again too soon; left idle, « SAUTE !!! », then
# « Non, je rigole » (or the other) without a jump, nothing with one, and the third time Pépito cuts him short.

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

## Runs the lines on the way for `secs` seconds (no touch unless `press_at` >= 0: one touch then), and returns
## every line shown, in order, « who|text ».
func play(r, secs: float, press_at: float = -1.0) -> Array:
	var inp = Game.Controls.new()
	var shown: Array = []
	var d = 1.0 / 60
	var t0 = r.t
	while r.t - t0 < secs:
		inp.pressed = press_at >= 0 and r.t - t0 >= press_at and r.t - t0 < press_at + d
		r.p.ground = true
		r.t += d
		var before = r.dir_line
		Game.dir_update(r, d, inp)
		if not r.dir_line.is_empty() and (before.is_empty() or before != r.dir_line) and r.dir_line["age"] == 0.0:
			shown.append("%s|%s" % [r.dir_line["who"], r.dir_line["text"]])
	return shown

func _init() -> void:
	Tune.load_file()
	Game.set_talks(FileAccess.get_file_as_string("res://reglages/dialogues.txt"))
	for k in ["debut", "tnt", "tnt-casse", "tnt-rien", "nid", "missile-saut", "missile-sol", "vorace", "saute", "saute-blague", "saute-stop"]:
		check(Game.DIR_LINES.has(k), "dialogues.txt : la situation « %s »" % k)
	check(absf(Game.dir_time("SAUTE !!!") - 1.0) < 0.25, "« SAUTE !!! » : environ 1 s (%.2f)" % Game.dir_time("SAUTE !!!"))
	check(absf(Game.dir_time("Si ! À pas sentir ton haleine de chacal.") - 3.0) < 0.3, "la haleine de chacal : environ 3 s (%.2f)" % Game.dir_time("Si ! À pas sentir ton haleine de chacal."))
	check(Game.dir_time("!") == Game.DIR_MIN and Game.dir_time("x".repeat(200)) == Game.DIR_MAX, "une durée minimale et une maximale")

	Game.DIR_SAUTE_CHANCE = 0.0                      # (the jump gag apart, at the end)
	Game.DIR_CHAT = [1e9, 1e9]                       # (23/12: their words about nothing: tests/dialogues_086.gd)
	var r = Game.new_run(Game.story_kit(0), "story", 5)
	r.dir_chat = 1e9
	r.exploded = true
	r.blast_t = r.t
	var first = play(r, 1.6)
	var all_ = first + play(r, 14.0)
	check(all_.size() == 4 and all_[0] == "P.I.F.|C'est plus fort que toi." and all_[3].begins_with("Pépito|Bah quoi"), "en sortant du temple : les 4 répliques, dans l'ordre")
	check(play(r, 10.0).is_empty() and r.dir_started, "le début n'est dit qu'une fois")
	check(Game.dir_say(r, "nid") and not Game.dir_say(r, "nid", false, true), "un nid commenté, pas de nouveau aussitôt")
	var nid = play(r, 12.0)
	check(nid.size() == 3 and nid[2].ends_with("haleine de chacal."), "le nid : les 3 répliques")
	r.t += Game.DIR_COOLDOWN + 1
	check(Game.dir_say(r, "nid"), "le nid, recommenté une fois le délai passé")
	play(r, 12.0)

	r.t += Game.DIR_COOLDOWN + 1                     # the TNT: the throw commented, then what it blew up
	Game.throw_tnt(r)
	check(r.dir_tnt, "la TNT lancée : « Mais t'as fini, oui ?! »")
	r.obs.clear()
	r.decor.clear()
	r.fm = null
	Game.blast(r, r.cam + 600, Game.GROUND - 30)
	var tnt = play(r, 13.0)
	check(tnt.size() == 4 and tnt[0].begins_with("P.I.F.|Mais t'as fini") and tnt[2].begins_with("P.I.F.|Et là, c'était pour quoi"), "rien détruit : « Et là, c'était pour quoi, la TNT ? »")
	r.t += Game.DIR_COOLDOWN + 1
	Game.throw_tnt(r)
	var crate = Game.Decor.new()
	crate.x = r.cam + r.sx + 300
	r.decor.append(crate)
	Game.blast(r, r.cam + 600, Game.GROUND - 30)
	var tnt2 = play(r, 10.0)
	check(tnt2.size() == 4 and tnt2[2].begins_with("Pépito|Je le sentais pas"), "une caisse détruite : « Je le sentais pas, celui-là »")

	Game.DIR_SAUTE_CHANCE = 1.0                      # the jump gag, every time
	Game.DIR_COOLDOWN = 0.0
	Game.DIR_REST = 0.0
	r.dir_idle = 0.0
	var g1 = play(r, Game.DIR_IDLE + 0.2 + 1.2 + Game.DIR_SAUTE_WAIT + 3.0)
	check(g1.size() >= 2 and g1[0] == "P.I.F.|SAUTE !!!" and g1[1].trim_prefix("P.I.F.|") in str(Game.DIR_LINES["saute-blague"][0][0]).split("|")[1].split(" // "), "sans rien faire : « SAUTE !!! », puis sans saut « Non, je rigole » ou l'autre")
	r.dir_idle = 0.0
	var g2 = play(r, Game.DIR_IDLE + 0.8 + 2.5, Game.DIR_IDLE + 0.8)
	check(g2.size() == 1 and g2[0] == "P.I.F.|SAUTE !!!", "il saute aussitôt : rien de plus")
	var g3 = play(r, Game.DIR_IDLE + 6.0)
	check(g3.size() >= 2 and g3[0] == "Pépito|T'as fini, oui !" and g3[1] == "P.I.F.|SAUTE !!!", "la 3e fois : Pépito l'interrompt")
	check(play(r, 20.0).is_empty(), "puis plus de « SAUTE !!! » de la course")

	var co = Game.new_run({}, "endless", 5)
	check(not Game.dir_say(co, "nid"), "hors de l'Histoire : rien")
	print("BILAN dialogues en route : %d vérifications, %d échecs" % [n, fails])
	quit()
