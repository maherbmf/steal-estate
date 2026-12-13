# Host only: the lobby, the running MatchSim, checking client messages and sending state out.
class_name HostSession
extends Node

const PUBLISH_EVERY: int = 4 # physics ticks
const MOVE_EVERY: int = 3 # 20 Hz

var sim: MatchSim = null
## Peer id -> {name, token, character, pocket}.
var roster: Dictionary = {}
var seed_override: int = 0
var revision: int = 0

var _sent: Dictionary = {}
var _private_sent: Dictionary = {}
var _moved_at: Dictionary = {}
var _tick: int = 0


func _ready() -> void:
	Net.message.connect(_on_message)
	Net.peer_left.connect(_on_left)


func in_match() -> bool:
	return sim != null and sim.phase != MatchSim.Phase.OVER


func start_match() -> bool:
	if roster.size() < 1 or in_match():
		return false
	sim = MatchSim.new()
	sim.start(roster, seed_override if seed_override != 0 else int(randi()))
	_sent.clear()
	_private_sent.clear()
	_moved_at.clear()
	var spawns: Dictionary = {}
	for peer: int in sim.players:
		spawns[peer] = sim.players[peer].pos
	Net.broadcast("start", {"count": sim.layout.player_count, "spawns": spawns, "you_are": spawns.keys()})
	_publish(true)
	Log.info("Match started with %d players" % roster.size())
	return true


func _physics_process(delta: float) -> void:
	if sim == null or sim.phase == MatchSim.Phase.LOBBY:
		return
	_tick += 1
	var was_over: bool = sim.phase == MatchSim.Phase.OVER
	sim.step(delta)
	for event: Dictionary in sim.events:
		var to: int = event["to"]
		if to == 0:
			Net.broadcast("event", {"type": event["type"], "data": event["data"]})
		else:
			Net.send(to, "event", {"type": event["type"], "data": event["data"]})
	var urgent: bool = not sim.events.is_empty()
	sim.events.clear()
	if was_over:
		return
	if urgent or _tick % PUBLISH_EVERY == 0:
		_publish(false)
	if _tick % MOVE_EVERY == 0:
		var list: Dictionary = {}
		for peer: int in sim.players:
			var player: SimPlayer = sim.players[peer]
			list[peer] = [player.pos, player.yaw]
		var packet: Dictionary = StateBuilder.movers(sim)
		packet["time"] = sim.now
		packet["players"] = list
		Net.broadcast("move", packet, false)


func _publish(everything: bool) -> void:
	var state: Dictionary = StateBuilder.public_state(sim)
	var changed: Dictionary = {}
	for section: String in StateBuilder.SECTIONS:
		var bytes: PackedByteArray = var_to_bytes(state[section])
		if everything or _sent.get(section) != bytes:
			_sent[section] = bytes
			changed[section] = state[section]
	if not changed.is_empty():
		revision += 1
		Net.broadcast("state", {"rev": revision, "time": sim.now, "sections": changed})
	for peer: int in sim.players:
		if not sim.players[peer].connected:
			continue
		var mine: Dictionary = StateBuilder.private_state(sim, peer)
		var packed: PackedByteArray = var_to_bytes(mine)
		if everything or _private_sent.get(peer) != packed:
			_private_sent[peer] = packed
			Net.send(peer, "private", mine)


func _on_message(from: int, type: String, data: Dictionary) -> void:
	match type:
		"hello":
			_hello(from, data)
		"choose":
			_choose(from, data)
		"pos":
			_move(from, data)
		"req":
			if sim != null and data.get("args") is Dictionary:
				var kind: String = str(data.get("kind", ""))
				var reason: String = sim.request(from, kind, (data["args"] as Dictionary).duplicate())
				if not reason.is_empty():
					Net.send(from, "reject", {"kind": kind, "reason": reason})
				_publish(false)


func _hello(from: int, data: Dictionary) -> void:
	var token: String = str(data.get("token", ""))
	if in_match():
		for old: int in sim.players:
			if not sim.players[old].connected and sim.players[old].token == token:
				_rejoin(old, from)
				return
		Net.send(from, "refused", {"reason": "REFUSED_RUNNING"})
		return
	if roster.size() >= Rules.i(&"match.players_max") and not roster.has(from):
		Net.send(from, "refused", {"reason": "REFUSED_FULL"})
		return
	var label: String = str(data.get("name", "")).strip_edges().left(16)
	roster[from] = {"name": label if not label.is_empty() else "Player %d" % (roster.size() + 1),
			"token": token, "character": "oinkers", "pocket": "crowbar"}
	_choose(from, data)


func _choose(from: int, data: Dictionary) -> void:
	if not roster.has(from) or in_match():
		return
	var character: String = str(data.get("character", ""))
	if not CardDB.character(character).is_empty():
		roster[from]["character"] = character
	var pocket: String = str(data.get("pocket", ""))
	if CardDB.pocket_cards().has(pocket):
		roster[from]["pocket"] = pocket
	_send_lobby()


## Pocket picks stay hidden: each player is told only their own (spec 4.17).
func _send_lobby() -> void:
	var names: Dictionary = {}
	for peer: int in roster:
		names[peer] = {"name": roster[peer]["name"], "character": roster[peer]["character"]}
	for peer: int in roster:
		Net.send(peer, "lobby", {"players": names, "pocket": roster[peer]["pocket"],
				"character": roster[peer]["character"]})


func _move(from: int, data: Dictionary) -> void:
	if sim == null or not sim.players.has(from) or not (data.get("pos") is Vector3):
		return
	var player: SimPlayer = sim.players[from]
	var yaw: Variant = data.get("yaw")
	if (yaw is float or yaw is int) and is_finite(yaw):
		player.yaw = yaw
	if not player.ride.is_empty():
		_moved_at[from] = sim.now
		return
	var to: Vector3 = data["pos"]
	if MoveCheck.allowed(sim, player, to, sim.now - _moved_at.get(from, sim.now - 0.05)):
		player.pos = to
		_moved_at[from] = sim.now
	else:
		Net.send(from, "correct", {"pos": player.pos})


func _on_left(peer: int) -> void:
	if in_match() and sim.players.has(peer):
		var player: SimPlayer = sim.players[peer]
		player.connected = false
		player.remove_at = sim.now + Rules.f(&"net.reconnect_window_s")
		CardActions.cancel(sim, player)
		sim.emit(&"player_dropped", {"name": player.name})
	roster.erase(peer)
	_send_lobby()


func _rejoin(old: int, peer: int) -> void:
	Rejoin.move(sim, old, peer)
	var player: SimPlayer = sim.players[peer]
	roster[peer] = {"name": player.name, "token": player.token, "character": player.character,
			"pocket": player.pocket}
	Net.send(peer, "start", {"count": sim.layout.player_count, "spawns": {peer: player.pos},
			"you_are": sim.players.keys()})
	_sent.clear()
	_private_sent.clear()
	_publish(true)
	sim.emit(&"player_back", {"name": player.name})
