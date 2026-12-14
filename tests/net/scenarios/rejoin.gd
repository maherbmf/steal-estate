# Player 1 drops out in the middle and comes back to the same street and the same coins.
extends "res://tests/net/scenario.gd"

var _built: bool = false


func duration() -> float:
	return 36.0


func tick(time: float) -> void:
	if not playing() or time < 3.0:
		return
	if role == "host" and not _built:
		_built = true
		sim.players[peer_of(1)].coins += 9
		build(1, "fish", 2, 1)
	if index == 1 and time > 9.0 and not test.has_meta("left"):
		test.set_meta("left", true)
		test.drop_and_return(3.0)
		return
	if time < 8.0 or index != 1:
		pilot.play()


func verdict() -> String:
	if index == 1:
		if not test.has_meta("left") or session.me().is_empty():
			return "did not get back into the match"
		if int(session.me()["coins"]) < 9:
			return "coins lost: %s" % session.me()["coins"]
		return "" if session.street(view.my_slot()).size() >= 2 else "houses lost"
	if not heard.has("player_dropped") or not heard.has("player_back"):
		return "dropping out was not announced: %s" % heard
	return "" if session.state["players"].size() == clients + 1 else "wrong player count"
