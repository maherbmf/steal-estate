# Settings as one form with four pages (sound, screen, controls, comfort), button remapping,
# and "Copy log" for bug reports.
# Every change is stored and applied at once. Local only.
extends Node

const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const Rebind := preload("res://scripts/ui/rebind_screen.gd")
const TABS: Array[String] = ["SET_TAB_SOUND", "SET_TAB_SCREEN", "SET_TAB_CONTROLS", "SET_TAB_ACCESS"]
const WIDE: float = 980.0
const ROW: float = 78.0

signal closed

var _list: VBoxContainer
var _pages: Array[VBoxContainer] = []
var _tabs: Array[Button] = []
var _rebinding: bool = false
var _copy: Button


func _ready() -> void:
	var column: VBoxContainer = UiKit.centered(self, 9)
	UiKit.dim(column)
	UiKit.heading(column, tr("MENU_SETTINGS"), 60)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 44)
	column.add_child(tabs)
	var holder: VBoxContainer = VBoxContainer.new()
	# The longest page sets the height, so the sheet does not jump between tabs.
	holder.custom_minimum_size = Vector2(WIDE, ROW * 5.0 + 12.0)
	column.add_child(holder)
	for index: int in TABS.size():
		_tabs.append(UiKit.line(tabs, tr(TABS[index]), _show_page.bind(index), UiKit.TEXT))

	_page(holder)
	_slider("SET_VOLUME", "audio", "volume", Vector3(0.0, 1.0, 0.05),
			Settings.DEFAULT_VOLUME, true)
	_slider("SET_MUSIC", "audio", "music", Vector3(0.0, 1.0, 0.05), Feedback.Band.DEFAULT_LEVEL, true)
	_slider("SET_SFX", "audio", "sfx", Vector3(0.0, 1.0, 0.05), 1.0, true)
	_slider("SET_UI", "audio", "ui", Vector3(0.0, 1.0, 0.05), 1.0, true)
	_slider("SET_VOICE", "audio", "voice", Vector3(0.0, 1.0, 0.05), 1.0, true)

	_page(holder)
	_toggle("SET_FULLSCREEN", "video", "fullscreen",
			DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	_toggle("SET_VSYNC", "video", "vsync",
			DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)
	_quality()

	_page(holder)
	_slider("SET_MOUSE", "controls", "mouse_sensitivity", Vector3(0.3, 2.5, 0.1), 1.0, false)
	_slider("SET_STICK", "controls", "stick_sensitivity", Vector3(0.3, 2.5, 0.1), 1.0, false)
	_toggle("SET_INVERT", "controls", "invert_y", false)
	_toggle("SET_HOLD_INTERACT", "accessibility", "toggle_interact", false)
	var remap: Button = _switch("SET_REMAP")
	remap.text = tr("SET_CHANGE")
	remap.pressed.connect(_open_rebind.bind(remap))

	_page(holder)
	_text_size()
	_slider("SET_SHAKE", "accessibility", "screen_shake", Vector3(0.0, 1.0, 0.1), 1.0, true)
	_slider("SET_FLASH", "accessibility", "flash", Vector3(0.0, 1.0, 0.1), 1.0, true)
	_toggle("SET_MOTION", "accessibility", "reduced_motion", false)
	_show_page(0)

	UiKit.gap(column, 4)
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 20)
	column.add_child(bottom)
	UiKit.button(bottom, tr("MENU_BACK"), close, "main")
	_copy = UiKit.button(bottom, tr("SET_COPY"), _copy_log)
	_tabs[0].grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	Picto.watch(event)
	if _rebinding:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


func _page(holder: VBoxContainer) -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 0)
	holder.add_child(_list)
	_pages.append(_list)


func _show_page(index: int) -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == index
		for state: StringName in [&"font_color", &"font_focus_color", &"font_hover_color"]:
			_tabs[i].add_theme_color_override(state, Tokens.ALARM_RED if i == index else Tokens.INK)


func _open_rebind(from: Button) -> void:
	var screen: Rebind = Rebind.new()
	_rebinding = true
	screen.closed.connect(func() -> void:
		_rebinding = false
		from.grab_focus())
	add_child(screen)


func _text_size() -> void:
	var button: Button = _switch("SET_TEXT_SIZE")
	var paint: Callable = func() -> void:
		button.text = "%d%%" % roundi(float(Settings.get_value("accessibility", "text_scale", 1.0)) * 100.0)
	paint.call()
	button.pressed.connect(func() -> void:
		var now: float = float(Settings.get_value("accessibility", "text_scale", 1.0))
		var index: int = 0
		for i: int in Settings.TEXT_SCALES.size():
			if absf(Settings.TEXT_SCALES[i] - now) < 0.01:
				index = i
		Settings.set_value("accessibility", "text_scale",
				Settings.TEXT_SCALES[(index + 1) % Settings.TEXT_SCALES.size()])
		paint.call())


## A word on a ruled line; the control goes at the right end.
func _line(key: String) -> HBoxContainer:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.ruled(6.0))
	holder.custom_minimum_size = Vector2(WIDE, ROW)
	_list.add_child(holder)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	holder.add_child(row)
	UiKit.label(row, tr(key), 32).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


## span is lowest, highest and step.
func _slider(key: String, section: String, name_in: String, span: Vector3, fallback: float, percent: bool) -> void:
	var row: HBoxContainer = _line(key)
	var slider: HSlider = HSlider.new()
	slider.min_value = span.x
	slider.max_value = span.y
	slider.step = span.z
	slider.value = float(Settings.get_value(section, name_in, fallback))
	slider.custom_minimum_size = Vector2(360, 56)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown: Label = UiKit.typed(row, "", 30)
	shown.custom_minimum_size.x = 110
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show_value: Callable = func(value: float) -> void:
		shown.text = "%d%%" % roundi(value * 100.0) if percent else "x%.1f" % value
	show_value.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		show_value.call(value)
		Settings.set_value(section, name_in, value))
	# The figure turns red while the slider has the gamepad.
	slider.focus_entered.connect(shown.add_theme_color_override.bind(&"font_color", Tokens.ALARM_RED))
	slider.focus_exited.connect(shown.add_theme_color_override.bind(&"font_color", Tokens.INK))


func _toggle(key: String, section: String, name_in: String, fallback: bool) -> void:
	var button: Button = _switch(key)
	var paint: Callable = func(on: bool) -> void:
		button.text = tr("SET_ON" if on else "SET_OFF")
		Style.box_button(button, "chosen" if on else "plain")
	paint.call(bool(Settings.get_value(section, name_in, fallback)))
	button.pressed.connect(func() -> void:
		var on: bool = not bool(Settings.get_value(section, name_in, fallback))
		Settings.set_value(section, name_in, on)
		paint.call(on))


func _quality() -> void:
	var button: Button = _switch("SET_QUALITY")
	var paint: Callable = func(value: String) -> void:
		button.text = tr("SET_" + value.to_upper())
	paint.call(Daylight.quality())
	button.pressed.connect(func() -> void:
		var value: String = {"high": "medium", "medium": "low", "low": "high"}[Daylight.quality()]
		Settings.set_value("video", "quality", value)
		paint.call(value))


func _switch(key: String) -> Button:
	var button: Button = UiKit.button(_line(key), "", func() -> void: pass)
	button.custom_minimum_size.x = 190
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


func _copy_log() -> void:
	DisplayServer.clipboard_set(Log.recent())
	_copy.text = tr("SET_COPIED")
	get_tree().create_timer(2.0).timeout.connect(_copy.set_text.bind(tr("SET_COPY")))
