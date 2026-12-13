# Card and character definitions from data/. Read-only, identical on every machine.
extends Node

const CARD_DIR: String = "res://data/cards"
const CHARACTER_DIR: String = "res://data/characters"

var _cards: Dictionary = {}
var _characters: Dictionary = {}


func _enter_tree() -> void:
	_cards = _load_dir(CARD_DIR)
	_characters = _load_dir(CHARACTER_DIR)


func get_card(id: String) -> Dictionary:
	return _cards.get(id, {})


func character(id: String) -> Dictionary:
	return _characters.get(id, {})


func card_ids() -> Array:
	return _cards.keys()


func character_ids() -> Array:
	return _characters.keys()


## Cards the host can switch on or off (spec 4.14).
func optional_ids() -> Array:
	var found: Array = _cards.keys().filter(func(id: String) -> bool:
		return _cards[id].get("optional", false))
	found.sort()
	return found


## Spec 4.17: cash value 3 or less and not drop-only. Optional cards only if in `enabled`.
func pocket_cards(enabled: Array = []) -> Array:
	return _cards.keys().filter(func(id: String) -> bool:
		return not _cards[id]["drop_only"] and int(_cards[id]["cash_value"]) <= 3 \
				and (not _cards[id].get("optional", false) or enabled.has(id)))


func _load_dir(dir: String) -> Dictionary:
	var found: Dictionary = {}
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(file)))
			if parsed is Dictionary:
				found[parsed["id"]] = parsed
			else:
				push_error("Bad data file: " + dir.path_join(file))
	return found
