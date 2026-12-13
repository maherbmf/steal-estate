# Every machine, host included: the copy of the match this player can see, and the calls the
# UI (or a test pilot) makes to act. It never changes the game itself; it asks the host.
class_name ClientSession
extends Node

signal lobby_changed
signal match_started(count: int, spawn: Vector3)
signal state_changed
signal game_event(type: String, data: Dictionary)
signal rejected(kind: String, reason: String)
signal corrected(position: Vector3)
signal refused(reason: String)

var lobby: Dictionary = {}
var state: Dictionary = {}
var mine: Dictionary = {}
var movers: Dictionary = {}
var remotes: Dictionary = {}
var character: String = "oinkers"
var pocket: String = "crowbar"
var revision: int = 0
var player_count: int = 2
var in_match: bool = false
## Host clock, as estimated here.
var time: float = 0.0
var log_hashes: bool = false


func _ready() -> void:
	Net.message.connect(_on_message)
	character = Settings.get_value("player", "character", "oinkers")
	pocket = Settings.get_value("player", "pocket", "crowbar")


func _process(delta: float) -> void:
	if in_match:
		time += delta


func my_id() -> int:
	return Net.my_id()


func me() -> Dictionary:
	return state.get("players", {}).get(my_id(), {})


func hello(player_name: String, token: String) -> void:
	Net.send(1, "hello", {"name": player_name, "token": token, "character": character, "pocket": pocket})


func choose(new_character: String, new_pocket: String) -> void:
	character = new_character
	pocket = new_pocket
	Settings.set_value("player", "character", character)
	Settings.set_value("player", "pocket", pocket)
	Net.send(1, "choose", {"character": character, "pocket": pocket})


func request(kind: String, args: Dictionary = {}) -> void:
	Net.send(1, "req", {"kind": kind, "args": args})


func send_move(position: Vector3, yaw: float) -> void:
	Net.send(1, "pos", {"pos": position, "yaw": yaw}, false)


func phase() -> int:
	return state.get("match", {}).get("phase", MatchSim.Phase.LOBBY)


func _on_message(from: int, type: String, data: Dictionary) -> void:
	if from != 1:
		return
	match type:
		"lobby":
			lobby = data["players"]
			lobby_changed.emit()
		"start":
			in_match = true
			player_count = data["count"]
			state = {}
			mine = {}
			movers = {}
			remotes.clear()
			time = 0.0
			match_started.emit(player_count, data["spawns"].get(my_id(), Vector3.ZERO))
		"state":
			_apply(data)
		"private":
			mine = data
			state_changed.emit()
		"move":
			_on_move(data)
		"event":
			game_event.emit(data["type"], data["data"])
		"reject":
			rejected.emit(data["kind"], data["reason"])
		"correct":
			corrected.emit(data["pos"])
		"refused":
			refused.emit(data["reason"])


func _apply(data: Dictionary) -> void:
	revision = data["rev"]
	time = maxf(time, data["time"])
	var sections: Dictionary = data["sections"]
	for section: String in StateBuilder.SECTIONS:
		if sections.has(section):
			state[section] = sections[section]
	if log_hashes and state.size() == StateBuilder.SECTIONS.size():
		Log.info("HASH %d %d" % [revision, state_hash()])
	state_changed.emit()


func state_hash() -> int:
	var ordered: Array = []
	for section: String in StateBuilder.SECTIONS:
		ordered.append(state.get(section))
	return hash(var_to_bytes(ordered))


func _on_move(data: Dictionary) -> void:
	var host_time: float = data["time"]
	if absf(host_time - time) > 0.25:
		time = host_time
	else:
		time = lerpf(time, host_time, 0.1)
	movers = data
	for peer: int in data["players"]:
		if peer == my_id():
			continue
		if not remotes.has(peer):
			remotes[peer] = InterpBuffer.new()
		(remotes[peer] as InterpBuffer).add(host_time, data["players"][peer][0], data["players"][peer][1])
