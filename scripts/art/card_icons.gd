# Every small picture in the game: one family of solid, single-colour marks, like rubber stamps on
# a form. Drawn from paths on a 24-unit grid, rasterised on first use and cached. Local only.
extends RefCounted

const SCALE: float = 8.0
const MUGSHOT: String = "res://assets/ui/mugshot_%s.png"

## A part is a filled path, "~width path" (a line), "o x y r" (a dot) or "@ x y r width" (a ring).
const ICONS: Dictionary = {
	"hook": ["~2.6 M15 5.5V15a5 5 0 01-10 0v-1", "M2 15.5l3-6 3 6z", "@ 15 4 1.8 1.8"],
	"skates": ["M5 2.5h7v6l6.5 2.2A3 3 0 0120.5 13.5v2H5z", "M4 16.5h17v1.5H4z", "o 8 20.5 2", "o 17 20.5 2"],
	"glue": ["M10 1.5h4v3h-4z", "M8.5 5.5h7l1.5 4v3.5H7V9.5z", "M3 19c-.5-3 2.5-4 5-3.5 2-2 6-2 8 0 2.5-.5 5.5.5 5 3.5-.4 2.5-4 3-9 3s-8.6-.5-9-3z"],
	"fake_house": ["M12 2L1.5 11h3v11h15V11h3zM7 13c2-1 3.5-.7 5 .4 1.5-1.1 3-1.4 5-.4 0 3-1.4 4.2-3.2 4.2-.8 0-1.3-.5-1.8-1-.5.5-1 1-1.8 1C8.4 17.2 7 16 7 13z"],
	"smoke": ["M6.5 17.5a5 5 0 01-.6-9.96A6.5 6.5 0 0118.3 7.1 5.2 5.2 0 0117.8 17.5z", "~1.9 M5 21h9M17.5 21h2"],
	"shutters": ["M3 2h18v4H3z", "M4 7.5h16v2.6H4z", "M4 11.4h16v2.6H4z", "M4 15.3h16v2.6H4z", "M3 19.2h18V22H3z"],
	"nope": ["M8 2h8l6 6v8l-6 6H8l-6-6V8zM6 10.3h12v3.4H6z"],
	"deal_breaker": ["M4 2h8L9.5 8l3 3-3 4 2 7H4z", "M15 2h5v20h-5.5l-2-6.5 3-4-3-3.2z"],
	"card": ["M5 2h14v20H5zM12 7l1.5 3.3 3.5.4-2.6 2.4.7 3.5L12 14.9l-3.1 1.7.7-3.5L7 10.7l3.5-.4z"],
	"house": ["M12 2L1.5 11h3v11h6v-6.5h3V22h6V11h3z"],
	"throw": ["M15 2l7.5 6h-2v7h-11V8h-2z", "~2 M2 22c.8-4 2.5-6.5 5-8M7 22c.5-1.8 1.5-3 3-4"],
	"carry": ["M6 1.5h12v7.5H6z", "o 12 13.5 2.6", "~2.2 M4.5 8v4.5l4 4M19.5 8v4.5l-4 4", "M7.5 22c0-3.5 1.5-5 4.5-5s4.5 1.5 4.5 5z"],
	"donut": ["M12 2a10 10 0 100 20 10 10 0 000-20zM12 8.5a3.5 3.5 0 110 7 3.5 3.5 0 010-7zM5.6 9.5l1.5-1.5 1 1-1.5 1.5zM16.3 6l1.6 1.1-.8 1.2-1.6-1.1zM17 14.8l1.3 1.3-1 1-1.3-1.3zM8.3 17.3l1.7.8-.6 1.3-1.7-.8z"],
	"pizza": ["M2 5.5C8 2.3 16 2.3 22 5.5L20.8 8C15.5 5.4 8.5 5.4 3.2 8z", "M4.3 9.8c4.8-2 10.6-2 15.4 0L12 22.5zM9.8 10.8a1.4 1.4 0 100 2.8 1.4 1.4 0 000-2.8zM13.4 14.2a1.2 1.2 0 100 2.4 1.2 1.2 0 000-2.4z"],
	"fish": ["M1.5 12c3-5 9-7 14.5-3l5.5-4v14L16 15c-5.5 4-11.5 2-14.5-3zM6.5 9.7a1.2 1.2 0 100 2.4 1.2 1.2 0 000-2.4z"],
	"cactus": ["~4.4 M12 4v12", "~2.8 M12 12.5H8.5A2.5 2.5 0 016 10V7.5", "~2.8 M12 11h3.5A2.5 2.5 0 0018 8.5V6", "M6.5 17h11l-1.2 5H7.7z"],
	"mouse": ["~2 M6 9a6 6 0 0112 0v6a6 6 0 01-12 0z", "M11.2 4.2v6.6H7.2V9a5 5 0 014-4.8z"],
	"mouse_right": ["~2 M6 9a6 6 0 0112 0v6a6 6 0 01-12 0z", "M12.8 4.2v6.6h4V9a5 5 0 00-4-4.8z"],
	"wheel": ["~2 M6 9a6 6 0 0112 0v6a6 6 0 01-12 0z", "~2.6 M12 7v3.5"],
	"crosshair": ["@ 12 12 6.5 2.2", "~2.2 M12 2v5.5M12 16.5V22M2 12h5.5M16.5 12H22"],
	"aim": ["@ 12 12 6.5 2.2", "~2.2 M12 2v5.5M12 16.5V22M2 12h5.5M16.5 12H22"],
	"gun_oinkers": ["M1.5 7h12v5H9l-1 8H3.5l1-8h-3z", "o 17 7 1.5", "o 21 10 1.3", "o 17 13 1.2"],
	"gun_vaultie": ["M1.5 6h12v9h-12z", "M14.5 8h4v5h-4z", "M20 8.5h2.5v4H20z", "o 6 18 3"],
	"gun_sackett": ["~2.6 M12 22v-7L6.5 9V3.5M12 15l5.5-6V3.5", "~1.4 M6.5 4c2 4.5 9 4.5 11 0", "o 12 8 2.2"],
	"gun_ching": ["M1.5 10H14v2h8.5v1.8H14V15H9l-1 5.5H4.5l1-5.5h-4z", "M5.5 6h7.5v2.2H5.5z"],
	"coin": ["@ 12 12 9.5 2.2", "~2 M15 9.2c-.6-1.3-1.8-1.8-3-1.8-1.7 0-3 .8-3 2.2 0 3.2 6.2 1.6 6.2 4.9 0 1.5-1.4 2.2-3.2 2.2-1.5 0-2.7-.6-3.3-1.9M12 5.7v12.6"],
	"crown": ["M2 6l5.5 4.5L12 3l4.5 7.5L22 6l-2 11H4z", "M4 18.5h16V21H4z"],
	"bell": ["M12 2a6.5 6.5 0 016.5 6.5V14l2 4h-17l2-4V8.5A6.5 6.5 0 0112 2z", "M9.5 19.5h5a2.5 2.5 0 01-5 0z"],
	"star": ["M12 1.5l3.1 7.2 7.4.6-5.6 5 1.7 7.7L12 17.8 5.4 22l1.7-7.7-5.6-5 7.4-.6z"],
	"door": ["M5 2h14v20H5zM14.5 11a1.3 1.3 0 100 2.6 1.3 1.3 0 000-2.6z"],
	"walk": ["o 13.5 3.8 2.4", "~2.5 M12.5 8.5l-2 6 3.5 3 1 4.5M10.5 14.5L8.5 18l-4 2.5M12.5 8.5l3.5 3.5 3.5.5M12.5 8.5L8 9.5 6.5 13"],
	"flag": ["~2.4 M5 2v20", "M6 3c4-2 8 2 14 0v10c-6 2-10-2-14 0z"],
	"rival": ["M12 2a10 10 0 100 20 10 10 0 000-20zM4.5 9c2.5-1.5 5.5-1 7.5.5 2-1.5 5-2 7.5-.5 0 3.5-1.8 5-4 5-1.5 0-2.5-1-3.5-2-1 1-2 2-3.5 2-2.2 0-4-1.5-4-5z"],
	"hourglass": ["M5 2h14v2.8H5z", "M5 19.2h14V22H5z", "M6.5 6h11c0 3-2 4.5-4 6 2 1.5 4 3 4 6h-11c0-3 2-4.5 4-6-2-1.5-4-3-4-6z"],
	"no": ["~3.2 M5 5l14 14M19 5L5 19"],
	"tick": ["~3.2 M4 12.5L9.5 18 20.5 6"],
	"arrow": ["~2.8 M3 12h17M13.5 5.5L20 12l-6.5 6.5"],
	"back": ["~2.8 M21 12H4M10.5 5.5L4 12l6.5 6.5"],
	"bag": ["M9 1.5h6l-1.5 4h-3z", "M9.5 6.5h5c4 3 6 7 6 10.5 0 3.5-2.5 5-8.5 5s-8.5-1.5-8.5-5C3.5 13.5 5.5 9.5 9.5 6.5z"],
	"lock": ["~2.4 M7.5 11V7.5a4.5 4.5 0 019 0V11", "M4.5 10.5h15V22h-15zM12 13.5a1.7 1.7 0 00-.9 3.1V19h1.8v-2.4a1.7 1.7 0 00-.9-3.1z"],
	"warn": ["M12 2l10.5 19.5h-21zM10.8 9h2.4v6h-2.4zM10.8 16.5h2.4V19h-2.4z"],
	"crate": ["M3 4h18v4H3z", "M4 9.5h16V21H4zM9.5 12v2.2h5V12z"],
	"tower": ["M7 9h10v13h-3.5v-4h-3v4H7zM12 11a2 2 0 100 4 2 2 0 000-4z", "M12 1l6 7H6z"],
	"bolt": ["M14 1L4 13.5h6.5L9 23 20 9.5h-7z"],
	"stars": ["M9 3l1.8 5.2L16 10l-5.2 1.8L9 17l-1.8-5.2L2 10l5.2-1.8z", "M18 13l1.1 2.9L22 17l-2.9 1.1L18 21l-1.1-2.9L14 17l2.9-1.1z"],
	"eye": ["M1.5 12C4.5 7 8 5 12 5s7.5 2 10.5 7c-3 5-6.5 7-10.5 7S4.5 17 1.5 12zM12 8a4 4 0 100 8 4 4 0 000-8z", "o 12 12 1.9"],
	"eyeoff": ["~2.2 M2.5 12C5 8 8.3 6 12 6s7 2 9.5 6c-2.5 4-5.8 6-9.5 6S5 16 2.5 12z", "~2.6 M4 21L20 3"],
	"person": ["o 12 7 4.5", "M3 22c0-5.5 3.5-8.5 9-8.5s9 3 9 8.5z"],
	"tackle": ["o 19.5 8 2.5", "~3 M16 10.5L9 13.5 2.5 13M9 13.5l-4 4.5", "~2.4 M15.5 11l6.5 4", "~1.8 M2 22h20"],
	"shield": ["M12 1.5l9 3.5c0 8-3 14-9 17.5C6 19 3 13 3 5zM7.5 11.5l3.5 4 6-7-1.6-1.4-4.5 5.2L9 10.2z"],
	"run": ["~3 M4 5l7 7-7 7M12 5l7 7-7 7"],
	"jump": ["~3 M5 10.5l7-7 7 7M12 4.5V16", "M4 19.5h16V22H4z"],
	"pause": ["M5 3h5v18H5z", "M14 3h5v18h-5z"],
	"play": ["M5 2.5L21 12 5 21.5z"],
	"power": ["~2.8 M7 5.5a8.5 8.5 0 1010 0M12 2v9"],
	"leave": ["M3 2h10v3H6v14h7v3H3z", "~2.6 M10 12h11M16.5 7.5L21 12l-4.5 4.5"],
	"join": ["M21 2H11v3h7v14h-7v3h10z", "~2.6 M2 12h11M8.5 7.5L13 12l-4.5 4.5"],
	"network": ["M8.5 2h7v6h-7z", "M2 16h7v6H2z", "M15 16h7v6h-7z", "~2 M12 8v4M5.5 16v-4h13v4"],
	"friends": ["o 8.5 7 3.9", "M1 21c0-5.2 3-8 7.5-8S16 15.8 16 21z", "o 17.5 8 3", "M17.8 21H23c0-4.8-2-7-5.5-7.2-.6 0-1.2.1-1.8.2 1.5 1.7 2.2 4 2.1 7z"],
	"invite": ["o 9 7.5 4", "M1 21.5C1 16.5 4 14 9 14s8 2.5 8 7.5z", "~2.6 M19.5 4v7M16 7.5h7"],
	"pin": ["M12 1.5a7.5 7.5 0 017.5 7.5c0 5-4.5 9-7.5 13.5C9 18 4.5 14 4.5 9A7.5 7.5 0 0112 1.5zM12 6a3 3 0 100 6 3 3 0 000-6z"],
	"copy": ["M3 2h12v3H6v12H3z", "M8 7h13v15H8z"],
	"rematch": ["~2.8 M19.5 12a7.5 7.5 0 11-2.5-5.6", "M21 2v7h-7z"],
	"help": ["~2.8 M7.5 8a4.5 4.5 0 119 0c0 3.2-4.5 3.5-4.5 7", "o 12 20 1.9"],
	"trophy": ["M6 2h12v7a6 6 0 01-12 0z", "~2 M6 4H2.5c0 4 1.5 6 4 6M18 4h3.5c0 4-1.5 6-4 6", "M10.8 14h2.4v4h-2.4z", "M7 18h10v4H7z"],
	"unplug": ["~2.4 M2 22l4.5-4.5M22 2l-4.5 4.5", "M5 12l7 7-2 2a5 5 0 01-7-7z", "M12 5l7 7 2-2a5 5 0 00-7-7z"],
	"gear": ["@ 12 12 5.5 3.4", "~3 M12 2.2v3M12 18.8v3M2.2 12h3M18.8 12h3M5.1 5.1l2 2M16.9 16.9l2 2M5.1 18.9l2-2M16.9 7.1l2-2"],
	"speaker": ["M2 8.5h5L13.5 3v18L7 15.5H2z", "~2.2 M16.5 8.5c2 2 2 5 0 7M19.5 5.5c3.5 4 3.5 9 0 13"],
	"gamepad": ["M7 6h10c3.5 0 5 4 5.5 8.5.3 3.5-2.5 5-4.5 3L15.5 15h-7L6 17.5c-2 2-4.8.5-4.5-3C2 10 3.5 6 7 6zM6.8 8.5v1.7H5v1.6h1.8v1.7h1.6v-1.7h1.8v-1.6H8.4V8.5zM16 9a1.3 1.3 0 100 2.6A1.3 1.3 0 0016 9z"],
	"invert": ["~2.6 M7.5 21V4M3.5 8l4-4.5 4 4.5M16.5 3v17M12.5 16l4 4.5 4-4.5"],
	"fullscreen": ["~2.8 M3 9V3h6M15 3h6v6M21 15v6h-6M9 21H3v-6"],
	"vsync": ["M1.5 3h21v14h-21zM4 5.5v9h16v-9z", "M8 19h8v2.5H8z"],
	"motion": ["o 15 12 6.5", "~2.2 M2 7h5M1.5 12h4M2 17h5"],
	"symbol_0": ["o 12 12 9.5"],
	"symbol_1": ["M12 2l10.5 19h-21z"],
	"symbol_2": ["M3 3h18v18H3z"],
	"symbol_3": ["M12 1.5L22.5 12 12 22.5 1.5 12z"],
	"symbol_4": ["M12 1.5l3.1 7.2 7.4.6-5.6 5 1.7 7.7L12 17.8 5.4 22l1.7-7.7-5.6-5 7.4-.6z"],
	"symbol_5": ["M8.5 2h7v6.5H22v7h-6.5V22h-7v-6.5H2v-7h6.5z"],
	"none": ["@ 12 12 9 2.4", "~2.4 M6 18L18 6"],
	"pack": ["M12 1.5l9.5 5-9.5 5-9.5-5z", "M2 8.5l9 4.7v9.3l-9-4.8z", "M22 8.5l-9 4.7v9.3l9-4.8z"],
	"skin": ["M12 1.5c4 5.5 7 9 7 13a7 7 0 01-14 0c0-4 3-7.5 7-13z"],
	"hat": ["M7 3h10v11H7z", "M2 15.5h20V19H2z"],
	"hat_cap": ["M3 15a8 8 0 0116 0z", "M3 16.5h19.5V19H3z"],
	"hat_party": ["M12 4l6.5 17.5h-13z", "o 12 3.5 2"],
	"hat_halo": ["~2.6 M3 8c0-5 18-5 18 0s-18 5-18 0z", "o 12 18 3.5"],
	"hat_cowboy": ["M7 14c0-9 2.5-10 5-7 2.5-3 5-2 5 7z", "M1 12c2 3 4 4 11 4s9-1 11-4c0 5-4 8-11 8S1 17 1 12z"],
	"hat_chef": ["M6 13.5A4.5 4.5 0 016.5 5a6 6 0 0111 0 4.5 4.5 0 01.5 8.5V17H6z", "M6 18.5h12V22H6z"],
	"effect_hearts": ["M12 21C3 14.5 1.5 10.5 2.5 7 3.8 3 9 2.5 12 7c3-4.5 8.2-4 9.5 0 1 3.5-.5 7.5-9.5 14z"],
	"effect_fireworks": ["~2.4 M12 2v5M12 17v5M2 12h5M17 12h5M5 5l3.5 3.5M15.5 15.5L19 19M19 5l-3.5 3.5M8.5 15.5L5 19"],
	"effect_bubbles": ["@ 9 14 5.5 2.2", "@ 18 7 3 2.2", "o 19 18 2"],
}
## Names that share a picture.
const SAME: Dictionary = {"hat_crown": "crown", "hat_tophat": "hat", "effect": "stars", "effect_gold": "stars"}

