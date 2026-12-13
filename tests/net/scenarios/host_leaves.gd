# The host quits mid-match: clients must land back in the menu with a message.
extends "res://tests/net/scenario.gd"


func duration() -> float:
	return 30.0


func tick(time: float) -> void:
	if role == "host" and time > 5.0:
		test.finish("")


func verdict() -> String:
	return "still in the match"
