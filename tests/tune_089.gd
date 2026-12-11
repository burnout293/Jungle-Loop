extends SceneTree
# 0.89 (11/12): reglages/equilibrage.txt is read whole. Every name the game knows (Tune.KEYS) is written the way a
# line's name is read (Tune.key: no accents, capitals, commas...): else that line could never be read, and its
# number was the game's own whatever the file said (the Couteau suisse's two lines, until 0.89). And the file
# has no line the game cannot read.
#   godot --headless --path . -s tests/tune_089.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

func _init() -> void:
	var bad: Array = []
	for section in Tune.KEYS:
		if Tune.key(section) != section:
			bad.append("[%s]" % section)
		for name in Tune.KEYS[section]:
			if Tune.key(name) != name:
				bad.append(name)
	check(bad.is_empty(), "chaque nom connu du jeu peut être lu dans le fichier %s" % ("" if bad.is_empty() else str(bad)))
	Tune.load_file()
	check(Tune.problems.is_empty(), "equilibrage.txt lu en entier, aucune ligne ignorée %s" % ("" if Tune.problems.is_empty() else str(Tune.problems)))
	check(is_equal_approx(Game.SWISS_SLOW, 0.75) and is_equal_approx(Game.SWISS_ZONE, 1.4), "le Couteau suisse prend ses nombres du fichier (%.2f, %.2f)" % [Game.SWISS_ZONE, Game.SWISS_SLOW])
	check(Game.COYOTE > 0 and Game.JUMP_BUF > 0 and Game.STOP_HIT > 0 and Game.STOP_KO >= Game.STOP_HIT, "grâce au bord, appui retenu, arrêts sur image : lus (%.2f, %.2f, %.2f, %.2f)" % [Game.COYOTE, Game.JUMP_BUF, Game.STOP_HIT, Game.STOP_KO])
	print("BILAN équilibrage 0.89 : %d vérifications, %d échecs" % [n, fails])
	quit(0 if fails == 0 else 1)
