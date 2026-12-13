# Sentences made of pictures: icons, arrows, key caps and a number here and there, so players
# read as little as possible. Also which pictures stand for each card, prompt, toast and award.
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const PAD_NAMES: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X",
		JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3"}

## Where a card is used.
const USE: Dictionary = {"door": ["door", "&interact"], "vault": ["vault"],
		"street": ["street3", "@play_card"], "aim": ["aim", "@play_card"], "now": ["@play_card"]}
## Card id -> [where it is used, what happens].
const CARDS: Dictionary = {
	"deed": ["door", ["flag"]],
	"cash_bundle": ["now", ["bag"]],
	"penthouse": ["street", ["penthouse", "=+50%"]],
	"payday": ["now", ["payday", "=+2"]],
	"toll_booth": ["street", ["coin", "=2s"]],
	"rent_hike": ["now", ["coin", "=x2"]],
	"collector": ["now", ["collector", "rival", "=5K"]],
	"tax_day": ["now", ["rival", "coin", "=2K"]],
	"crowbar": ["door", ["dial", "deed"]],
	"big_job": ["door", ["dial", "street3"]],
	"swap_meet": ["door", ["swap_meet", "rival"]],
	"stun_dart": ["aim", ["stars"]],
	"alarm": ["door", ["shield"]],
	"glue_trap": ["now", ["rival", "glue_trap"]],
	"smoke_bomb": ["aim", ["eyeoff", "!alarm"]],
	"grapple": ["aim", ["run", "=x3"]],
	"neon_sign": ["door", ["neon_sign", "coin", "=x2"]],
	"double_lock": ["door", ["dial", "=+2"]],
	"sticky_step": ["door", ["rival", "sticky_step"]],
	"court_order": ["now", ["deed", "back"]],
	"loophole": ["now", ["!coin", "=45s"]],
	"slip_away": ["now", ["!tackle", "=6s"]],
	"air_horn": ["now", ["rival", "!dial"]],
	"sticky_fingers": ["now", ["rival", "bag", "=4K"]],
	"stethoscope": ["now", ["dial", "=-2"]],
	"soft_shoes": ["now", ["dial", "!alarm"]],
	"buyout": ["door", ["coin", "flag"]],
	"condemned": ["door", ["rival", "!flag"]],
	"open_title": ["door", ["flag", "=?"]],
	"quick_sale": ["door", ["flag", "bag"]],
	"clean_slate": ["now", ["!payday", ">", "payday"]],
	"early_rent": ["now", ["coin", "bag", "=x2"]],
	"block_party": ["street", ["coin", "=x3"]],
	"courier": ["now", ["bag", "vault", "=-30%"]],
	"mail_redirect": ["now", ["rival", "coin", "back"]],
	"cab_home": ["now", ["run", "vault"]],
	"tow_line": ["now", ["rival", "back"]],
	"marbles": ["now", ["marbles", "stars"]],
	"cash_magnet": ["now", ["cash_magnet", "bag"]],
}
## Prompt string key -> [held down, pictures].
const PROMPTS: Dictionary = {
	"PROMPT_CRATE": [true, ["crate"]],
	"PROMPT_ZIP": [false, ["zip"]],
	"PROMPT_CASH": [false, ["payday", ">", "coin"]],
	"PROMPT_JOB": [true, ["dial"]],
	"PROMPT_DEED": [true, ["flag"]],
	"PROMPT_ALARM": [true, ["alarm"]],
	"PROMPT_CROWBAR": [true, ["crowbar"]],
	"PROMPT_BIG_JOB": [true, ["big_job", "street3"]],
	"PROMPT_SWAP_MEET": [true, ["swap_meet"]],
	"PROMPT_NEON_SIGN": [true, ["neon_sign"]],
	"PROMPT_DOUBLE_LOCK": [true, ["double_lock"]],
	"PROMPT_STICKY_STEP": [true, ["sticky_step"]],
	"PROMPT_OPEN_TITLE": [true, ["open_title"]],
	"PROMPT_QUICK_SALE": [true, ["quick_sale"]],
	"PROMPT_BUYOUT": [true, ["buyout"]],
	"PROMPT_CONDEMNED": [true, ["condemned"]],
}
## Rejection or hint string key -> pictures. "~KEY" is a word or two where pictures would mislead.
const TOASTS: Dictionary = {
	"go to the door": ["walk", ">", "door"],
	"HINT_HOLD_AT_DOOR": ["walk", ">", "door", "&interact"],
	"busy": ["!hourglass"],
	"already interacting": ["!hourglass"],
	"match not running": ["hourglass", "!play"],
	"not your card": ["!payday"],
	"wrong street": ["!deed", "~TOAST_STREET"],
	"already owned": ["!flag", "~TOAST_OWNED"],
	"not your building": ["!door", "~TOAST_NOT_YOURS"],
	"already has an alarm": ["alarm", "tick"],
	"already has a penthouse": ["penthouse", "tick"],
	"pick a rival": ["rival", "=?"],
	"stand on a street you have completed": ["walk", ">", "street3", "flag"],
	"only at your own vault": ["walk", ">", "vault"],
	"needs a rival building": ["walk", ">", "rival", "door"],
	"bank your deed first": ["deed", ">", "vault"],
	"needs a complete rival street": ["rival", "street3", "flag"],
	"a Big Job is already running": ["big_job", "hourglass"],
	"pick one of your buildings": ["=?", "deed"],
	"HINT_NO_BUILDING": ["!deed", "!swap_meet"],
	"already has a fitting": ["door", "tick"],
	"nothing of yours is stolen": ["!deed", "back"],
	"nobody close enough": ["walk", ">", "rival"],
	"already active": ["tick"],
	"nothing to swap out": ["!payday"],
	"you have no building": ["!flag"],
	"they have no building": ["rival", "!flag"],
	"you carry no cash": ["!bag"],
	"stuck in glue": ["!glue_trap", "!run"],
	"not while carrying a deed": ["!deed", "!run"],
	"already at your vault": ["vault", "tick"],
	"no loose cash near": ["!coin"],
	"that street is complete": ["!street3"],
	"no rent in sudden death": ["!coin", "!hourglass"],
	"not enough cash": ["!coin", "~TOAST_CASH"],
	"cannot reach them": ["!rival"],
	"out of range": ["!aim", "~TOAST_FAR"],
	"too far": ["!aim", "~TOAST_FAR"],
	"cannot land there": ["!run"],
	"no zip line here": ["!zip"],
	"nothing to take": ["!crate"],
	"hand is full": ["payday", "=7/7"],
	"cooling down": ["tackle", "hourglass"],
	"too late": ["!hourglass"],
}
const AWARDS: Dictionary = {"AWARD_SAFECRACKER": "dial", "AWARD_TACKLER": "tackle",
		"AWARD_LANDLORD": "toll_booth", "AWARD_BANKER": "vault", "AWARD_DEVELOPER": "deed",
		"AWARD_HUSTLER": "payday", "AWARD_TOUGH": "stars", "AWARD_GOOD_SPORT": "friends"}

