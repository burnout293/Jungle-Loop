extends SceneTree
# 0.89 (11/12): every piece of music sounds as loud as the others. Each file of assets/music has its loudness
# in tracks.json ("lufs", BS.1770 integrated, measured on the file), Audio.MUSIC_LUFS is the quietest one's,
# and a louder file is brought down to it, never up. A new file without its measure fails here.
#   godot --headless --path . -s tests/music_089.gd

var fails := 0
var n := 0

func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		fails += 1
	print(("ok   " if ok else "ÉCHEC ") + what)

func _init() -> void:
	var au = load("res://scripts/audio.gd").new()
	var raw = FileAccess.get_file_as_string("res://assets/music/tracks.json")
	var parsed = JSON.parse_string(raw)
	check(parsed is Dictionary and parsed.has("menu") and parsed.has("run"), "tracks.json se lit, menu et course compris")
	au.tracks = parsed if parsed is Dictionary else {}
	var lufs: Dictionary = au.tracks.get("lufs", {})
	var files: Array = []
	for f in DirAccess.get_files_at("res://assets/music"):
		if f.get_extension() in ["mp3", "ogg"]:
			files.append(f)
	var missing = files.filter(func(f): return not lufs.has(f))
	check(not files.is_empty() and missing.is_empty(), "chaque musique a sa sonie mesurée (%d fichiers) %s" % [files.size(), "" if missing.is_empty() else str(missing)])
	var quietest := 0.0
	for f in lufs:
		quietest = minf(quietest, float(lufs[f]))
	check(is_equal_approx(au.MUSIC_LUFS, quietest), "la cible est la musique la plus douce (%.1f LUFS)" % au.MUSIC_LUFS)
	var up = files.filter(func(f): return au.trim_of(f) > 0.0)
	check(up.is_empty(), "aucune musique n'est montée, seulement baissée")
	check(is_equal_approx(au.trim_of("menu-mystere.mp3"), 0.0), "l'accueil reste tel quel (%.1f dB)" % au.trim_of("menu-mystere.mp3"))
	check(absf(au.trim_of("run-brass.mp3") + 1.1) < 0.01, "la course baisse de 1,1 dB (%.1f dB)" % au.trim_of("run-brass.mp3"))
	check(absf(au.trim_of("run-orage.mp3") + 2.2) < 0.01, "« Orage » baisse de 2,2 dB (%.1f dB)" % au.trim_of("run-orage.mp3"))
	check(is_equal_approx(au.trim_of("inconnue.mp3"), 0.0), "un fichier inconnu n'est pas touché")
	au.free()
	print("BILAN musique 0.89 : %d vérifications, %d échecs" % [n, fails])
	quit(0 if fails == 0 else 1)
