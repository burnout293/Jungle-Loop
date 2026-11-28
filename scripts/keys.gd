class_name Keys
extends RefCounted
## (0.74) The keyboard, set in Réglages → Touches (the user's « un menu de réglage pour customiser ses touches »).
## Each action has up to two keys, kept by their place on the keyboard (physical keycodes: the same keys on an
## AZERTY or a QWERTY: KEY_Z is the AZERTY's W), and shown by what is written on them in this layout.
## « Compétence 1 » to « 4 »: the HUD's buttons, left to right as shown (the Sphère's first, then the equipped
## ones): with W, X, V or 1, 2, 3, whatever is equipped.

const ACTIONS := [
	["jump", "Sauter / voler"],
	["skill1", "Compétence 1"], ["skill2", "Compétence 2"], ["skill3", "Compétence 3"], ["skill4", "Compétence 4"],
	["ball", "Sphère"], ["tnt", "Fana de TNT"], ["monster", "RedMonster"], ["dash", "Esquive"], ["slow", "Sablier"],
	["boots", "Bottes de métal"], ["pause", "Pause"],
]
const SLOTS := 2                          # keys per action
const DEFAULT := {
	"jump": [KEY_SPACE, KEY_UP],
	"skill1": [KEY_1, KEY_Z], "skill2": [KEY_2, KEY_X], "skill3": [KEY_3, KEY_V], "skill4": [KEY_4, KEY_NONE],
	"ball": [KEY_B, KEY_NONE], "tnt": [KEY_F, KEY_T], "monster": [KEY_R, KEY_NONE], "dash": [KEY_SHIFT, KEY_E],
	"slow": [KEY_Q, KEY_A], "boots": [KEY_DOWN, KEY_S], "pause": [KEY_ESCAPE, KEY_P],
}
const NAMES := {KEY_SPACE: "Espace", KEY_UP: "Haut", KEY_DOWN: "Bas", KEY_LEFT: "Gauche", KEY_RIGHT: "Droite",
	KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_ESCAPE: "Échap", KEY_ENTER: "Entrée", KEY_TAB: "Tab",
	KEY_BACKSPACE: "Retour", KEY_KP_ENTER: "Entrée"}

static var map: Dictionary = {}           # action -> [physical keycodes] (KEY_NONE: none there)
static var learned: Dictionary = {}       # physical keycode -> what is written on it, seen on a key pressed
static var web_map: Dictionary = {}       # (the web) the browser's layout, "KeyZ" -> "w" (navigator.keyboard)
static var web_asked := false

## (the web) A browser does not tell the layout to Godot: its own map is asked for (Chrome, Edge), and every key
## pressed teaches what is written on it (every browser).
static func ask_layout() -> void:
	if not OS.has_feature("web") or web_asked:
		return
	web_asked = true
	JavaScriptBridge.eval("try{navigator.keyboard&&navigator.keyboard.getLayoutMap().then(function(m){var o={};m.forEach(function(v,k){o[k]=v});window._jlLayout=o})}catch(e){}", true)

static func learn(e: InputEventKey) -> void:
	var k = code_of(e)
	if e.key_label != KEY_NONE and ((k >= KEY_A and k <= KEY_Z) or (k >= KEY_0 and k <= KEY_9)):
		learned[k] = e.key_label

static func _web_label(code: int) -> String:
	if not OS.has_feature("web"):
		return ""
	if web_map.is_empty():                       # (asked again until the browser gives it: it refuses while loading)
		var got = JavaScriptBridge.eval("(function(){if(!window._jlLayout&&navigator.keyboard&&!window._jlAsking){window._jlAsking=1;navigator.keyboard.getLayoutMap().then(function(m){var o={};m.forEach(function(v,k){o[k]=v});window._jlLayout=o}).catch(function(){}).finally(function(){window._jlAsking=0})}return window._jlLayout?JSON.stringify(window._jlLayout):''})()", true)
		if got is String and got != "":
			var d = JSON.parse_string(got)
			if d is Dictionary:
				web_map = d
	var dom = ""
	if code >= KEY_A and code <= KEY_Z:
		dom = "Key" + char(code)
	return str(web_map.get(dom, "")).to_upper()

## The keys from the save (save["keys"]: only what the player changed), the others by default.
static func load_from(saved) -> void:
	map = {}
	for a in DEFAULT:
		map[a] = (DEFAULT[a] as Array).duplicate()
	if saved is Dictionary:
		for a in saved:
			if map.has(a) and saved[a] is Array:
				var ks: Array = []
				for k in saved[a]:
					ks.append(int(k) if (k is int or k is float) else KEY_NONE)
				while ks.size() < SLOTS:
					ks.append(KEY_NONE)
				map[a] = ks.slice(0, SLOTS)

## What the save keeps: the whole map (small).
static func to_save() -> Dictionary:
	return map.duplicate(true)

## The key a key event stands for, by its place (the physical code; a browser that gives none: its code).
static func code_of(e: InputEventKey) -> int:
	var k = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	return k & ~KEY_MODIFIER_MASK

## The action of a key, "" if none.
static func action_of(e: InputEventKey) -> String:
	if map.is_empty():
		load_from({})
	var k = code_of(e)
	if k == KEY_NONE:
		return ""
	for a in map:
		if k in map[a]:
			return a
	return ""

## A key given to an action's slot (taken from wherever else it was); KEY_NONE empties the slot.
static func bind(action: String, slot: int, code: int) -> void:
	if map.is_empty():
		load_from({})
	if code != KEY_NONE:
		for a in map:
			for i in map[a].size():
				if map[a][i] == code:
					map[a][i] = KEY_NONE
	map[action][slot] = code

static func reset() -> void:
	load_from({})

## What is written on a key in this layout (the digits as digits: on an AZERTY they are « & é " »).
static func label(code: int) -> String:
	if code == KEY_NONE:
		return "—"
	if NAMES.has(code):
		return NAMES[code]
	if code >= KEY_0 and code <= KEY_9:
		return str(code - KEY_0)
	if learned.has(code):
		return OS.get_keycode_string(learned[code])
	var w = _web_label(code)
	if w != "":
		return w
	var lab = DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name() != "headless" else KEY_NONE
	var s = OS.get_keycode_string(lab if lab != KEY_NONE else code)
	return s if s != "" else "?"

## An action's first key, written short (the HUD's hints), "" if it has none.
static func short(action: String) -> String:
	if map.is_empty():
		load_from({})
	for k in map.get(action, []):
		if k != KEY_NONE:
			var s = label(k)
			return s if s.length() <= 3 else s.substr(0, 3)
	return ""
