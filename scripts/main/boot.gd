# First scene. Until the menu exists (task 0.5) it goes straight to the movement test level.
# Local only.
extends Node


func _ready() -> void:
	Game.open_test_level()
