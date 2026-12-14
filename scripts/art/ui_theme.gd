# The look of every screen: property paperwork. Cream sheets with square corners and a soft shadow,
# navy ink, one red for what matters now, a serif for words, a typewriter for figures, and the
# quiet motion that goes with them. Local only.
extends RefCounted

const FAST_S: float = 0.14
const BASE_S: float = 0.24
const SLOW_S: float = 0.4

static var _theme: Theme
static var _fonts: Dictionary = {}


static func reduced_motion() -> bool:
	return bool(Settings.get_value("accessibility", "reduced_motion", false))


# --- type ---

## Words: headings, buttons.
static func heavy_font() -> Font:
	return _system("heavy", ["Georgia", "Noto Serif", "DejaVu Serif", "Times New Roman", "serif"], 700)


## Sentences.
static func body_font() -> Font:
	return _system("body", ["Georgia", "Noto Serif", "DejaVu Serif", "Times New Roman", "serif"], 400)


## Figures, keys, the clock: typed, so columns line up.
static func type_font() -> Font:
	return _system("type", ["Courier New", "Liberation Mono", "DejaVu Sans Mono", "monospace"], 700)


## A signature.
static func hand_font() -> Font:
	return _system("hand", ["Segoe Script", "Ink Free", "Comic Neue", "cursive"], 700)


## Rubber stamps, and painted and neon words in the town.
static func sign_font() -> Font:
	return _system("sign", ["Impact", "Bahnschrift", "Arial Black", "sans-serif"], 700)


static func _system(key: String, names: Array, weight: int) -> Font:
	if not _fonts.has(key):
		var font: SystemFont = SystemFont.new()
		font.font_names = PackedStringArray(names)
		font.font_weight = weight
		font.generate_mipmaps = true
		_fonts[key] = font
	return _fonts[key]


# --- sheets ---

## Ink on paper colours, paper on dark ones.
static func text_on(color: Color) -> Color:
	return Tokens.INK if color.get_luminance() > 0.35 else Tokens.PAPER


