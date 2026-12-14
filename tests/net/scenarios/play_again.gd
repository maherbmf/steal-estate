# Two matches in a row in the same lobby: "Again!" must start cleanly for everyone.
extends "res://tests/net/scenario.gd"

var _again: bool = false


func rules() -> Dictionary:
	return {"match.ready_s": 2, "match.day_s": 10, "match.days": 1, "match.last_call_s": 3, "match.tower_at_s": 60}


func duration() -> float:
	return 60.0


func tick(_time: float) -> void:
	if playing():
		pilot.play()
	if role == "host" and session.phase() == MatchSim.Phase.OVER and not _again:
		_again = true
		test.get_tree().create_timer(3.0).timeout.connect(func() -> void: Game.start_match())


func verdict() -> String:
	if int(test.starts) != 2:
		return "%d matches started" % int(test.starts)
	return "" if session.phase() == MatchSim.Phase.OVER else "the second match did not end"
