# The only script allowed to touch Steam. Stub until task 0.6; does nothing without Steam,
# so the game runs in the editor and in tests. Local to each machine.
extends Node


func is_available() -> bool:
	return false
