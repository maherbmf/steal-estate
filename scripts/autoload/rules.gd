# Every gameplay number, loaded from data/rules.json. Other scripts read through the getters.
# Each machine loads its own copy; from multiplayer on, the host's copy is authoritative.
extends Node

signal changed

const PATH: String = "res://data/rules.json"
## Tuning saved from an exported build lands here, because res:// is read-only there.
const USER_PATH: String = "user://rules_tuned.json"

var _data: Dictionary = {}


func _enter_tree() -> void:
	reload()


func reload() -> void:
	_data = RulesFile.read(PATH)
	if not OS.has_feature("editor") and OS.is_debug_build() and FileAccess.file_exists(USER_PATH):
		_data.merge(RulesFile.read(USER_PATH), true)
	changed.emit()


func value(key: StringName) -> Variant:
	var node: Variant = _data
	for part: String in String(key).split("."):
		if not (node is Dictionary) or not (node as Dictionary).has(part):
			push_error("Unknown rule: " + String(key))
			return null
		node = (node as Dictionary)[part]
	return node


func f(key: StringName) -> float:
	var found: Variant = value(key)
	return float(found) if found != null else 0.0


func i(key: StringName) -> int:
	return roundi(f(key))


func b(key: StringName) -> bool:
	var found: Variant = value(key)
	return bool(found) if found != null else false


## Changes a number in memory (tuning panel and tests). Call save() to keep it.
func set_value(key: StringName, new_value: Variant) -> void:
	var parts: PackedStringArray = String(key).split(".")
	var node: Dictionary = _data
	for index: int in parts.size() - 1:
		node = node[parts[index]]
	node[parts[parts.size() - 1]] = new_value
	changed.emit()


func as_text() -> String:
	return RulesFile.format(_data)


## Returns the path written, or "" if it could not be written.
func save() -> String:
	var path: String = PATH if OS.has_feature("editor") else USER_PATH
	return path if RulesFile.write(path, _data) else ""
