class_name Lock
extends RefCounted
## The debug menu's lock (0.48, 0.64). Five touches on the level badge ask for a password.
## 0.74, the user's « il faut que j'aie accès à un truc de debug quoi qu'il arrive »: HIS key first. A phrase he
## chose himself (tools/cle_debug.py, never written anywhere: reglages/cle-debug.txt holds only its salt and a
## fingerprint), good on every build (the web, the stores' builds too) and every day; once typed, the device keeps
## what proves it (not the phrase, not what the file holds) and the menu opens straight away, for good, until
## « Verrouiller cet appareil ».
## Then, still, the password of the day (not on the stores' builds: it can be worked out from the game's code): the
## day's planet (Monday Lune, Tuesday Mars, Wednesday Mercure, Thursday Jupiter, Friday Vénus, Saturday Saturne,
## Sunday Soleil) then the day of the month plus the month, by the device's own date. Case, accents, spaces and
## dashes are ignored. Debug builds (the editor, the benches, --export-debug) are not locked.

const PLANETS := ["Soleil", "Lune", "Mars", "Mercure", "Jupiter", "Vénus", "Saturne"]   # Time's weekday: 0 is Sunday
const KEPT := "user://jungle-loop-key.txt"
const KEPT_OWN := "user://jungle-loop-devkey.txt"   # (0.74) the proof of his key on this device
const KEY_FILE := "res://reglages/cle-debug.txt"
const TRIES := 5                         # wrong passwords in a row before a pause
const PAUSE := 30.0                      # seconds

static var _open := -1                   # -1 not looked at yet, 0 locked, 1 open
static var wrong := 0
static var wait_until := 0.0             # (ticks, seconds) no try before then
static var _key := {}                    # (0.74) {salt, rounds, print} from KEY_FILE, empty if none

## The password of a day ({weekday, day, month} as Time gives it; today's by default): « Mercure37 ».
static func of_day(d: Dictionary = {}) -> String:
	if d.is_empty():
		d = Time.get_date_dict_from_system()
	return "%s%d" % [PLANETS[int(d["weekday"]) % 7], int(d["day"]) + int(d["month"])]

## (0.66) The builds for the stores (Play: feature « play », Steam: « steam »): no password of the day there.
static func store_build() -> bool:
	return OS.has_feature("play") or OS.has_feature("steam")

## (0.74) His key's salt, rounds and fingerprint (reglages/cle-debug.txt: « sel … », « tours … », « empreinte … »).
static func own_key() -> Dictionary:
	if _key.is_empty() and FileAccess.file_exists(KEY_FILE):
		var k := {}
		for raw in FileAccess.get_file_as_string(KEY_FILE).split("\n"):
			var line = raw.split("#")[0].strip_edges()
			var parts = line.split(" ", false)
			if parts.size() == 2:
				k[parts[0]] = parts[1]
		if k.has("sel") and k.has("tours") and k.has("empreinte") and str(k["tours"]).is_valid_int():
			_key = {"salt": str(k["sel"]), "rounds": int(k["tours"]), "print": str(k["empreinte"]).to_lower()}
	return _key

## (0.74) What a phrase proves: its hash `rounds` times over (the device keeps this; the file holds its own hash).
static func proof(phrase: String, k: Dictionary) -> String:
	var h = (str(k["salt"]) + normal(phrase)).sha256_text()
	for i in int(k["rounds"]) - 1:
		h = h.sha256_text()
	return h

static func unlocked() -> bool:
	if OS.is_debug_build():
		return true
	if _open < 0:
		_open = 0
		var k = own_key()
		if not k.is_empty() and FileAccess.file_exists(KEPT_OWN):
			if FileAccess.get_file_as_string(KEPT_OWN).strip_edges().sha256_text() == k["print"]:
				_open = 1
		if _open == 0 and not store_build() and FileAccess.file_exists(KEPT):
			if FileAccess.get_file_as_string(KEPT).strip_edges() == normal(of_day()):
				_open = 1
	return _open == 1

## Seconds before the next try is taken (after TRIES wrong ones in a row), 0 if it can be tried now.
static func waiting() -> float:
	return maxf(0.0, wait_until - Time.get_ticks_msec() / 1000.0)

## A password typed: true (and the device remembers it) if it is his key, or the password of the day.
static func attempt(password: String) -> bool:
	if waiting() > 0:
		return false
	var k = own_key()
	if not k.is_empty():
		var pr = proof(password, k)
		if pr.sha256_text() == k["print"]:
			_keep(KEPT_OWN, pr)
			return true
	if store_build() or normal(password) != normal(of_day()):
		wrong += 1
		if wrong >= TRIES:
			wrong = 0
			wait_until = Time.get_ticks_msec() / 1000.0 + PAUSE
		return false
	_keep(KEPT, normal(of_day()))
	return true

static func _keep(path: String, what: String) -> void:
	wrong = 0
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(what)
		f.close()
	_open = 1

## This device asks for the password again.
static func forget() -> void:
	_open = 0
	for path in [KEPT, KEPT_OWN]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

static func normal(password: String) -> String:
	var t = password.strip_edges().to_upper().replace(" ", "").replace("-", "")
	for pair in [["É", "E"], ["È", "E"], ["Ê", "E"], ["Ë", "E"]]:
		t = t.replace(pair[0], pair[1])
	return t
