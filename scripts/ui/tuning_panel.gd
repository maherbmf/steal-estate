# F1 panel (task 0.4): live sliders for movement and camera numbers, saved to the rules file.
# Debug builds only. Local; the host's rules will win once the game is networked.
extends CanvasLayer

## Rule key, label key, minimum, maximum, step.
const SLIDERS: Array = [
	["move.run_mps", "TUNE_RUN", 3.0, 10.0, 0.1],
	["move.sprint_mps", "TUNE_SPRINT", 4.0, 14.0, 0.1],
	["move.accel_s", "TUNE_ACCEL", 0.02, 0.6, 0.01],
	["move.stop_s", "TUNE_STOP", 0.02, 0.6, 0.01],
	["move.jump_m", "TUNE_JUMP", 0.5, 3.0, 0.05],
	["move.gravity_mps2", "TUNE_GRAVITY", 10.0, 50.0, 1.0],
	["move.air_control", "TUNE_AIR", 0.0, 1.0, 0.05],
	["move.mantle_m", "TUNE_MANTLE", 0.5, 2.5, 0.05],
	["move.stamina_s", "TUNE_STAMINA", 1.0, 15.0, 0.5],
	["camera.distance_m", "TUNE_CAM_DIST", 2.0, 9.0, 0.1],
	["camera.shoulder_m", "TUNE_CAM_SHOULDER", -1.5, 1.5, 0.05],
	["camera.height_m", "TUNE_CAM_HEIGHT", 0.8, 3.0, 0.05],
	["move.camera_fov", "TUNE_FOV", 55.0, 100.0, 1.0],
	["camera.mouse_deg_per_px", "TUNE_MOUSE", 0.02, 0.4, 0.005],
	["camera.stick_deg_per_s", "TUNE_STICK", 60.0, 360.0, 5.0],
]
const WIDTH_PX: float = 700.0
const FONT_SIZE: int = 26

@export var panel: PanelContainer

var _sliders: Dictionary = {}
var _values: Dictionary = {}
var _status: Label


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	_build()
	panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_tuning"):
		panel.visible = not panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if panel.visible else Input.MOUSE_MODE_CAPTURED


func _build() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH_PX
	panel.add_child(column)
	_label(column, tr("TUNE_TITLE"))
	for entry: Array in SLIDERS:
		var key: String = entry[0]
		var row: HBoxContainer = HBoxContainer.new()
		column.add_child(row)
		_label(row, tr(entry[1])).custom_minimum_size.x = 380.0
		var slider: HSlider = HSlider.new()
		slider.min_value = entry[2]
		slider.step = entry[4]
		slider.max_value = entry[3]
		slider.focus_mode = Control.FOCUS_NONE # so movement keys never nudge a slider
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(slider)
		_values[key] = _label(row, "")
		(_values[key] as Label).custom_minimum_size.x = 80.0
		_sliders[key] = slider
		slider.value_changed.connect(_on_slider.bind(key))
	var buttons: HBoxContainer = HBoxContainer.new()
	column.add_child(buttons)
	_button(buttons, tr("TUNE_SAVE"), _save)
	_button(buttons, tr("TUNE_RESET"), _reset)
	_button(buttons, tr("TUNE_COPY"), _copy)
	_status = _label(column, "")
	_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_refresh()


func _label(parent: Node, text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	button.pressed.connect(action)
	parent.add_child(button)


func _refresh() -> void:
	for key: String in _sliders:
		(_sliders[key] as HSlider).set_value_no_signal(Rules.f(key))
		(_values[key] as Label).text = str(snappedf(Rules.f(key), 0.001))


func _on_slider(value: float, key: String) -> void:
	Rules.set_value(key, value)
	(_values[key] as Label).text = str(snappedf(value, 0.001))


func _save() -> void:
	var path: String = Rules.save()
	_status.text = tr("TUNE_SAVE_FAILED") if path.is_empty() \
			else tr("TUNE_SAVED") % ProjectSettings.globalize_path(path)


## Back to the values on disk.
func _reset() -> void:
	Rules.reload()
	_refresh()
	_status.text = ""


func _copy() -> void:
	DisplayServer.clipboard_set(Rules.as_text())
	_status.text = tr("TUNE_COPIED")
