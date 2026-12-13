# Settings as picture tiles: sound, look, screen and motion, plus "Copy log" for bug reports.
# Every change is stored and applied at once. Local only.
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const TILE: Vector2 = Vector2(790, 118)
const KNOB: int = 52

signal closed

var _grid: GridContainer
var _copy: Button


func _ready() -> void:
	var column: VBoxContainer = UiKit.centered(self, 9)
	column.add_theme_constant_override(&"separation", 22)
	UiKit.dim(column)
	var heading: HBoxContainer = Picto.strip(column, ["gear"], 104.0)
	heading.tooltip_text = tr("MENU_SETTINGS")
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 18)
	_grid.add_theme_constant_override(&"v_separation", 18)
	column.add_child(_grid)

	var first: HSlider = _slider("speaker", "SET_VOLUME", "audio", "volume", Vector3(0.0, 1.0, 0.05),
			Settings.DEFAULT_VOLUME, true)
	_toggle("fullscreen", "SET_FULLSCREEN", "video", "fullscreen",
			DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	_slider("bell", "SET_MUSIC", "audio", "music", Vector3(0.0, 1.0, 0.05), Feedback.DEFAULT_MUSIC, true)
	_slider("mouse", "SET_MOUSE", "controls", "mouse_sensitivity", Vector3(0.3, 2.5, 0.1), 1.0, false)
	_toggle("vsync", "SET_VSYNC", "video", "vsync",
			DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)
	_slider("gamepad", "SET_STICK", "controls", "stick_sensitivity", Vector3(0.3, 2.5, 0.1), 1.0, false)
	_quality()
	_toggle("invert", "SET_INVERT", "controls", "invert_y", false)
	_toggle("motion", "SET_MOTION", "accessibility", "reduced_motion", false)

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override(&"separation", 28)
	column.add_child(bottom)
	_copy = UiKit.button(bottom, tr("SET_COPY"), _copy_log, UiKit.SMALL)
	UiKit.Style.paint_button(Picto.on_button(_copy, "copy"), Tokens.SKY)
	_copy.custom_minimum_size.x = 300
	var back: Button = UiKit.button(bottom, tr("MENU_BACK"), close, UiKit.SMALL)
	Picto.on_button(back, "back")
	back.custom_minimum_size.x = 300
	first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	Picto.watch(event)
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


## A picture and a word; the control goes on the right of the returned row.
func _tile(icon: String, key: String) -> HBoxContainer:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.box(Color.WHITE, 14.0, 20, 6.0, 4))
	holder.custom_minimum_size = TILE
	_grid.add_child(holder)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	holder.add_child(row)
	Art.rect(row, Art.icon(icon), 84.0)
	var word: Label = UiKit.label(row, tr(key), UiKit.SMALL, Tokens.INK)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


## span is lowest, highest and step.
func _slider(icon: String, key: String, section: String, name_in: String, span: Vector3,
		fallback: float, percent: bool) -> HSlider:
	var row: HBoxContainer = _tile(icon, key)
	var holder: PanelContainer = row.get_parent() as PanelContainer
	var slider: HSlider = HSlider.new()
	slider.min_value = span.x
	slider.max_value = span.y
	slider.step = span.z
	slider.value = float(Settings.get_value(section, name_in, fallback))
	slider.custom_minimum_size = Vector2(300, 64)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track: StyleBoxFlat = Style.box(Tokens.GREY_BLOCK, 0.0, 10, 0.0, 4)
	track.content_margin_top = 11.0
	track.content_margin_bottom = 11.0
	var filled: StyleBoxFlat = track.duplicate() as StyleBoxFlat
	filled.bg_color = Tokens.CASH_MINT
	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", filled)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", filled)
	var image: Image = Art.icon("coin").get_image()
	image.resize(KNOB, KNOB, Image.INTERPOLATE_LANCZOS)
	var knob: ImageTexture = ImageTexture.create_from_image(image)
	image.resize(KNOB + 12, KNOB + 12, Image.INTERPOLATE_LANCZOS)
	slider.add_theme_icon_override(&"grabber", knob)
	slider.add_theme_icon_override(&"grabber_highlight", ImageTexture.create_from_image(image))
	row.add_child(slider)
	var shown: Label = UiKit.label(row, "", UiKit.SMALL, Tokens.INK)
	shown.custom_minimum_size.x = 100
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show_value: Callable = func(value: float) -> void:
		shown.text = "%d%%" % roundi(value * 100.0) if percent else "x%.1f" % value
	show_value.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		show_value.call(value)
		Settings.set_value(section, name_in, value))
	# The same thick red ring the buttons get, round the whole tile.
	var plain: StyleBox = holder.get_theme_stylebox(&"panel")
	var ringed: StyleBoxFlat = plain.duplicate() as StyleBoxFlat
	ringed.border_color = Tokens.ALARM_RED
	ringed.set_border_width_all(8)
	slider.focus_entered.connect(holder.add_theme_stylebox_override.bind(&"panel", ringed))
	slider.focus_exited.connect(holder.add_theme_stylebox_override.bind(&"panel", plain))
	return slider


func _toggle(icon: String, key: String, section: String, name_in: String, fallback: bool) -> void:
	var button: Button = _switch(_tile(icon, key))
	var paint: Callable = func(on: bool) -> void:
		button.text = tr("SET_ON" if on else "SET_OFF")
		UiKit.Style.paint_button(Picto.on_button(button, "tick" if on else "no", 44),
				Tokens.CASH_MINT if on else Tokens.GREY_BLOCK)
	paint.call(bool(Settings.get_value(section, name_in, fallback)))
	button.pressed.connect(func() -> void:
		var on: bool = not bool(Settings.get_value(section, name_in, fallback))
		Settings.set_value(section, name_in, on)
		paint.call(on))


func _quality() -> void:
	var button: Button = _switch(_tile("star", "SET_QUALITY"))
	var paint: Callable = func(value: String) -> void:
		var high: bool = value != "low"
		button.text = tr("SET_HIGH" if high else "SET_LOW")
		UiKit.Style.paint_button(Picto.on_button(button, "star" if high else "bolt", 44),
				Tokens.LOOT_GOLD if high else Tokens.SKY)
	paint.call(str(Settings.get_value("video", "quality", "high")))
	button.pressed.connect(func() -> void:
		var value: String = "high" if str(Settings.get_value("video", "quality", "high")) == "low" else "low"
		Settings.set_value("video", "quality", value)
		paint.call(value))


func _switch(row: HBoxContainer) -> Button:
	var button: Button = UiKit.button(row, "", func() -> void: pass, UiKit.SMALL)
	button.custom_minimum_size.x = 220
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


func _copy_log() -> void:
	DisplayServer.clipboard_set(Log.recent())
	_copy.text = tr("SET_COPIED")
	Picto.on_button(_copy, "tick")
	get_tree().create_timer(2.0).timeout.connect(_reset_copy)


func _reset_copy() -> void:
	_copy.text = tr("SET_COPY")
	Picto.on_button(_copy, "copy")
