# Host only: the lobby, the running MatchSim, checking client messages and sending state out.
class_name HostSession
extends Node

const PUBLISH_EVERY: int = 4 # physics ticks
const MOVE_EVERY: int = 3 # 20 Hz
## Host kick limits: so many per lobby, and not faster than this.
const KICK_MAX: int = 5
const KICK_GAP_MS: int = 3000
const KICK_GRACE_S: float = 0.5
const CORRECT_GAP_S: float = 0.35
const WARMUP_STREETS: int = 6
const LOOK_MAX_KEYS: int = 16
const LOOK_MAX_BYTES: int = 1024

var sim: MatchSim = null
## Peer id -> {name, token, character, look, sid}.
var roster: Dictionary = {}
## Same shape: joined while a match was running, watching it until it ends.
var waiting: Dictionary = {}
## Extra match options, only used by tests.
var options: Dictionary = {}
## Computer test players, a testing tool that is never offered in the menus.
var test_players: TestPlayers = null
var kicks_used: int = 0
var seed_override: int = 0
var revision: int = 0

## The public state as last sent.
var _sent: Dictionary = {}
var _private_sent: Dictionary = {}
var _moved_at: Dictionary = {}
var _corrected_at: Dictionary = {}
var _tick: int = 0
var _last_kick_ms: int = -KICK_GAP_MS
var _kicked_peers: Dictionary = {}
var _banned: Dictionary = {}
var _open_match: bool = false


func _ready() -> void:
	Net.message.connect(_on_message)
	Net.peer_left.connect(_on_left)


## True while the clock runs. The waiting room also has a sim, but anyone may join it.
func in_match() -> bool:
	return sim != null and sim.phase in [MatchSim.Phase.READY, MatchSim.Phase.DAY, MatchSim.Phase.PAYDAY]


func in_warmup() -> bool:
	return sim != null and sim.phase == MatchSim.Phase.WARMUP


func start_match() -> bool:
	if roster.is_empty() or in_match():
		return false
	var seats: Dictionary = roster.duplicate()
	if test_players != null:
		seats.merge(test_players.roster())
	sim = MatchSim.new()
	sim.start(seats, seed_override if seed_override != 0 else int(randi()), options.duplicate(true))
	_open_town()
	_open_match = true
	SteamService.set_lobby_running(true)
	Log.info("Match started with %d players" % seats.size())
	return true


## The playable waiting room, with the same rules minus clock and coins.
func start_warmup() -> void:
	if in_match():
		return
	sim = MatchSim.new()
	sim.start_warmup(int(randi()), WARMUP_STREETS)
	for peer: int in roster:
		sim.add_player(peer, roster[peer])
	_open_town()


func _open_town() -> void:
	_sent.clear()
	_private_sent.clear()
	_moved_at.clear()
	_corrected_at.clear()
	for peer: int in _audience():
		_send_start(peer)
	_publish(true)


func _send_start(peer: int) -> void:
	var spawn: Vector3 = sim.players[peer].pos if sim.players.has(peer) else Vector3.ZERO
	Net.send(peer, "start", {"count": sim.layout.count, "spawn": spawn, "warmup": in_warmup(),
			"watching": not sim.players.has(peer)})


## Everyone who sees the town: those playing and those waiting for the next match.
func _audience() -> Array:
	var found: Array = waiting.keys()
	for peer: int in sim.players:
		if sim.players[peer].connected and not TestPlayers.is_one(peer):
			found.append(peer)
	return found


