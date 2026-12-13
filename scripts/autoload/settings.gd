# User settings saved to user://settings.cfg (key rebinding arrives in Phase 4).
# Local to each machine.
extends Node

## Sent after a value is stored, so whoever uses it can apply it at once.
signal changed(section: String, key: String)

const PATH: String = "user://settings.cfg"
const DEFAULT_VOLUME: float = 0.8

var _config: ConfigFile = ConfigFile.new()


func _enter_tree() -> void:
	_config.load(PATH) # A missing file on first launch is fine.


func _ready() -> void:
	_apply("audio", "volume")
	_apply("video", "fullscreen")
	_apply("video", "vsync")


func get_value(section: String, key: String, fallback: Variant) -> Variant:
	return _config.get_value(section, key, fallback)


func set_value(section: String, key: String, new_value: Variant) -> void:
	_config.set_value(section, key, new_value)
	_config.save(PATH)
	_apply(section, key)
	changed.emit(section, key)


## The settings that belong to the machine itself. A window setting never chosen is left alone.
func _apply(section: String, key: String) -> void:
	if section == "audio" and key == "volume":
		var volume: float = clampf(float(get_value(section, key, DEFAULT_VOLUME)), 0.0, 1.0)
		AudioServer.set_bus_volume_db(0, linear_to_db(volume))
		AudioServer.set_bus_mute(0, volume <= 0.0)
	elif section == "video" and DisplayServer.get_name() != "headless" \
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