static var _portraits: Dictionary = {}
static var _cache: Dictionary = {}


static func has(id: String) -> bool:
	return ICONS.has(id) or SAME.has(id)


static func icon(id: String, color: Color = Tokens.INK) -> Texture2D:
	var key: String = "i:%s:%s" % [id, color.to_html()]
	if not _cache.has(key):
		_cache[key] = _raster(24, 24, _body(id, color), SCALE)
	return _cache[key]


## An award: a red seal with the mark of what it was for.
static func medal(inner: String, color: Color = Tokens.ALARM_RED) -> Texture2D:
	var key: String = "m:%s:%s" % [inner, color.to_html()]
	if not _cache.has(key):
		var ink: String = "#" + color.to_html(false)
		var body: String = """<circle cx="12" cy="12" r="11" fill="none" stroke="%s" stroke-width="1.3"/>
			<circle cx="12" cy="12" r="9" fill="none" stroke="%s" stroke-width="0.6"/>
			<g transform="translate(6.6 6.6) scale(0.45)">%s</g>""" % [ink, ink, _body(inner, color)]
		_cache[key] = _raster(24, 24, body, SCALE)
	return _cache[key]


## A shop: its sign over as many storeys as it has.
static func house(kind: String, floors: int, color: Color = Tokens.INK) -> Texture2D:
	var key: String = "h:%s:%d:%s" % [kind, floors, color.to_html()]
	if not _cache.has(key):
		var body: String = _body(kind, color)
		for floor: int in floors:
			body += '<rect x="3" y="%f" width="18" height="2.6" fill="#%s"/>' % [33.4 - floor * 3.8, color.to_html(false)]
		_cache[key] = _raster(24, 36, body, SCALE)
	return _cache[key]


