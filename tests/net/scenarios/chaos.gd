# Everyone runs about, tackles and plays whatever they hold. Nothing may break or desync.
extends "res://tests/net/scenario.gd"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _goal: Vector3
var _next: float = 0.0
var _fed: float = 0.0
var _events: int = 0
var _set_up: bool = false

const CARDS: Array[String] = ["glue_trap", "smoke_bomb", "stun_dart", "collector", "tax_day",
		"grapple", "crowbar", "alarm", "toll_booth", "penthouse", "rent_hike", "payday"]


func duration() -> float:
	return 75.0


func tick(time: float) -> void:
	if not _set_up:
		_set_up = true
		_rng.seed = 100 + index
		_goal = Vector3(0, 0, 40)
		session.game_event.connect(func(_type: String, _data: Dictionary) -> void: _events += 1)
	if role == "host" and time > _fed:
		_fed = time + 4.0
		for peer: int in sim.players:
			if sim.players[peer].hand.size() < 6:
				give(peer, CARDS[_rng.randi() % CARDS.size()])
	if time < 2.5 or session.phase() == MatchSim.Phase.OVER:
		return
	if time > _next:
		_next = time + _rng.randf_range(0.4, 1.6)
		_act()
	if session.me()["action"].is_empty() and pilot.walk(_goal, 3.0):
		_goal = Vector3(_rng.randf_range(-45, 45), 0, _rng.randf_range(-45, 30))


func _act() -> void:
	var hand: Array = session.mine.get("hand", [])
	if not session.mine.get("safe", {}).is_empty():
		session.request("press", {"t": _rng.randf() * 2.0, "rtt": Net.rtt})
		return
	if _rng.randf() < 0.25:
		view.camera.yaw = _rng.randf() * TAU
		view.tackle()
	elif not hand.is_empty():
		view.actions.selected = _rng.randi() % hand.size()
		var found: Dictionary = view.actions.context()
		if found.is_empty():
			view.actions.play()
		else:
			(found["act"] as Callable).call()


func verdict() -> String:
	return "" if _events > 20 else "only %d events" % _events
