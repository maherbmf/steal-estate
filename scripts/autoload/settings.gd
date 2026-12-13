# User settings saved to user://settings.cfg (key rebinding arrives in Phase 4).
# Local to each machine.
extends Node

const PATH: String = "user://settings.cfg"

var _config: ConfigFile = ConfigFile.new()


func _enter_tree() -> void:
	_config.load(PATH) # A missing file on first launch is fine.


func get_value(section: String, key: String, fallback: Variant) -> Variant:
	return _config.get_value(section, key, fallback)


func set_value(section: String, key: String, new_value: Variant) -> void:
	_config.set_value(section, key, new_value)
	_config.save(PATH)