func _physics_process(delta: float) -> void:
	if sim == null or sim.phase == MatchSim.Phase.LOBBY:
		return
	_tick += 1
	if test_players != null:
		test_players.think(sim, delta)
	var was_over: bool = sim.phase == MatchSim.Phase.OVER
	sim.step(delta)
	for event: Dictionary in sim.events:
		var to: int = event["to"]
		if to == 0:
			_to_players("event", {"type": event["type"], "data": event["data"]})
		else:
			if _audience().has(to):
				Net.send(to, "event", {"type": event["type"], "data": event["data"]})
	var urgent: bool = not sim.events.is_empty()
	sim.events.clear()
	# The match can also end between ticks, on a request.
	if sim.phase == MatchSim.Phase.OVER:
		_admit_waiting()
	if was_over:
		return
	if urgent or _tick % PUBLISH_EVERY == 0:
		_publish(false)
	if _tick % MOVE_EVERY == 0:
		_to_players("move", StateBuilder.movers(sim), false)


func _publish(everything: bool) -> void:
	var state: Dictionary = StateBuilder.public_state(sim)
	var changed: Dictionary = StateBuilder.difference({} if everything else _sent, state)
	_sent = state
	if not changed.is_empty():
		revision += 1
		changed["rev"] = revision
		changed["time"] = sim.now
		_to_players("state", changed)
	for peer: int in sim.players:
		if not sim.players[peer].connected or TestPlayers.is_one(peer):
			continue
		var mine: Dictionary = StateBuilder.private_state(sim, peer)
		var packed: PackedByteArray = var_to_bytes(mine)
		if everything or _private_sent.get(peer) != packed:
			_private_sent[peer] = packed
			Net.send(peer, "private", mine)


func _to_players(type: String, data: Dictionary, reliable: bool = true) -> void:
	for peer: int in _audience():
		Net.send(peer, type, data, reliable)


func can_kick(peer: int) -> bool:
	return peer != Net.my_id() and (roster.has(peer) or waiting.has(peer)) and kicks_used < KICK_MAX \
			and Time.get_ticks_msec() - _last_kick_ms >= KICK_GAP_MS


## Removes someone and keeps them out of this lobby. Without Steam the id is only what their
## game tells us, so a changed copy of the game could return.
func kick(peer: int) -> bool:
	if not can_kick(peer):
		return false
	var entry: Dictionary = roster.get(peer, waiting.get(peer, {}))
	kicks_used += 1
	_last_kick_ms = Time.get_ticks_msec()
	_banned["t:" + str(entry["token"])] = true
	if int(entry.get("sid", 0)) > 0:
		_banned["s:%d" % entry["sid"]] = true
	Net.send(peer, "refused", {"reason": "REFUSED_KICKED"})
	_kicked_peers[peer] = true
	_on_left(peer)
	if sim != null and sim.players.has(peer):
		# No way back into the seat.
		sim.players[peer].token = ""
		sim.players[peer].remove_at = sim.now
	get_tree().create_timer(KICK_GRACE_S).timeout.connect(_disconnect.bind(peer))
	return true


func _disconnect(peer: int) -> void:
	if Net.online and Net.peers.has(peer):
		multiplayer.multiplayer_peer.disconnect_peer(peer)


func _on_message(from: int, type: String, data: Dictionary) -> void:
	if _kicked_peers.has(from):
		return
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
	var token: String = str(data.get("token", "")).left(64)
	var sid: int = SteamService.steam_id_of(from)
	if _banned.has("t:" + token) or (sid > 0 and _banned.has("s:%d" % sid)):
		Net.send(from, "refused", {"reason": "REFUSED_KICKED"})
		return
	if in_match():
		if sim.players.has(from) and sim.players[from].connected:
			return
		for old: int in sim.players:
			if not sim.players[old].connected and sim.players[old].token == token:
				_rejoin(old, from)
				return
	var list: Dictionary = waiting if in_match() else roster
	var seated: int = roster.size() + waiting.size()
	if seated >= Rules.i(&"match.players_max") and not list.has(from):
		Net.send(from, "refused", {"reason": "REFUSED_FULL"})
		return
	var label: String = str(data.get("name", "")).strip_edges().left(16)
	list[from] = {"name": label if not label.is_empty() else "Player %d" % (seated + 1),
			"token": token, "character": "oinkers", "look": {}, "sid": sid}
	_choose(from, data)
	if in_warmup() and roster.has(from):
		sim.add_player(from, roster[from])
	elif not in_match() and roster.size() == 1:
		start_warmup()
		return
	if sim != null:
		_send_start(from)
		_sent.clear()
		_private_sent.clear()
		_publish(true)