## A sheet of paper lying on the picture.
static func sheet(pad: float = 24.0, color: Color = Tokens.PAPER, lift: float = 1.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	style.set_content_margin_all(pad)
	if lift > 0.0:
		style.shadow_color = Color(Tokens.NIGHT, 0.5)
		style.shadow_size = int(16.0 * lift)
		style.shadow_offset = Vector2(0, 6.0 * lift)
	return style


## A row in a form: nothing but a thin rule under it.
static func ruled(pad: float = 10.0, color: Color = Color(Tokens.INK, 0.28)) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.border_width_bottom = 2
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	return style


## A box on a form, to be filled in.
static func frame(width: int = 2, color: Color = Tokens.INK, pad: float = 10.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(width)
	style.set_content_margin_all(pad)
	return style


# --- buttons ---

## A line of text that is underlined in red when chosen. The normal button of a page.
static func line_button(button: Button, size: int) -> void:
	var empty: StyleBoxFlat = _line_box(Color(Tokens.ALARM_RED, 0.0))
	var chosen: StyleBoxFlat = _line_box(Tokens.ALARM_RED)
	for state: StringName in [&"normal", &"disabled"]:
		button.add_theme_stylebox_override(state, empty)
	for state: StringName in [&"hover", &"pressed", &"focus", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, chosen)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override(&"font", heavy_font())
	button.add_theme_font_size_override(&"font_size", size)
	_ink(button, Tokens.INK)
	button.add_theme_color_override(&"font_pressed_color", Tokens.ALARM_RED)


static func _line_box(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.border_width_bottom = 5
	style.content_margin_top = 4.0
	style.content_margin_bottom = 6.0
	return style


## Boxed buttons: "main" is inked in, "plain" is an outline, "danger" is an outline in red and
## "chosen" is the plain one ticked.
static func box_button(button: Button, kind: String = "plain") -> void:
	var ink: Color = Tokens.ALARM_RED if kind == "danger" else Tokens.INK
	var filled: bool = kind == "main" or kind == "chosen"
	button.add_theme_stylebox_override(&"normal", _button_box(ink if filled else Color(ink, 0.0), ink))
	button.add_theme_stylebox_override(&"hover", _button_box(Tokens.ALARM_RED if filled else Color(ink, 0.12), Tokens.ALARM_RED if filled else ink))
	button.add_theme_stylebox_override(&"pressed", _button_box(Tokens.ALARM_RED, Tokens.ALARM_RED))
	button.add_theme_stylebox_override(&"disabled", _button_box(Color(ink, 0.0), Color(ink, 0.25)))
	button.add_theme_stylebox_override(&"focus", focus_box())
	button.add_theme_font_override(&"font", heavy_font())
	_ink(button, Tokens.PAPER if filled else ink)
	button.add_theme_color_override(&"font_pressed_color", Tokens.PAPER)
	button.add_theme_color_override(&"font_disabled_color", Color(ink, 0.45))


static func _ink(button: Button, color: Color) -> void:
	for name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_hover_pressed_color",
			&"font_pressed_color"]:
		button.add_theme_color_override(name, color)


static func _button_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(3)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 11.0
	return style


## The red frame that shows where the gamepad or keyboard is.
static func focus_box() -> StyleBoxFlat:
	var style: StyleBoxFlat = frame(5, Tokens.ALARM_RED, 0.0)
	style.set_expand_margin_all(8.0)
	return style


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = body_font()
	_theme.default_font_size = 30
	_theme.set_stylebox(&"panel", &"PanelContainer", sheet(40.0))
	_theme.set_color(&"font_color", &"Label", Tokens.INK)
	var sample: Button = Button.new()
	box_button(sample, "plain")
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		_theme.set_stylebox(state, &"Button", sample.get_theme_stylebox(state))
	for name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_hover_pressed_color",
			&"font_pressed_color", &"font_disabled_color"]:
		_theme.set_color(name, &"Button", sample.get_theme_color(name))
	sample.free()
	_theme.set_font(&"font", &"Button", heavy_font())
	# Fill in on the dotted line.
	_theme.set_stylebox(&"normal", &"LineEdit", ruled(6.0, Tokens.INK))
	_theme.set_stylebox(&"focus", &"LineEdit", ruled(6.0, Tokens.ALARM_RED))
	_theme.set_font(&"font", &"LineEdit", type_font())
	_theme.set_color(&"font_color", &"LineEdit", Tokens.INK)
	_theme.set_color(&"font_placeholder_color", &"LineEdit", Tokens.INK_SOFT)
	_theme.set_color(&"caret_color", &"LineEdit", Tokens.ALARM_RED)
	_theme.set_stylebox(&"background", &"ProgressBar", frame(2, Color(Tokens.INK, 0.4), 0.0))
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Tokens.INK
	_theme.set_stylebox(&"fill", &"ProgressBar", fill)
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(Tokens.INK, 0.12)
	track.set_content_margin_all(5.0)
	_theme.set_stylebox(&"scroll", &"VScrollBar", track)
	for name: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		_theme.set_stylebox(name, &"VScrollBar", fill)
	# An ink line with a square knob.
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.bg_color = Color(Tokens.INK, 0.25)
	line.content_margin_top = 3.0
	line.content_margin_bottom = 3.0
	var done: StyleBoxFlat = line.duplicate() as StyleBoxFlat
	done.bg_color = Tokens.INK
	_theme.set_stylebox(&"slider", &"HSlider", line)
	_theme.set_stylebox(&"grabber_area", &"HSlider", done)
	_theme.set_stylebox(&"grabber_area_highlight", &"HSlider", done)
	_theme.set_icon(&"grabber", &"HSlider", _block(Tokens.INK))
	_theme.set_icon(&"grabber_highlight", &"HSlider", _block(Tokens.ALARM_RED))
	var note: StyleBoxFlat = sheet(12.0)
	_theme.set_stylebox(&"panel", &"TooltipPanel", note)
	_theme.set_color(&"font_color", &"TooltipLabel", Tokens.INK)
	_theme.set_font_size(&"font_size", &"TooltipLabel", 27)
	return _theme


static func _block(color: Color) -> Texture2D:
	var image: Image = Image.create_empty(18, 38, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


# --- motion ---

## A sheet is put down on the table: it slides up a little and settles. Once it is in the tree.
static func pop(node: Control, from: float = 0.97) -> void:
	if reduced_motion():
		return
	node.modulate.a = 0.0
	var start: Callable = func() -> void:
		if not is_instance_valid(node) or not node.is_inside_tree():
			return
		node.pivot_offset = node.size * 0.5
		node.scale = Vector2.ONE * from
		var tween: Tween = node.create_tween().set_parallel()
		tween.tween_property(node, ^"scale", Vector2.ONE, BASE_S) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(node, ^"modulate:a", 1.0, FAST_S)
	start.call_deferred()


## A rubber stamp comes down: big, then flat, in one knock.
static func stamp(node: Control) -> void:
	if reduced_motion():
		return
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * 1.6
	node.modulate.a = 0.0
	var tween: Tween = node.create_tween().set_parallel()
	tween.tween_property(node, ^"scale", Vector2.ONE, FAST_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(node, ^"modulate:a", 1.0, FAST_S * 0.6)


## A number that has just changed.
static func nudge(node: Control) -> void:
	if reduced_motion():
		return
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * 1.18
	node.create_tween().tween_property(node, ^"scale", Vector2.ONE, BASE_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
