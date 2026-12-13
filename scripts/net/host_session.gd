# Host only: the lobby, the running MatchSim, checking client messages and sending state out.
class_name HostSession
extends Node

const PUBLISH_EVERY: int = 4 # physics ticks
const MOVE_EVERY: int = 3 # 20 Hz
## Host kick limits: so many per lobby, and not faster than this.
const KICK_MAX: int = 5
const KICK_GAP_MS: int = 3000
const KICK_GRACE_S: float = 0.5
const MODIFIERS: Array[String] = ["random", "off"]
const LOOK_MAX_KEYS: int = 16
const LOOK_MAX_BYTES: int = 1024

var sim: MatchSim = null
## Peer id -> {name, token, character, pocket, look, sid}.
var roster: Dictionary = {}
## Same shape: joined while a match was running, watching from the lobby until it ends.
var waiting: Dictionary = {}
## What the host picked in the lobby; handed to MatchSim.start.
var options: Dictionary = {"cards": (Rules.value(&"deck.optional_default") as Array).duplicate(),
		"city": CityLayout.CITIES[0], "modifier": "random"}
var kicks_used: int = 0
var seed_override: int = 0
var revision: int = 0

var _sent: Dictionary = {}
var _private_sent: Dictionary = {}
var _moved_at: Dictionary = {}
var _tick: int = 0
var _match_city: String = CityLayout.CITIES[0]
var _last_kick_ms: int = -KICK_GAP_MS
var _kicked_peers: Dictionary = {}
var _banned: Dictionary = {}
var _board_in: float = 0.0
var _open_match: bool = false


func _ready() -> void:
	Net.message.connect(_on_message)
	Net.peer_left.connect(_on_left)


func in_match() -> bool:
	return sim != null and sim.phase != MatchSim.Phase.OVER


func start_match() -> bool:
	if roster.size() < 1 or in_match():
		return false
	sim = MatchSim.new()
	_match_city = options["city"]
	sim.start(roster, seed_override if seed_override != 0 else int(randi()), options.duplicate(true))
	_sent.clear()
	_private_sent.clear()
	_moved_at.clear()
	var spawns: Dictionary = {}
	for peer: int in sim.players:
		spawns[peer] = sim.players[peer].pos
	_to_players("start", {"count": sim.layout.player_count, "spawns": spawns, "you_are": spawns.keys(),
			"city": _match_city, "looks": _looks()})
	_open_match = true
	SteamService.set_lobby_running(true)
	_publish(true)
	Log.info("Match started with %d players" % roster.size())
	return true


func _physics_process(delta: float) -> void:
	if sim == null or sim.phase == MatchSim.Phase.LOBBY:
		return
	_tick += 1
	_watch(delta)
	var was_over: bool = sim.phase == MatchSim.Phase.OVER
	sim.step(delta)
	for event: Dictionary in sim.events:
		var to: int = event["to"]
		if to == 0:
			_to_players("event", {"type": event["type"], "data": event["data"]})
		else:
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
		var list: Dictionary = {}
		for peer: int in sim.players:
			var player: SimPlayer = sim.players[peer]
			list[peer] = [player.pos, player.yaw]
		var packet: Dictionary = StateBuilder.movers(sim)
		packet["time"] = sim.now
		packet["players"] = list
		_to_players("move", packet, false)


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
		_to_players("state", {"rev": revision, "time": sim.now, "sections": changed})
	for peer: int in sim.players:
		if not sim.players[peer].connected:
			continue
		var mine: Dictionary = StateBuilder.private_state(sim, peer)
		var packed: PackedByteArray = var_to_bytes(mine)
		if everything or _private_sent.get(peer) != packed:
			_private_sent[peer] = packed
			Net.send(peer, "private", mine)


## Match traffic goes to the people in the match, not to those watching from the lobby.
func _to_players(type: String, data: Dictionary, reliable: bool = true) -> void:
	for peer: int in sim.players:
		if sim.players[peer].connected:
			Net.send(peer, type, data, reliable)


