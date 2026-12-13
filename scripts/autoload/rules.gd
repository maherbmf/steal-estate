# Every gameplay number, loaded from data/rules.json. Other scripts read through the getters.
# Each machine loads its own copy; from multiplayer on, the host's copy is authoritative.
extends Node

signal changed

const PATH: String = "res://data/rules.json"
## Tuning saved from an exported build lands here, because res:// is read-only there.
const USER_PATH: String = "user://rules_tuned.json"

const MODIFIER_DIR: String = "res://data/modifiers"

## The numbers as saved. A match modifier never touches these.
var _data: Dictionary = {}
## _data with the active modifier laid over it; only used while there is one.
var _live: Dictionary = {}
var _modifier: String = ""


func _enter_tree() -> void:
	reload()


func reload() -> void:
	_data = RulesFile.read(PATH)
	if not OS.has_feature("editor") and OS.is_debug_build() and FileAccess.file_exists(USER_PATH):
		_data.merge(RulesFile.read(USER_PATH), true)
	_rebuild()
	changed.emit()


func value(key: StringName) -> Variant:
	var node: Variant = _data if _modifier.is_empty() else _live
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
	_rebuild()
	changed.emit()


## Id of the match modifier in force, or "".
func modifier() -> String:
	return _modifier


## Every modifier id, in a fixed order so a seed always picks the same one.
func modifier_ids() -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(MODIFIER_DIR):
		if file.ends_with(".json"):
			found.append(file.get_basename())
	found.sort()
	return found


## The whole file of one modifier; empty for an unknown id.
func modifier_data(id: String) -> Dictionary:
	if not modifier_ids().has(id):
		return {}
	return RulesFile.read("%s/%s.json" % [MODIFIER_DIR, id])


## Lays a modifier's partial rules over the numbers, replacing any other. Unknown ids clear.
func apply_modifier(id: String) -> void:
	# Called every tick, so the usual case must not touch the disk.
	if id == _modifier:
		return
	var next: String = id if modifier_ids().has(id) else ""
	if next == _modifier:
		return
	_modifier = next
	_rebuild()
	changed.emit()


func clear_modifier() -> void:
	apply_modifier("")


func _rebuild() -> void:
	_live = {}
	if _modifier.is_empty():
		return
	_live = _data.duplicate(true)
	_overlay(_live, modifier_data(_modifier).get("rules", {}))


static func _overlay(base: Dictionary, over: Dictionary) -> void:
	for key: Variant in over:
		if not base.has(key):
			push_error("Modifier overrides an unknown rule: " + str(key))
		elif base[key] is Dictionary and over[key] is Dictionary:
			_overlay(base[key], over[key])
		else:
			base[key] = over[key]


func as_text() -> String:
	return RulesFile.format(_data)


## Returns the path written, or "" if it could not be written.
func save() -> String:
	var path: String = PATH if OS.has_feature("editor") else USER_PATH
	return path if RulesFile.write(path, _data) else ""