## True while a gamepad was the last thing touched, so glyphs match it.
static var pad: bool = false


static func watch(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion
			and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


## The name of the button that does an action, or "" when it is the mouse.
static func glyph(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if pad and event is InputEventJoypadButton:
			return PAD_NAMES.get((event as InputEventJoypadButton).button_index, "?")
		if pad and event is InputEventJoypadMotion:
			var axis: int = (event as InputEventJoypadMotion).axis
			return "LT" if axis == JOY_AXIS_TRIGGER_LEFT else ("RT" if axis == JOY_AXIS_TRIGGER_RIGHT else "L")
		if not pad and event is InputEventKey:
			var code: int = (event as InputEventKey).physical_keycode
			return "Esc" if code == KEY_ESCAPE else OS.get_keycode_string(code)
	return ""


## The picture sentence for a card: where to use it, then what it does.
static func card_tokens(id: String) -> Array:
	if not CARDS.has(id):
		return [id]
	var entry: Array = CARDS[id]
	return (USE[entry[0]] as Array) + [">"] + (entry[1] as Array)


## What a character's perk does, with the number from its data.
static func perk_tokens(character: Dictionary) -> Array:
	var value: float = float(character["perk"]["value"])
	match str(character["perk"]["effect"]):
		"speed_bonus_when_empty":
			return ["!bag", ">", "bolt", "=+%d%%" % roundi(value * 100.0)]
		"knockdown_s":
			return ["stars", ">", "jump", "=%.1fs" % value]
		"tackle_cash_drop_frac":
			return ["tackle", ">", "bag", "=%d%%" % roundi(value * 100.0)]
		"cash_card_bonus_k":
			return ["payday", ">", "vault", "=+%dK" % int(value)]
	return []


## Lays the tokens out in a row. A token is an icon name, "!icon" (not this), ">" (then),
## "=text", "~STRING_KEY", "@action" (key), "&action" (hold key), "#label" (key) or a texture.
static func strip(parent: Node, tokens: Array, side: float, on_dark: bool = false) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", int(side * 0.12))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	for token: Variant in tokens:
		if token is Texture2D:
			_centred(Art.rect(row, token as Texture2D, side))
			continue
		var text: String = token
		var rest: String = text.substr(1)
		match text.left(1):
			">":
				_centred(Art.rect(row, Art.icon("arrow"), side * 0.55))
			"=":
				_word(row, rest, side, on_dark)
			"~":
				_word(row, TranslationServer.translate(rest), side * 0.85, on_dark)
			"@", "&":
				var label: String = glyph(StringName(rest))
				if label.is_empty():
					_centred(Art.rect(row, Art.icon("mouse_right" if rest == "aim" else "mouse"), side))
				else:
					key_cap(row, label, side, text.left(1) == "&")
			"#":
				key_cap(row, rest, side, false)
			"!":
				var picture: TextureRect = Art.rect(row, Art.icon(rest), side)
				_centred(picture)
				var badge: TextureRect = Art.rect(picture, Art.icon("no"), side * 0.55)
				badge.position = Vector2.ONE * side * 0.5
				badge.size = Vector2.ONE * side * 0.55
			_:
				_centred(Art.rect(row, Art.icon(text), side))
	return row


## A keyboard key or gamepad button. With hold, a ring winds round it: keep it down.
static func key_cap(parent: Node, label: String, side: float, hold: bool) -> Control:
	var node: Control = Control.new()
	var font: Font = Style.heavy_font()
	var points: int = int(side * (0.42 if hold else 0.56))
	var wide: float = maxf(side * (0.6 if hold else 0.84),
			font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + side * 0.28)
	var area: Vector2 = Vector2(wide + side * 0.46 if hold else wide, side)
	node.custom_minimum_size = area
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(node)
	node.draw.connect(func() -> void:
		var centre: Vector2 = node.size * 0.5
		if hold:
			var radius: float = minf(node.size.x, node.size.y) * 0.5
			var reach: Vector2 = Vector2(node.size.x * 0.5 / radius, 1.0)
			node.draw_set_transform(centre, 0.0, reach)
			node.draw_arc(Vector2.ZERO, radius - 3.0, -PI * 0.5, PI * 1.25, 40, Tokens.INK, 9.0, true)
			node.draw_arc(Vector2.ZERO, radius - 3.0, -PI * 0.5, PI * 1.25, 40, Tokens.LOOT_GOLD, 4.0, true)
			var tip: Vector2 = Vector2.from_angle(PI * 1.25) * (radius - 3.0)
			var way: Vector2 = Vector2.from_angle(PI * 1.75)
			node.draw_colored_polygon(PackedVector2Array([tip + way * 11.0,
					tip + way.orthogonal() * 8.0, tip - way.orthogonal() * 8.0]), Tokens.INK)
			node.draw_set_transform(Vector2.ZERO)
		var tall: float = side * (0.6 if hold else 0.84)
		var cap: Rect2 = Rect2(centre - Vector2(wide, tall) * 0.5, Vector2(wide, tall))
		node.draw_style_box(Style.box(Tokens.INK, 0.0, int(side * 0.18), 4.0, 3), cap)
		node.draw_string(font, Vector2(cap.position.x, centre.y + points * 0.36), label,
				HORIZONTAL_ALIGNMENT_CENTER, wide, points, Tokens.PAPER))
	return node


## Puts an icon beside a button's word.
static func on_button(button: Button, id: String, side: int = 52) -> Button:
	button.icon = Art.icon(id)
	button.expand_icon = false
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_theme_constant_override(&"icon_max_width", side)
	button.add_theme_constant_override(&"h_separation", 14)
	return button


static func _centred(node: Control) -> void:
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER


static func _word(parent: Node, text: String, side: float, on_dark: bool) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override(&"font", Style.heavy_font())
	label.add_theme_font_size_override(&"font_size", maxi(int(side * 0.62), 26))
	label.add_theme_color_override(&"font_color", Tokens.PAPER if on_dark else Tokens.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(label)
