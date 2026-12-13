# The look of every screen: chunky rounded panels, thick ink outlines, hard offset shadows,
# heavy type from the built-in font, and the springy motion that goes with them. Local only.
extends RefCounted

const FAST_S: float = 0.18
const BASE_S: float = 0.28
const SLOW_S: float = 0.45
const OUTLINE: int = 5
const RADIUS: int = 18
const DROP: float = 8.0
const HOVER_SCALE: float = 1.05

static var _theme: Theme
static var _fonts: Dictionary = {}


static func reduced_motion() -> bool:
	return bool(Settings.get_value("accessibility", "reduced_motion", false))


static func body_font() -> Font:
	return _font("body", 0.35, 0)


static func heavy_font() -> Font:
	return _font("heavy", 1.1, 1)


## Ink on light colours, paper on dark ones.
static func text_on(color: Color) -> Color:
	return Tokens.INK if color.get_luminance() > 0.45 else Tokens.PAPER


static func box(color: Color, pad: float = 16.0, radius: int = RADIUS, drop: float = DROP,
		outline: int = OUTLINE) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Tokens.INK
	style.set_border_width_all(outline)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(pad)
	if drop > 0.0:
		style.shadow_color = Color(Tokens.VAULT_NAVY, 0.75)
		style.shadow_size = 1
		style.shadow_offset = Vector2(0, drop)
	return style


## A button's look in one colour: pressing sinks it into its shadow.
static func paint_button(button: Control, color: Color) -> void:
	var text: Color = text_on(color)
	button.add_theme_stylebox_override(&"normal", _button_box(color, DROP, 0.0))
	button.add_theme_stylebox_override(&"hover", _button_box(color.lightened(0.18), DROP, 0.0))
	button.add_theme_stylebox_override(&"pressed", _button_box(color.darkened(0.12), 2.0, 4.0))
	for name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(name, text)


## The thick ring that shows where the gamepad or keyboard is.
static func focus_box(radius: int = RADIUS) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Tokens.ALARM_RED
	style.set_border_width_all(7)
	style.set_corner_radius_all(radius + 7)
	style.set_expand_margin_all(8.0)
	return style


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = body_font()
	_theme.default_font_size = 32
	_theme.set_stylebox(&"panel", &"PanelContainer", box(Tokens.PAPER, 28.0, 28, 12.0, 7))
	_theme.set_color(&"font_color", &"Label", Tokens.INK)
	_theme.set_font(&"font", &"Button", heavy_font())
	_theme.set_stylebox(&"normal", &"Button", _button_box(Tokens.LOOT_GOLD, DROP, 0.0))
	_theme.set_stylebox(&"hover", &"Button", _button_box(Tokens.LOOT_GOLD.lightened(0.2), DROP, 0.0))
	_theme.set_stylebox(&"pressed", &"Button", _button_box(Tokens.LOOT_GOLD.darkened(0.12), 2.0, 4.0))
	_theme.set_stylebox(&"disabled", &"Button", _button_box(Tokens.GREY_BLOCK, 3.0, 0.0))
	_theme.set_stylebox(&"focus", &"Button", focus_box())
	for name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		_theme.set_color(name, &"Button", Tokens.INK)
	_theme.set_color(&"font_disabled_color", &"Button", Color(Tokens.INK, 0.5))
	var field: StyleBoxFlat = box(Color.WHITE, 12.0, 14, 0.0, 4)
	_theme.set_stylebox(&"normal", &"LineEdit", field)
	_theme.set_stylebox(&"focus", &"LineEdit", focus_box(14))
	_theme.set_color(&"font_color", &"LineEdit", Tokens.INK)
	_theme.set_color(&"caret_color", &"LineEdit", Tokens.INK)
	_theme.set_stylebox(&"background", &"ProgressBar", box(Tokens.VAULT_NAVY, 0.0, 12, 0.0, 4))
	_theme.set_stylebox(&"fill", &"ProgressBar", box(Tokens.CASH_MINT, 0.0, 12, 0.0, 4))
	var grab: StyleBoxFlat = box(Tokens.INK, 6.0, 8, 0.0, 0)
	_theme.set_stylebox(&"scroll", &"VScrollBar", box(Color(Tokens.INK, 0.15), 6.0, 8, 0.0, 0))
	for name: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		_theme.set_stylebox(name, &"VScrollBar", grab)
	return _theme


## Hover and focus make a button swell, pressing squashes it.
static func juice(button: BaseButton) -> void:
	var swell: Callable = func(on: bool) -> void:
		if button.disabled:
			return
		_scale_to(button, HOVER_SCALE if on else 1.0)
	button.mouse_entered.connect(swell.bind(true))
	button.focus_entered.connect(swell.bind(true))
	button.mouse_exited.connect(func() -> void: swell.call(button.has_focus()))
	button.focus_exited.connect(swell.bind(false))
	button.button_down.connect(_scale_to.bind(button, 0.95))
	button.button_up.connect(func() -> void:
		_scale_to(button, HOVER_SCALE if button.has_focus() else 1.0))


## Springs a control in from slightly small. Call once it is in the tree.
static func pop(node: Control, from: float = 0.8) -> void:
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
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(node, ^"modulate:a", 1.0, FAST_S)
	start.call_deferred()


static func _scale_to(node: Control, to: float) -> void:
	if reduced_motion() or not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	node.create_tween().tween_property(node, ^"scale", Vector2.ONE * to, FAST_S) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _button_box(color: Color, drop: float, sink: float) -> StyleBoxFlat:
	var style: StyleBoxFlat = box(color, 12.0, 16, drop)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 10.0 + sink
	style.content_margin_bottom = 10.0 - sink
	return style


static func _font(key: String, weight: float, spacing: int) -> Font:
	if not _fonts.has(key):
		var font: FontVariation = FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = weight
		font.spacing_glyph = spacing
		_fonts[key] = font
	return _fonts[key]
