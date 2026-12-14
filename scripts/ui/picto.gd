# Keys and pictures in a line of text: "[E] steal", "donut donut donut = pays double".
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const PAD_NAMES: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X",
		JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3"}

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


## A picture that always faces the camera, in the 3D world.
static func sprite(parent: Node3D, id: String, metres: float) -> Sprite3D:
	var made: Sprite3D = Sprite3D.new()
	made.texture = Art.icon(id, Tokens.PAPER)
	made.pixel_size = metres / maxf(made.texture.get_width(), 1.0)
	made.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(made)
	return made


## Lays the tokens out in a row. A token is an icon name, ">" (then), "=text", "~STRING_KEY",
## "@action" (its key), "&action" (its key, held down), "#label" (a key) or a texture.
static func strip(parent: Node, tokens: Array, side: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", int(side * 0.28))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	for token: Variant in tokens:
		if token is Texture2D:
			Art.rect(row, token as Texture2D, side)
			continue
		var text: String = token
		var rest: String = text.substr(1)
		match text.left(1):
			">":
				Art.rect(row, Art.icon("arrow", Tokens.INK_SOFT), side * 0.7)
			"=":
				UiKit.label(row, rest, maxi(int(side * 0.72), UiKit.SMALL))
			"~":
				UiKit.label(row, TranslationServer.translate(rest), maxi(int(side * 0.72), UiKit.SMALL))
			"@", "&":
				var label: String = glyph(StringName(rest))
				if label.is_empty():
					Art.rect(row, Art.icon("mouse_right" if rest == "aim" else "mouse"), side * 1.1)
				else:
					key_cap(row, label, side, text.left(1) == "&")
			"#":
				key_cap(row, rest, side, false)
			_:
				Art.rect(row, Art.icon(text), side)
	return row


## A key as a box on a form. One to hold down has a thick bottom edge.
static func key_cap(parent: Node, label: String, side: float, hold: bool) -> Label:
	var node: Label = UiKit.typed(parent, label, maxi(int(side * 0.66), 24))
	var look: StyleBoxFlat = Style.frame(3, Tokens.INK, 0.0)
	look.content_margin_left = side * 0.2
	look.content_margin_right = side * 0.2
	if hold:
		look.border_width_bottom = 9
	node.add_theme_stylebox_override(&"normal", look)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.custom_minimum_size.x = side
	return node


## The same key drawn by hand on a control, centred on a point.
static func draw_key(on: Control, at: Vector2, label: String, points: int, color: Color = Tokens.INK) -> void:
	var font: Font = Style.type_font()
	var wide: float = maxf(points * 1.35, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + points * 0.6)
	var area: Rect2 = Rect2(at - Vector2(wide, points * 1.35) * 0.5, Vector2(wide, points * 1.35))
	on.draw_rect(area, color, false, 3.0)
	on.draw_string(font, Vector2(area.position.x, at.y + points * 0.34), label, HORIZONTAL_ALIGNMENT_CENTER, wide, points, color)