## The police photograph of a character (made by tools/look/crew.gd -- --mugshots).
static func portrait(character: String) -> Texture2D:
	if not _portraits.has(character):
		var path: String = MUGSHOT % character
		_portraits[character] = load(path) as Texture2D if ResourceLoader.exists(path) else icon("person")
	return _portraits[character]


## The player's shape in the player's colour; symbol is one of Tokens.PLAYER_SYMBOLS.
static func player_symbol(symbol: String, color: Color) -> Texture2D:
	return icon("symbol_%d" % maxi(Tokens.PLAYER_SYMBOLS.find(symbol), 0), color)


## A picture that keeps its shape inside a square of the given side.
static func rect(parent: Node, texture: Texture2D, side: float) -> TextureRect:
	var node: TextureRect = TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.custom_minimum_size = Vector2(side, side)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(node)
	return node


static func _body(id: String, color: Color) -> String:
	var ink: String = "#" + color.to_html(false)
	var body: String = ""
	for part: String in ICONS.get(SAME.get(id, id), ICONS["star"]):
		var words: PackedStringArray = part.split(" ", false, 1)
		if words[0].begins_with("~"):
			body += '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' \
					% [words[1], ink, words[0].substr(1)]
		elif words[0] == "o" or words[0] == "@":
			var values: PackedStringArray = words[1].split(" ")
			var paint: String = 'fill="%s"' % ink if words[0] == "o" else 'fill="none" stroke="%s" stroke-width="%s"' % [ink, values[3]]
			body += '<circle cx="%s" cy="%s" r="%s" %s/>' % [values[0], values[1], values[2], paint]
		else:
			body += '<path d="%s" fill="%s" fill-rule="evenodd"/>' % [part, ink]
	return body


static func _raster(wide: int, tall: int, body: String, scale: float) -> Texture2D:
	var image: Image = Image.new()
	var error: Error = image.load_svg_from_string(('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' \
			% [wide, tall, wide, tall]) + body + "</svg>", scale)
	if error != OK:
		push_error("Bad SVG art")
		return PlaceholderTexture2D.new()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