func set_options(cards: Array, city: String, modifier: String) -> void:
	var clean: Array = []
	for id: Variant in cards:
		if CardDB.optional_ids().has(id) and not clean.has(id):
			clean.append(id)
	options = {"cards": clean, "city": city if CityLayout.CITIES.has(city) else CityLayout.CITIES[0],
			"modifier": modifier if MODIFIERS.has(modifier) else "random"}
	# A pocket card that just left the deck falls back to the Crowbar.
	for list: Dictionary in [roster, waiting]:
		for peer: int in list:
			if not CardDB.pocket_cards(clean).has(list[peer]["pocket"]):
				list[peer]["pocket"] = "crowbar"
	_send_lobby()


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
			"token": token, "character": "oinkers", "pocket": "crowbar", "look": {}, "sid": sid}
	_board_in = 0.0
	_choose(from, data)


func _choose(from: int, data: Dictionary) -> void:
	var list: Dictionary = waiting if waiting.has(from) else roster
	# Those in a running match cannot change; those watching it can.
	if not list.has(from) or (in_match() and not waiting.has(from)):
		return
	var character: String = str(data.get("character", ""))
	if not CardDB.character(character).is_empty():
		list[from]["character"] = character
	var pocket: String = str(data.get("pocket", ""))
	if CardDB.pocket_cards(options["cards"]).has(pocket):
		list[from]["pocket"] = pocket
	if data.has("look"):
		list[from]["look"] = clean_look(data["look"])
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


func _looks() -> Dictionary:
	var looks: Dictionary = {}
	for peer: int in roster:
		looks[peer] = roster[peer].get("look", {})
	return looks


## Pocket picks stay hidden: each player is told only their own (spec 4.17).
func _send_lobby() -> void:
	var names: Dictionary = {}
	for list: Dictionary in [roster, waiting]:
		for peer: int in list:
			names[peer] = {"name": list[peer]["name"], "character": list[peer]["character"],
					"look": list[peer].get("look", {}), "sid": list[peer].get("sid", 0),
					"waiting": waiting.has(peer)}
	for list: Dictionary in [roster, waiting]:
		for peer: int in list:
			Net.send(peer, "lobby", {"players": names, "pocket": list[peer]["pocket"],
					"character": list[peer]["character"], "options": options,
					"running": waiting.has(peer) and in_match()})


## Once a second, the score for those watching from the lobby: streets held per player.
func _watch(delta: float) -> void:
	if waiting.is_empty() or not in_match():
		return
	_board_in -= delta
	if _board_in > 0.0:
		return
	_board_in = 1.0
	var scores: Dictionary = {}
	for peer: int in sim.players:
		scores[peer] = {"name": sim.players[peer].name, "character": sim.players[peer].character,
				"streets": 0}
	for id: String in sim.streets:
		var owner_id: int = sim.streets[id]["owner"]
		if scores.has(owner_id):
			scores[owner_id]["streets"] += 1
	for peer: int in waiting:
		Net.send(peer, "board", {"players": scores})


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
	else:
		Net.send(from, "correct", {"pos": player.pos})


func _on_left(peer: int) -> void:
	if in_match() and sim.players.has(peer) and sim.players[peer].connected:
		var player: SimPlayer = sim.players[peer]
		player.connected = false
		player.remove_at = sim.now + Rules.f(&"net.reconnect_window_s")
		CardActions.cancel(sim, player)
		sim.emit(&"player_dropped", {"name": player.name})
	roster.erase(peer)
	waiting.erase(peer)
	_send_lobby()


func _rejoin(old: int, peer: int) -> void:
	Rejoin.move(sim, old, peer)
	var player: SimPlayer = sim.players[peer]
	roster[peer] = {"name": player.name, "token": player.token, "character": player.character,
			"pocket": player.pocket, "look": player.look, "sid": SteamService.steam_id_of(peer)}
	Net.send(peer, "start", {"count": sim.layout.player_count, "spawns": {peer: player.pos},
			"you_are": sim.players.keys(), "city": _match_city, "looks": _looks()})
	_send_lobby()
	_sent.clear()
	_private_sent.clear()
	_publish(true)
	sim.emit(&"player_back", {"name": player.name})
