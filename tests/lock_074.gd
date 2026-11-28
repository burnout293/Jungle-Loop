extends SceneTree
# 0.74: his own key for the debug menu (lock.gd, tools/cle_debug.py). The game and the tool reckon the same
# fingerprint (a test phrase, never his: the vector below comes from tools/cle_debug.py); case, spaces and dashes
# do not count; a wrong phrase does not open. Nothing is written on the device (no attempt() here).

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

func _init() -> void:
	var k = {"salt": "00112233", "rounds": 50, "print": "753b6cfa1176e565c5339793bec1b081d4b9fc5da782208798844c4a7d06e3c8"}
	check(Lock.proof("Phrase de test du banc", k).sha256_text() == k["print"], "le jeu et l'outil font la même empreinte")
	check(Lock.proof("phrase DE test-du-banc ", k).sha256_text() == k["print"], "majuscules, espaces et tirets ne comptent pas")
	check(Lock.proof("Phrase de test du bang", k).sha256_text() != k["print"], "une autre phrase n'ouvre pas")
	var t0 = Time.get_ticks_msec()
	Lock.proof("Phrase de test du banc", {"salt": "00", "rounds": 200000})
	var ms = Time.get_ticks_msec() - t0
	check(ms < 3000, "200 000 tours (tools/cle_debug.py) : %d ms" % ms)
	print("BILAN clé de debug 0.74 : %d vérifications, %d échecs" % [n, fails])
	quit()
