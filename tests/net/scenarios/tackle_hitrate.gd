# Player 1 tackles player 2 over and over, aiming at where player 2 appears on screen.
# Player 2 runs back and forth. Counts how many well-aimed lunges land (plan task 1.4).
extends "res://tests/net/scenario.gd"

const MIDDLE: Vector3 = Vector3(0, 0, 40)
const NEEDED: float = 0.95

var _set_up: bool = false
var _tried: int = 0
var _hits: int = 0
var _last_try: float = -10.0
var _side: float = 1.0


func duration() -> float:
	return 150.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	if not _set_up:
		_set_up = true
		session.game_event.connect(func(type: String, data: Dictionary) -> void:
			if type == "knocked_down" and data["player"] == peer_of(2):
				_hits += 1)
	if index == 2:
		if pilot.walk(MIDDLE + Vector3(4.0 * _side, 0, 0), 0.5, false):
			_side = -_side
	if index != 1 or time < 15.0 or time > 145.0 or not view.avatars.has(peer_of(2)):
		return
	var target: Vector3 = (view.avatars[peer_of(2)] as Node3D).position
	if CityLayout.flat_distance(view.player.global_position, target) > 2.6:
		pilot.walk(target, 2.4)
	# Wait out the knockdown, the immunity that follows and the tackler's own cooldown.
	elif time - _last_try > 4.5 and session.time >= session.me()["ready"]:
		_last_try = time
		var direction: Vector3 = target - view.player.global_position
		view.camera.yaw = atan2(-direction.x, -direction.z)
		view.player.input.clear()
		view.tackle()
		_tried += 1


func verdict() -> String:
	if index != 1:
		return ""
	var rate: float = float(_hits) / maxi(_tried, 1)
	Log.info("HITRATE %d of %d lunges landed (%d%%)" % [_hits, _tried, roundi(rate * 100)])
	if _tried < 10:
		return "only %d tries" % _tried
	return "" if rate >= NEEDED else "hit rate %d%% (%d of %d)" % [roundi(rate * 100), _hits, _tried]
