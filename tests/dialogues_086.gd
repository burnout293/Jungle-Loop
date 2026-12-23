extends SceneTree
# 23/12: the exchanges on the way, varied (« route tnt 2 » in reglages/dialogues.txt). Each situation of the file is
# one the game comments, each face one they can make, each line short enough; the first exchange first, then the
# others, none twice before all have been said, from one run to the next; the guards only when they are after him;
# words about nothing after a quiet while; and on a real run, neither silence nor chatter all along.

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

const FACES := {"Pépito": ["determine", "rieur", "clin", "surpris", "concentre", "inquiet", "sonne", "ferme"],
	"P.I.F.": ["blase", "agace", "sarcastique", "inquiet", "surpris", "abattu", "fier"]}
const KEYS := ["debut", "tnt", "tnt-casse", "tnt-rien", "nid", "missile-saut", "missile-sol", "vorace", "saute", "saute-blague",
	"saute-stop", "touche", "dernier-coeur", "coeur", "frole", "frole-serie", "sans-faute", "bouclier", "bouclier-casse", "etage",
	"champignon", "nuee", "monture-gorilla", "monture-rhino", "monture-dragonfly", "arrivee-donjon", "arrivee-ville", "voute",
	"breches", "rail", "mur", "gardes", "bavardage", "bavardage-foret", "bavardage-hauteurs", "bavardage-donjon", "bavardage-ville",
	"arrivee-gouffre", "gouffre-liane", "gouffre-chute", "gouffre-seche", "bavardage-gouffre"]

func rows(text: String) -> int:                      # as render.gd cuts them (DIR_ROW)
	var lone = ["!", "?", "?!", ":"]
	var cut = load("res://scripts/render.gd").dir_rows(text)
	return 99 if cut.any(func(q): return q.get_slice(" ", 0) in lone) else cut.size()

func _init() -> void:
	Tune.load_file()
	var file = FileAccess.get_file_as_string("res://reglages/dialogues.txt")
	Game.set_talks(file)
	var odd = Game.DIR_LINES.keys().filter(func(k): return not k in KEYS)
	var none = KEYS.filter(func(k): return not Game.DIR_LINES.has(k))
	check(odd.is_empty() and none.is_empty(), "les situations du fichier et celles du jeu : les mêmes (%s / %s)" % [odd, none])
	var bad: Array = []
	var long: Array = []
	var real: Array = []
	var total = 0
	for k in Game.DIR_LINES:
		for e in Game.DIR_LINES[k]:
			if e.is_empty():
				bad.append(k + " : un numéro sauté")
			for l in e:
				total += 1
				var wf = str(l).get_slice("|", 0)
				var who = wf.get_slice("@", 0)
				var face = wf.get_slice("@", 1) if "@" in wf else ""
				if FACES.has(who):
					if not face in FACES[who]:
						bad.append(l)
				elif not who in Game.DIR_GUARDS:
					bad.append(l)
				for t in str(l).get_slice("|", 1).split(" // "):
					if rows(t) > 3:
						long.append(t)
					for w in ["planeur", "impulsion", "ferromagn"]:
						if w in t.to_lower():
							real.append(t)
	check(bad.is_empty(), "chaque réplique : quelqu'un de connu, un visage qu'il sait faire %s" % str(bad.slice(0, 4)))
	check(long.is_empty(), "pas plus de trois lignes à l'écran, jamais un « ! » seul à la ligne %s" % str(long))
	check(real.is_empty(), "P.I.F. ne dit jamais son vrai nom")
	check(total >= 200, "%d répliques en route" % total)
	for tk in Game.TALKS:
		if tk["at"] == 1000.0:
			check(tk["lines"].any(func(l): return "DEMI-TOUR" in str(l)), "« DEMI-TOUR » au dialogue 1000, essai %d, morceaux %d" % [tk["try"], tk["chap"]])

	Game.DIR_COOLDOWN = 0.0                          # none twice before all have been said
	Game.DIR_BAG = {}
	Game.DIR_LAST = {}
	var many = Game.DIR_LINES["bavardage"].size()
	var seen: Array = []
	for i in many:
		var r = Game.new_run(Game.story_kit(0), "story", 5)   # (a new run each time)
		r.t = 100.0
		if i == many / 2:                            # (the save in between: its numbers come back as floats)
			Game.DIR_BAG = JSON.parse_string(JSON.stringify(SaveData.sanitize({"dirBag": Game.DIR_BAG})["dirBag"]))
		check(Game.dir_say(r, "bavardage"), "bavardage n° %d" % (i + 1)) if i == 0 else Game.dir_say(r, "bavardage")
		seen.append(r.dir_queue[0]["text"])
	var uniq = {}
	for s in seen:
		uniq[s] = true
	check(uniq.size() == many, "les %d bavardages passent tous avant qu'un seul revienne (%d différents)" % [many, uniq.size()])
	check(str(Game.DIR_LINES["bavardage"][0][0]).ends_with(seen[0]), "le n° 1 d'abord")
	var r2 = Game.new_run(Game.story_kit(0), "story", 5)
	r2.t = 100.0
	Game.dir_say(r2, "bavardage")
	check(r2.dir_queue[0]["text"] != seen[-1], "jamais deux fois de suite le même")

	var r3 = Game.new_run(Game.story_kit(0), "story", 5)   # the guards: only when they are after him
	r3.t = 100.0
	check(not Game.dir_say(r3, "gardes"), "sans gardes derrière lui : ils se taisent")
	r3.blast_t = 1.0
	r3.guards = [{"x": 0.0, "v": 0.0, "on": true}, {"x": 0.0, "v": 0.0, "on": true}]
	check(Game.dir_say(r3, "gardes") and r3.dir_queue[0]["who"] in ["Pointu", "Chef Massue"], "à ses trousses : ils crient")
	check(not Game.dir_say(Game.new_run({}, "endless", 5), "touche"), "hors de l'Histoire : rien")

	Tune.load_file()                                 # a real run (invincible, a jump now and then): how much is said
	Game.DIR_BAG = {}
	var lines = 0
	var secs = 0.0
	var kinds = {}
	var said_t = 0.0
	for sd in [3, 4]:
		seed(sd)
		var r = Game.new_run({"tnt": 1, "flight": 1, "sphere": 1}, "story", sd)
		r.view_w = 1280.0
		r.god = true
		Game.launch(r)
		if sd == 4:
			r.biome = 3
			r.prev_biome = 3
			r.next_biome_at = INF
		var inp = Game.Controls.new()
		var next = 1.0
		var hold = 0.0
		var t0 = -1.0
		for f in 60 * 110:
			next -= 1.0 / 60
			hold -= 1.0 / 60
			inp.pressed = false
			if next <= 0:
				next = randf_range(0.5, 1.6)
				hold = randf_range(0.05, 0.4)
				inp.pressed = true
			inp.hold = hold > 0
			Game.update(r, 1.0 / 60, inp)
			if r.exploded and t0 < 0:
				t0 = r.t
			if not r.dir_line.is_empty():
				said_t += 1.0 / 60
			for e in r.events:
				if e == "dir":
					lines += 1
			r.events.clear()
			for k in r.dir_cd:
				kinds[k] = true
		secs += r.t - t0
	var rate = lines * 60.0 / secs
	check(rate >= 3.0 and rate <= 14.0, "en course : %.1f répliques par minute, %d %% du temps (%s)" % [rate, roundi(100 * said_t / secs), ", ".join(PackedStringArray(kinds.keys()))])
	print("BILAN dialogues variés : %d vérifications, %d échecs" % [n, fails])
	quit()
