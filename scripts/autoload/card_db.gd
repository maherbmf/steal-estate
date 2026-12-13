# Card definitions from data/cards/*.json. Stub until task 2.2.
# Read-only data, identical on every machine.
extends Node

var _cards: Dictionary = {}


func get_card(id: StringName) -> Dictionary:
	return _cards.get(String(id), {})
