# Player 1 shoots and tackles the host, who runs back and forth: hits must count over the network.
extends "res://tests/net/scenario.gd"

var _shot: float = 0.0
var _tackled: float = 0.0
var _placed: bool = false


func rules() -> Dictionary:
	return {"match.ready_s": 2, "wobble.fade_per_s": 5}


func duration() -> float:
	return 40.0


func tick(time: float) -> void:
	if not playing():
		return
	var middle: Vector3 = view.layout.on_street(0, 24.0, 0.0)
	if role == "host":
		if not _placed:
			_placed = true
			place(1, middle + Vector3(0, 0, 4))
		var side: Vector3 = view.layout.streets[0]["side"]
		pilot.walk(middle + side * (3.0 if fmod(time, 1.6) < 0.8 else -3.0), 0.3)
		return
	if index != 1:
		return
	var at: Vector3 = view.position_of(peer_of(0))
	if not at.is_finite() or session.me()["down"] > session.time:
		pilot.stop()
		return
	var mine: Vector3 = view.player.global_position
	var aim: Vector3 = TownLayout.flat(at - mine)
	if time < 22.0:
		if aim.length() > 6.0:
			pilot.walk(at, 5.0)
		else:
			pilot.stop()
		if time - _shot > 0.8:
			_shot = time
			session.send_move(mine, atan2(-aim.x, -aim.z))
			session.request("fire", {"dir": aim.normalized(), "view_age": Net.rtt * 0.5 + 0.1, "aim": true})
	elif pilot.walk(at, 2.4) and time - _tackled > 1.6:
		_tackled = time
		session.send_move(mine, atan2(-aim.x, -aim.z))
		session.request("tackle", {"dir": aim.normalized(), "view_age": Net.rtt * 0.5 + 0.1})


func verdict() -> String:
	if int(heard.get("hit", 0)) + int(heard.get("pouch_burst", 0)) == 0:
		return "no shot ever hit: %s" % heard
	if not heard.has("knocked_down"):
		return "nobody was knocked down: %s" % heard
	return ""
