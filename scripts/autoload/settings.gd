# User settings saved to user://settings.cfg, including audio buses, key bindings and text size.
# Local to each machine.
extends Node

## Sent after a value is stored, so whoever uses it can apply it at once.
signal changed(section: String, key: String)

const PATH: String = "user://settings.cfg"
const DEFAULT_VOLUME: float = 0.8
const Bindings := preload("res://scripts/ui/bindings.gd")
## Buses the sounds are routed to. Each has a slider stored as audio/<name in lower case>,
## except Music, whose level scripts/audio/band.gd sets on its own player.
const BUSES: Array[StringName] = [&"Music", &"SFX", &"UI", &"Voice"]
const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.3]

var _config: ConfigFile = ConfigFile.new()
var _text_scale: float = 1.0


func _enter_tree() -> void:
	_config.load(PATH) # A missing file on first launch is fine.
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")


func _ready() -> void:
	Bindings.load_saved(_config)
	_text_scale = _read_text_scale()
	get_tree().node_added.connect(_on_node_added)
	_apply("audio", "volume")
	for bus: StringName in BUSES:
		if bus != &"Music":
			_apply("audio", String(bus).to_lower())
	_apply("video", "fullscreen")
	_apply("video", "vsync")


func get_value(section: String, key: String, fallback: Variant) -> Variant:
	return _config.get_value(section, key, fallback)


func set_value(section: String, key: String, new_value: Variant) -> void:
	_config.set_value(section, key, new_value)
	if not is_rehearsal():
		_config.save(PATH)
	_apply(section, key)
	changed.emit(section, key)


## Runs that take pictures or test must leave the player's own files alone.
static func is_rehearsal() -> bool:
	return OS.get_cmdline_user_args().has("--rehearsal")


func clear_section(section: String) -> void:
	if not _config.has_section(section):
		return
	_config.erase_section(section)
	_config.save(PATH)
	changed.emit(section, "")


## 0 to 1; how strongly the camera may shake. Nothing with reduced motion.
func shake_amount() -> float:
	if bool(get_value("accessibility", "reduced_motion", false)):
		return 0.0
	return clampf(float(get_value("accessibility", "screen_shake", 1.0)), 0.0, 1.0)


## 0 to 1; how bright flashes may be.
func flash_amount() -> float:
	return clampf(float(get_value("accessibility", "flash", 1.0)), 0.0, 1.0)


func _read_text_scale() -> float:
	return clampf(float(get_value("accessibility", "text_scale", 1.0)), 1.0, TEXT_SCALES[-1])


## Text is sized where it is built, so bigger text is applied to each control as it appears.
## Deferred, so a size set just after adding the control is the one that gets scaled.
func _on_node_added(node: Node) -> void:
	if _text_scale != 1.0 and (node is Label or node is Button or node is LineEdit):
		_scale_text.call_deferred(node.get_instance_id())


func _scale_text(id: int) -> void:
	var control: Control = instance_from_id(id) as Control
	if control == null or not control.is_inside_tree():
		return
	if not control.has_meta(&"text_size"):
		control.set_meta(&"text_size", control.get_theme_font_size(&"font_size"))
	control.add_theme_font_size_override(&"font_size",
			roundi(int(control.get_meta(&"text_size")) * _text_scale))


func _rescale_all() -> void:
	for node: Node in get_tree().root.find_children("*", "Control", true, false):
		if node is Label or node is Button or node is LineEdit:
			_scale_text(node.get_instance_id())


## The settings that belong to the machine itself. A window setting never chosen is left alone.
func _apply(section: String, key: String) -> void:
	if section == "audio" and key == "volume":
		var volume: float = clampf(float(get_value(section, key, DEFAULT_VOLUME)), 0.0, 1.0)
		AudioServer.set_bus_volume_db(0, linear_to_db(volume))
		AudioServer.set_bus_mute(0, volume <= 0.0)
	elif section == "audio" and key != "music":
		for bus: StringName in BUSES:
			if String(bus).to_lower() == key:
				var level: float = clampf(float(get_value(section, key, 1.0)), 0.0, 1.0)
				var index: int = AudioServer.get_bus_index(bus)
				AudioServer.set_bus_volume_db(index, linear_to_db(level))
				AudioServer.set_bus_mute(index, level <= 0.0)
	elif section == "accessibility" and key == "text_scale":
		_text_scale = _read_text_scale()
		_rescale_all()
	elif section == "video" and key in ["fullscreen", "vsync"] and DisplayServer.get_name() != "headless" \
			and _config.has_section_key(section, key):
		var on: bool = bool(get_value(section, key, false))
		if key == "fullscreen":
			var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
			var full: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
					or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
			if on != full:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on
						else DisplayServer.WINDOW_MODE_WINDOWED)
		elif key == "vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on
					else DisplayServer.VSYNC_DISABLED)