func _choose(from: int, data: Dictionary) -> void:
	var list: Dictionary = waiting if waiting.has(from) else roster
	# Those in a running match cannot change; those watching it can.
	if not list.has(from) or (in_match() and not waiting.has(from)):
		return
	var character: String = str(data.get("character", ""))
	if not CardDB.character(character).is_empty():
		list[from]["character"] = character
	if data.has("look"):
		list[from]["look"] = clean_look(data["look"])
	if in_warmup() and sim.players.has(from):
		sim.players[from].character = list[from]["character"]
		sim.players[from].look = list[from]["look"]
		Combat.arm(sim.players[from])
	_send_lobby()


## Cosmetics come from another machine: a small flat dictionary of plain values, or less.
static func clean_look(value: Variant) -> Dictionary:
	var clean: Dictionary = {}
	if not (value is Dictionary) or (value as Dictionary).size() > LOOK_MAX_KEYS \
			or var_to_bytes(value).size() > LOOK_MAX_BYTES:
		return clean
	for key: Variant in value:
		var item: Variant = value[key]
		if not (key is String or key is StringName) or str(key).length() > 32:
			continue
		if item is bool or item is int or item is Color or (item is float and is_finite(item)) \
				or ((item is String or item is StringName) and str(item).length() <= 48):
			clean[str(key)] = item
	return clean


func _send_lobby() -> void:
	var names: Dictionary = {}
	for list: Dictionary in [roster, waiting]:
		for peer: int in list:
			names[peer] = {"name": list[peer]["name"], "character": list[peer]["character"],
					"look": list[peer].get("look", {}), "sid": list[peer].get("sid", 0),
					"waiting": waiting.has(peer)}
	for list: Dictionary in [roster, waiting]:
		for peer: int in list:
			Net.send(peer, "lobby", {"players": names, "character": list[peer]["character"]})


## The match is over: the watchers take their seats for the next one.
func _admit_waiting() -> void:
	if _open_match:
		_open_match = false
		SteamService.set_lobby_running(false)
	if waiting.is_empty():
		return
	roster.merge(waiting, true)
	waiting.clear()
	_send_lobby()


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
	elif sim.now - float(_corrected_at.get(from, -CORRECT_GAP_S)) >= CORRECT_GAP_S:
		# Positions sent before the correction arrives are wrong too: one answer is enough.
		_corrected_at[from] = sim.now
		Net.send(from, "correct", {"pos": player.pos})


func _on_left(peer: int) -> void:
	if in_match() and sim.players.has(peer) and sim.players[peer].connected:
		var player: SimPlayer = sim.players[peer]
		player.connected = false
		player.remove_at = sim.now + Rules.f(&"net.reconnect_window_s")
		# Nothing stays locked away with someone who is gone.
		Houses.cancel(sim, player)
		Houses.drop(sim, player)
		sim.emit(&"player_dropped", {"name": player.name})
	elif in_warmup():
		sim.remove_player(peer)
	roster.erase(peer)
	waiting.erase(peer)
	_send_lobby()


func _rejoin(old: int, peer: int) -> void:
	Rejoin.move(sim, old, peer)
	var player: SimPlayer = sim.players[peer]
	roster[peer] = {"name": player.name, "token": player.token, "character": player.character,
			"look": player.look, "sid": SteamService.steam_id_of(peer)}
	_send_start(peer)
	_send_lobby()
	_sent.clear()
	_private_sent.clear()
	_publish(true)
	sim.emit(&"player_back", {"name": player.name})
