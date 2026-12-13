# Player 1 claims a building with a Deed; player 2 then walks onto a completed street and pays.
extends "res://tests/net/scenario.gd"

var street: String = ""
var _given: bool = false
var _asked: float = -10.0
var _paid: bool = false
var _claimed_seen: bool = false


func duration() -> float:
	return 70.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	if street.is_empty():
		var names: Array = view.layout.streets.keys()
		names.sort()
		street = names[0]
		session.game_event.connect(func(type: String, data: Dictionary) -> void:
			if type == "toll_paid" and data["from"] == peer_of(2):
				_paid = true)
	var building: String = street + ":0"
	var owner: int = session.state["board"]["owners"][building]
	_claimed_seen = _claimed_seen or owner == peer_of(1)
	if role == "host" and not _given:
		_given = true
		give(peer_of(1), "deed", street)
		sim.players[peer_of(2)].carried = 5.0
	if index == 1 and owner == 0:
		if pilot.walk(view.layout.buildings[building]["door"], 1.5) and time - _asked > 3.0:
			_asked = time
			for card: Dictionary in session.mine.get("hand", []):
				if card["id"] == "deed" and card["street"] == street:
					session.request("use", {"uid": card["uid"], "target": building})
	if role == "host" and owner == peer_of(1) and sim.streets[street]["owner"] == 0:
		for number: int in 3:
			Ownership.set_owner(sim, "%s:%d" % [street, number], peer_of(1))
	if index == 2 and session.state["board"]["streets"][street]["owner"] == peer_of(1) and not _paid:
		pilot.walk(view.layout.buildings[building]["door"], 1.0)


func verdict() -> String:
	if not _claimed_seen:
		return "never saw the claim"
	if not _paid:
		return "no toll was paid"
	return "" if test.corrections() == 0 else "%d movement corrections" % test.corrections()
