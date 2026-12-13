# Two players race for one pile of cash. Exactly one gets it, and all machines agree.
extends "res://tests/net/scenario.gd"

const SPOT: Vector3 = Vector3(0, 0, 40)
var _dropped: bool = false


func duration() -> float:
	return 45.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	if role == "host" and time > 30.0 and not _dropped:
		_dropped = true
		sim.cash[sim.new_id()] = {"pos": SPOT, "amount": 7.0, "expires": sim.now + 60.0,
				"floating": false, "from": 0, "ready_at": 0.0}
	if index > 0:
		var side: float = -6.0 if index == 1 else 6.0
		pilot.walk(SPOT + Vector3(side, 0, 0) if time < 31.0 else SPOT, 0.3)


func verdict() -> String:
	var players: Dictionary = session.state["players"]
	var got: float = players[peer_of(1)]["carried"] + players[peer_of(2)]["carried"]
	if not is_equal_approx(got, 7.0):
		return "the two players carry %.1f, expected 7" % got
	return "" if session.state["items"]["cash"].is_empty() else "cash still on the ground"
