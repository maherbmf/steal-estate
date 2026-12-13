# Player 2 walks about carrying cash; player 1 chases and tackles. Cash must spill and the
# total money in the world must stay the same.
extends "res://tests/net/scenario.gd"

var _given: bool = false
var _funded: bool = false
var _hit: bool = false
var _tried: int = 0
var _last_try: float = -10.0
var _spilled: bool = false
var _total: float = -1.0
var _leak: float = 0.0


func duration() -> float:
	return 75.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	if not _given:
		_given = true
		session.game_event.connect(func(type: String, data: Dictionary) -> void:
			if type == "knocked_down" and data["player"] == peer_of(2):
				_hit = true)
	# Hand over the cash only once player 2 has left the safety of their vault.
	if role == "host" and not _funded and time > 14.0:
		_funded = true
		_total = -1.0
		sim.players[peer_of(2)].carried = 12.0
	if role == "host" and _funded:
		var total: float = 0.0
		for peer: int in sim.players:
			total += sim.players[peer].carried + sim.players[peer].vault
		for id: int in sim.cash:
			total += sim.cash[id]["amount"]
		if _total < 0.0:
			_total = total
		_leak = maxf(_leak, absf(total - _total))
		_spilled = _spilled or not sim.cash.is_empty()
	var meeting: Vector3 = Vector3(0, 0, 40)
	if index == 2:
		pilot.walk(meeting + Vector3(3.0 * sin(time), 0, 0), 0.5, false)
	if index == 1 and time > 15.0 and not _hit and view.avatars.has(peer_of(2)):
		var target: Vector3 = (view.avatars[peer_of(2)] as Node3D).position
		var gap: float = CityLayout.flat_distance(view.player.global_position, target)
		if gap > 2.6:
			pilot.walk(target, 2.4)
		elif session.time >= session.me()["ready"] and time - _last_try > 3.5:
			_last_try = time
			var direction: Vector3 = target - view.player.global_position
			view.camera.yaw = atan2(-direction.x, -direction.z)
			view.player.input.clear()
			view.tackle()
			_tried += 1


func verdict() -> String:
	if not _hit:
		return "no tackle landed in %d tries" % _tried
	if index == 1 and _tried > 4:
		return "needed %d tries" % _tried
	if role == "host" and not _spilled:
		return "nothing spilled"
	if _leak > 0.01:
		return "money appeared or vanished: %.2f" % _leak
	return "" if test.corrections() <= 2 else "%d movement corrections" % test.corrections()
