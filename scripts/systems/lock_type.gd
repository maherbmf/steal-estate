# Interface for safe locks (spec 4.8). Times are seconds since the safe opened.
class_name LockType
extends RefCounted


func begin(_seed_value: int, _params: Dictionary) -> void:
	pass


## Returns "hit", "miss", "done" or "ignored".
func on_press(_time: float) -> String:
	return "ignored"


func is_done() -> bool:
	return false


## Everything a client needs to draw the lock.
func view() -> Dictionary:
	return {}
