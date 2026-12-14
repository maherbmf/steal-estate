# The music and the sound of the town at night. One tune plays through the day in three layers that
# fade in and out with what happens to you: base, melody, and heat while a theft is going on.
# Local, cosmetic. The files come from tools/audio/generate_music.py.
extends Node

const DIR: String = "res://assets/audio/music/%s.ogg"
const TRACKS: Array[StringName] = [&"menu", &"match", &"rush", &"payday", &"results"]
const LAYERS: Array[String] = ["match_base", "match_lead", "match_heat"]
enum Layer { BASE, LEAD, HEAT }
const DEFAULT_LEVEL: float = 0.6
const CROSSFADE_S: float = 0.9
## A big moment is worth a quieter band, for this long.
const DUCK_DB: float = -7.0
const DUCK_BACK_S: float = 1.6
## On the first day the melody plays every other time round.
const TUNE_S: float = 71.1
const SILENT_DB: float = -60.0

var _players: Dictionary[StringName, AudioStreamPlayer] = {}
var _weights: Dictionary[StringName, float] = {}
var _layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
var _layer_now: Array[float] = [1.0, 0.0, 0.0]
var _town: AudioStreamPlayer
var _duck: float = 0.0
## How long the day tune has been playing.
var _played: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layers.stream_count = LAYERS.size()
	for index: int in LAYERS.size():
		_layers.set_sync_stream(index, _endless(LAYERS[index]))
		_layers.set_sync_stream_volume(index, linear_to_db(maxf(_layer_now[index], 0.001)))
	for track: StringName in TRACKS:
		_players[track] = _player(_layers if track == &"match" else _endless(track), &"Music")
		_weights[track] = 0.0
	_town = _player(_endless("city"), &"SFX")
	_town.play()


func _player(stream: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	add_child(player)
	return player


static func _endless(track: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(DIR % track) as AudioStreamOggVorbis
	stream.loop = true
	return stream


## Something important is being said: the band makes room.
func duck() -> void:
	_duck = 1.0


func _process(delta: float) -> void:
	_duck = move_toward(_duck, 0.0, delta / DUCK_BACK_S)
	var wanted: StringName = _wanted()
	var level: float = clampf(float(Settings.get_value("audio", "music", DEFAULT_LEVEL)), 0.0, 1.0)
	for track: StringName in _players:
		var player: AudioStreamPlayer = _players[track]
		_weights[track] = move_toward(_weights[track], 1.0 if track == wanted else 0.0, delta / CROSSFADE_S)
		if _weights[track] <= 0.0:
			player.stop()
			continue
		# Equal power: no dip in the middle of a change.
		player.volume_db = linear_to_db(maxf(level * sin(_weights[track] * PI * 0.5), 0.0001)) + DUCK_DB * smoothstep(0.0, 0.6, _duck)
		if not player.playing:
			player.play()
	if _players[&"match"].playing:
		_played += delta
		_blend(delta)
	else:
		_played = 0.0


func _blend(delta: float) -> void:
	var aims: Array[float] = [1.0, 1.0 if _melody() else 0.0, 1.0 if _heat() else 0.0]
	for layer: int in aims.size():
		# Heat arrives at once and leaves slowly.
		var speed: float = 2.5 if layer == Layer.HEAT and aims[layer] > 0.0 else 0.4
		_layer_now[layer] = move_toward(_layer_now[layer], aims[layer], delta * speed)
		_layers.set_sync_stream_volume(layer, maxf(linear_to_db(maxf(_layer_now[layer], 0.001)), SILENT_DB))


## Which track fits what is on screen.
func _wanted() -> StringName:
	if Game.state == Game.State.RESULTS:
		return &"results"
	if Game.state != Game.State.MATCH or Game.session == null:
		return &"menu"
	var phase: int = Game.session.phase()
	if phase == MatchSim.Phase.PAYDAY:
		return &"payday"
	if phase == MatchSim.Phase.DAY and float(Game.session.state["match"]["ends"]) - Game.session.time \
			< Rules.f(&"match.last_call_s"):
		return &"rush"
	return &"match"


func _melody() -> bool:
	if Game.session == null or not Game.session.state.has("match"):
		return false
	return int(Game.session.state["match"]["day"]) > 1 or fmod(_played, TUNE_S * 2.0) >= TUNE_S \
			or Game.session.phase() == MatchSim.Phase.WARMUP


## You are running with somebody's shop, or somebody is after one of yours.
func _heat() -> bool:
	var session: ClientSession = Game.session
	if session == null or session.state.size() < StateBuilder.SECTIONS.size() or session.me().is_empty():
		return false
	if not (session.mine.get("stolen", []) as Array).is_empty():
		return true
	var me: Dictionary = session.me()
	if not (me["action"] as Dictionary).is_empty() and me["action"]["rob"]:
		return true
	if me["carrying"] != 0 and (session.state["houses"].get(me["carrying"], {}) as Dictionary).has("quiet"):
		return true
	var players: Dictionary = session.state["players"]
	for peer: int in players:
		var action: Dictionary = players[peer]["action"]
		if not action.is_empty() and action["rob"] \
				and session.state["houses"].get(action["house"], {}).get("slot", -1) == me["slot"]:
			return true
	return false
