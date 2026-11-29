class_name UiKit
extends RefCounted
## (0.77) The interface kit (reglages/plan-interface.md, method B; tools/make_ui_kit.py): each piece a small
## picture cut in 9, its corners kept whole, its edges and its middle repeated (never stretched), so that a
## frame, a card or a tab takes any size without new pictures. One material at a time: "wood" (the default)
## or "stone" (a skin to buy, later). Its pieces: frame (a window: posts, moss), card (flat, a little lighter
## than a frame's inside), inset (hollow: a value, a field), tab (raised: it can be touched), tag-gold / -blue /
## -red (Passer, Rare, !); their states card-sel, inset-on, tab-hover, tab-sel; the gem posed on a frame.

const DIR := "res://assets/img/ui-kit/"
static var mat := "wood"
static var meta := {}             # material -> {piece -> {margins [l, r, t, b], size, tile}}
static var cache := {}            # "material/piece@scale" -> Texture2D

static func _meta() -> Dictionary:
	if not meta.has(mat):
		var raw = FileAccess.get_file_as_string(DIR + mat + "/kit.json")
		var d = JSON.parse_string(raw) if raw != "" else null
		meta[mat] = d if d is Dictionary else {}
	return meta[mat]

## The material worn: "wood" (the default) or "stone" (the skin « Pierre du temple »); wood if it has no kit.
static func use(m: String) -> void:
	mat = m if FileAccess.file_exists(DIR + m + "/kit.json") else "wood"

static func has(piece: String) -> bool:
	return _meta().has(piece)

## A piece enlarged `k` times (each art pixel k frame units, as the rest of the interface), sharp.
static func tex(piece: String, k: float) -> Texture2D:
	var key = "%s/%s@%.3f" % [mat, piece, k]
	if cache.has(key):
		return cache[key]
	var path = DIR + mat + "/" + piece + ".png"
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		var im = (load(path) as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(roundi(im.get_width() * k), roundi(im.get_height() * k), Image.INTERPOLATE_NEAREST)
		t = ImageTexture.create_from_image(im)
	cache[key] = t
	return t

## A piece as a StyleBox: its corners whole, its edges and middle repeated. `pad` [l, r, t, b]: the room left
## inside, past its margins (art pixels).
static func box(piece: String, k: float, pad: Array = [3, 3, 2, 2]) -> StyleBoxTexture:
	var m: Array = _meta().get(piece, {}).get("margins", [4, 4, 4, 4])
	var sb = StyleBoxTexture.new()
	sb.texture = tex(piece, k)
	sb.texture_margin_left = roundf(m[0] * k)
	sb.texture_margin_right = roundf(m[1] * k)
	sb.texture_margin_top = roundf(m[2] * k)
	sb.texture_margin_bottom = roundf(m[3] * k)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.content_margin_left = (m[0] + pad[0]) * k
	sb.content_margin_right = (m[1] + pad[1]) * k
	sb.content_margin_top = (m[2] + pad[2]) * k
	sb.content_margin_bottom = (m[3] + pad[3]) * k
	return sb

## A frame (a window, a panel): its gem is posed on its moss by whoever shows it (main.gd: every PanelContainer
## whose panel says "gem"). `pad` [l, r, t, b]: the room inside, past its margins (art pixels, may be negative).
static func frame(k: float, pad: Array = [0, 0, -4, -3]) -> StyleBoxTexture:
	var sb = box("frame", k, pad)
	sb.set_meta("gem", true)
	return sb

## A piece's box with its states drawn lighter (hover) or darker: the tags have no picture for them.
static func lit(piece: String, k: float, pad: Array, mod: Color) -> StyleBoxTexture:
	var sb = box(piece, k, pad)
	sb.modulate_color = mod
	return sb

## A tab or a card as a button's four looks: normal, hover, pressed (pushed down a pixel), disabled (greyed);
## `sel`: the chosen one, its gold rim whatever the pointer does.
static func button_looks(b: Button, piece: String, k: float, sel: bool = false, pad: Array = [3, 3, 1, 1]) -> void:
	var normal = piece + ("-sel" if sel and has(piece + "-sel") else "")
	var hover = piece + ("-sel" if sel and has(piece + "-sel") else ("-hover" if has(piece + "-hover") else ""))
	b.add_theme_stylebox_override("normal", box(normal, k, pad))
	b.add_theme_stylebox_override("hover", box(hover, k, pad))
	var down = box(normal, k, [pad[0], pad[1], pad[2] + 1, maxf(0, pad[3] - 1)])
	b.add_theme_stylebox_override("pressed", down)
	var off = box(piece, k, pad)
	off.modulate_color = Color(0.62, 0.62, 0.66)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

## The gem posed on a frame's top edge, in its middle (method B: an ornament never repeated).
static func gem(parent: Control, k: float) -> TextureRect:
	var ov = Control.new()                       # (a container sizes its children: the gem on a plain layer over it,
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE   # which the frame puts inside its margins: the gem goes back up
	ov.set_anchors_preset(Control.PRESET_FULL_RECT) # onto the moss)
	parent.add_child(ov)
	var sb = parent.get_theme_stylebox("panel")
	var up = sb.content_margin_top if sb != null else 0.0
	parent = ov
	var g = TextureRect.new()
	g.texture = tex("gem", k)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.stretch_mode = TextureRect.STRETCH_KEEP
	if g.texture != null:
		g.size = g.texture.get_size()
		g.set_anchors_preset(Control.PRESET_CENTER_TOP)
		g.offset_left = -g.size.x / 2.0
		g.offset_right = g.size.x / 2.0
		g.offset_top = roundf(5 * k) - up
		g.offset_bottom = g.offset_top + g.size.y
	parent.add_child(g)
	return g
