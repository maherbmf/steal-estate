# Character definitions from data/characters. Read-only, identical on every machine.
extends Node

const CHARACTER_DIR: String = "res://data/characters"

var _characters: Dictionary = {}


func _enter_tree() -> void:
	for file: String in DirAccess.get_files_at(CHARACTER_DIR):
		if not file.ends_with(".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHARACTER_DIR.path_join(file)))
		if parsed is Dictionary:
			_characters[parsed["id"]] = parsed
		else:
			push_error("Bad data file: " + file)


func character(id: String) -> Dictionary:
	return _characters.get(id, {})


func character_ids() -> Array:
	return _characters.keys()
