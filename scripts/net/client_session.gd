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

const Social := preload("res://scripts/net/social.gd")
const PROFILE_PATH: String = "res://scripts/meta/profile.gd"
const VOICE_PATH: String = "res://scripts/voice/voice_chat.gd"

var lobby: Dictionary = {}
## The waiting room rather than a match.
var warmup: bool = false
## True when we arrived during a match: we see it, but only play in the next one.
var watching: bool = false
## Names of muted players, which are not shown on this computer.
var _hidden: Dictionary = {}
var state: Dictionary = {}
var mine: Dictionary = {}
## Where the shots in the air are.
var shots: PackedVector3Array = []
var remotes: Dictionary = {}
var character: String = "oinkers"
var revision: int = 0
var player_count: int = 2
var in_match: bool = false
## Host clock, as estimated here.
var time: float = 0.0
var log_hashes: bool = false


func _ready() -> void:
	Net.message.connect(_on_message)
	character = Settings.get_value("player", "character", "oinkers")


func _process(delta: float) -> void:
	if in_match:
		time += delta


func my_id() -> int:
	return Net.my_id()


func me() -> Dictionary:
	return state.get("players", {}).get(my_id(), {})


func hello(player_name: String, token: String) -> void:
	Net.send(1, "hello", {"name": player_name, "token": token, "character": character,
			"look": _look()})


func choose(new_character: String) -> void:
	character = new_character
	Settings.set_value("player", "character", character)
	Net.send(1, "choose", {"character": character, "look": _look()})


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
			_hide_muted()
			lobby_changed.emit()
		"start":
			in_match = true
			warmup = data["warmup"]
			watching = data["watching"]
			player_count = data["count"]
			state = {}
			mine = {}
			shots = []
			remotes.clear()
			time = 0.0
			match_started.emit(player_count, data["spawn"])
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
	StateBuilder.apply(state, data)
	if not _hidden.is_empty() and state.has("players"):
		_scrub(state["players"])
	if log_hashes and state.size() == StateBuilder.SECTIONS.size():
		Log.info("HASH %d %d" % [revision, state_hash()])
	state_changed.emit()


func state_hash() -> int:
	var ordered: Array = []
	for section: String in StateBuilder.SECTIONS:
		ordered.append(state.get(section))
	return hash(var_to_bytes(ordered))


func _on_move(data: Dictionary) -> void:
	var host_time: float = data["t"]
	if absf(host_time - time) > 0.25:
		time = host_time
	else:
		time = lerpf(time, host_time, 0.1)
	shots = data.get("s", PackedVector3Array())
	var at: PackedFloat32Array = data["a"]
	for index: int in (data["p"] as PackedInt32Array).size():
		var peer: int = data["p"][index]
		if peer == my_id():
			continue
		var base: int = index * 4
		if not remotes.has(peer):
			remotes[peer] = InterpBuffer.new()
		(remotes[peer] as InterpBuffer).add(host_time, Vector3(at[base], at[base + 1], at[base + 2]), at[base + 3])


## Houses standing on one street as [id, house], in lot order. The owner's own fakes are marked.
func street(slot: int) -> Array:
	var houses: Dictionary = state.get("houses", {})
	var found: Array = Houses.on_street(houses, slot)
	for entry: Array in found:
		if mine.get("fakes", []).has(entry[0]):
			entry[1] = (entry[1] as Dictionary).merged({"fake": true})
	return found


func rent_factor() -> int:
	return int(state.get("match", {}).get("rent", 1))


## Peer ids, richest first, by coins.
func ranking() -> Array:
	var players: Dictionary = state.get("players", {})
	var order: Array = players.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		if players[a]["coins"] != players[b]["coins"]:
			return players[a]["coins"] > players[b]["coins"]
		return players[a]["slot"] < players[b]["slot"])
	return order
