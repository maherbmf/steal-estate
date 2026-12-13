# Player 2 walks out carrying cash; player 1 shoots them down. The kill, the dropped cash and the
# respawn at home must reach every machine, and the total money must stay the same.
extends "res://tests/net/scenario.gd"

const MEETING: Vector3 = Vector3(0, 0, 40)

var _listening: bool = false
var _funded: bool = false
var _killed: bool = false
var _back: bool = false
var _hits: int = 0
var _next_shot: float = 0.0
var _total: float = -1.0
var _leak: float = 0.0
var _spilled: bool = false


func duration() -> float:
	return 60.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	if not _listening:
		_listening = true
		session.game_event.connect(_on_event)
	if role == "host" and not _funded and time > 14.0:
		_funded = true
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
	if index == 2:
		if _killed:
			pilot.stop()
		else:
			pilot.walk(MEETING, 0.5, false)
	if index == 1 and time > 16.0 and view.avatars.has(peer_of(2)):
		var target: Vector3 = (view.avatars[peer_of(2)] as Node3D).position
		if _killed:
			pilot.stop()
		elif CityLayout.flat_distance(view.player.global_position, target) > 7.0 \
				or CityLayout.flat_distance(target, MEETING) > 3.0:
			pilot.walk(target, 6.0)
		else:
			pilot.stop()
			if time >= _next_shot:
				_next_shot = time + 0.15
				var origin: Vector3 = view.player.global_position + Vector3.UP * Combat.MUZZLE_UP
				session.request("fire", {"origin": origin, "aim": true,
						"dir": (target + Vector3.UP * 0.9 - origin).normalized(),
						"view_age": Net.rtt + Rules.f(&"net.interp_ms") / 1000.0})


func _on_event(type: String, data: Dictionary) -> void:
	if type == "hit" and data["target"] == peer_of(2):
		_hits += 1
	elif type == "killed" and data["player"] == peer_of(2) and data["by"] == peer_of(1):
		_killed = true
	elif type == "respawn" and data["player"] == peer_of(2):
		_back = true


func verdict() -> String:
	if not _killed:
		return "nobody was shot down (%d hits)" % _hits
	if not _back:
		return "no respawn"
	var info: Dictionary = session.state["players"][peer_of(2)]
	if info["deaths"] != 1 or session.state["players"][peer_of(1)]["kills"] != 1:
		return "the takedown was not counted"
	if info["hp"] != int(Rules.f(&"combat.health")):
		return "respawned hurt"
	if index == 2 and CityLayout.flat_distance(view.player.global_position, view.own_vault()) > 3.0:
		return "not back at the vault"
	if role == "host" and not _spilled:
		return "nothing spilled"
	if _leak > 0.01:
		return "money appeared or vanished: %.2f" % _leak
	return "" if test.corrections() <= 2 else "%d movement corrections" % test.corrections()
