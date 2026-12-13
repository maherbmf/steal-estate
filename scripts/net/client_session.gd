# Every machine, host included: the copy of the match this player can see, and the calls the
# UI (or a test pilot) makes to act. It never changes the game itself; it asks the host.
class_name ClientSession
extends Node

signal lobby_changed
signal board_changed
signal match_started(count: int, spawn: Vector3)
signal state_changed
signal game_event(type: String, data: Dictionary)
signal rejected(kind: String, reason: String)
signal corrected(position: Vector3)
signal refused(reason: String)

const Social := preload("res://scripts/net/social.gd")
const PROFILE_PATH: String = "res://scripts/meta/profile.gd"
const VOICE_PATH: String = "res://scripts/voice/voice_chat.gd"

var lobby: Dictionary = {}
## The host's picks: {cards, city, modifier}.
var options: Dictionary = {}
## True while we watch a running match from the lobby; `board` is its score.
var running: bool = false
var board: Dictionary = {}
var city: String = ""
## Peer id -> cosmetics dictionary.
var looks: Dictionary = {}
## Names of muted players, which are not shown on this computer.
var _hidden: Dictionary = {}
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
	Net.send(1, "hello", {"name": player_name, "token": token, "character": character, "pocket": pocket,
			"look": _look()})


func choose(new_character: String, new_pocket: String) -> void:
	character = new_character
	pocket = new_pocket
	Settings.set_value("player", "character", character)
	Settings.set_value("player", "pocket", pocket)
	Net.send(1, "choose", {"character": character, "pocket": pocket, "look": _look()})


func _look() -> Dictionary:
	if not ResourceLoader.exists(PROFILE_PATH):
		return {}
	var found: Variant = load(PROFILE_PATH).call("look")
	return found if found is Dictionary else {}


## Mutes or unmutes someone in the lobby list, on this computer only.
func set_muted(peer: int, on: bool) -> void:
	if not lobby.has(peer):
		return
	var entry: Dictionary = lobby[peer]
	Social.set_muted(entry.get("real_name", entry["name"]), entry.get("sid", 0), on)
	_hide_muted()
	_voice_mute(peer, on)
	lobby_changed.emit()


## Voice has its own list, by peer id: keep it in step with ours.
func _voice_mute(peer: int, on: bool) -> void:
	if not ResourceLoader.exists(VOICE_PATH):
		return
	var voice: Script = load(VOICE_PATH)
	var silenced: Dictionary = voice.get("muted")
	if on:
		silenced[peer] = true
	else:
		silenced.erase(peer)


func _hide_muted() -> void:
	_hidden.clear()
	for peer: int in lobby:
		var entry: Dictionary = lobby[peer]
		var real: String = entry.get("real_name", entry["name"])
		entry["real_name"] = real
		entry["muted"] = peer != my_id() and Social.is_muted(real, entry.get("sid", 0))
		entry["name"] = Social.HIDDEN_NAME if entry["muted"] else real
		if entry["muted"]:
			_hidden[real] = true
			_voice_mute(peer, true)


## Replaces muted names anywhere in what the host sent. Changes `value`: pass a copy.
func _scrub(value: Variant) -> Variant:
	if value is String and _hidden.has(value):
		return Social.HIDDEN_NAME
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _scrub(value[key])
	elif value is Array:
		for index: int in (value as Array).size():
			value[index] = _scrub(value[index])
	return value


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
			# A copy: on the host these are the host's own dictionaries.
			lobby = (data["players"] as Dictionary).duplicate(true)
			options = (data.get("options", {}) as Dictionary).duplicate(true)
			running = data.get("running", false)
			_hide_muted()
			lobby_changed.emit()
		"board":
			board = data if _hidden.is_empty() else _scrub(data.duplicate(true))
			board_changed.emit()
		"start":
			in_match = true
			running = false
			city = data.get("city", "")
			looks = data.get("looks", {})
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
			game_event.emit(data["type"],
					data["data"] if _hidden.is_empty() else _scrub((data["data"] as Dictionary).duplicate(true)))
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
			if section == "players" and not _hidden.is_empty():
				state[section] = _scrub(sections[section].duplicate(true))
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
