# Player 1 drops out mid-match and comes back: same seat, same cash.
extends "res://tests/net/scenario.gd"

var _stage: int = 0
var _back: bool = false
var _gone: bool = false


func duration() -> float:
	return 30.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	if _stage == 0:
		_stage = 1
		session.game_event.connect(func(type: String, _data: Dictionary) -> void:
			_gone = _gone or type == "player_dropped"
			_back = _back or type == "player_back")
		if role == "host":
			sim.players[peer_of(1)].vault += 9.0
	if index == 1 and time > 6.0 and not test.has_meta("left"):
		test.set_meta("left", true)
		test.drop_and_return(3.0)


func verdict() -> String:
	if index == 1:
		if not test.has_meta("left") or session.me().is_empty():
			return "did not get back into the match"
		return "" if session.me()["vault"] >= 9.0 else "cash lost: %s" % session.me()["vault"]
	if not _gone or not _back:
		return "dropped=%s back=%s" % [_gone, _back]
	return "" if session.state["players"].size() == clients + 1 else "wrong player count"
