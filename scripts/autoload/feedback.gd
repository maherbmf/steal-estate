# The only way to trigger motion, sound and rumble: Feedback.play(&"event", position).
# Local, cosmetic. Sounds come from tools/audio/generate_sounds.py (task 2.17).
extends Node

signal played(event: StringName, position: Vector3)

const SFX_DIR: String = "res://assets/audio/sfx/"
## Event name -> sound file name. Events not listed here are silent.
const SOUNDS: Dictionary[StringName, StringName] = {
	&"claim_done": &"claim_done",
	&"street_complete": &"street_complete",
	&"cash_pickup": &"cash_pickup",
	&"deposit": &"deposit",
	&"crack_hit": &"crack_hit",
	&"crack_miss": &"crack_miss",
	&"crack_success": &"crack_success",
	&"alarm": &"alarm",
	&"alarm_trip": &"alarm",
	&"owner_alert": &"alarm",
	&"tackle_hit": &"tackle_hit",
	&"rush_start": &"rush_start",
}
## Heard at full volume by everyone who receives the event, wherever it happened.
const EVERYWHERE: Array[StringName] = [&"street_complete", &"alarm", &"rush_start"]
## The same sound does not restart within this time (alarm_trip and owner_alert arrive together).
const COOLDOWN_MS: int = 80
const HEARING_RANGE_M: float = 60.0

var _streams: Dictionary[StringName, AudioStream] = {}
var _last_ms: Dictionary[StringName, int] = {}


## A zero position plays a non-positional sound.
func play(event: StringName, position: Vector3 = Vector3.ZERO) -> void:
	played.emit(event, position)
	_sound(event, position)


func event(type: String, data: Dictionary, me: int) -> void:
	var event_name: StringName = StringName(type)
	var position: Vector3 = data.get("pos", Vector3.ZERO)
	played.emit(event_name, position)
	# What happens to the local player is not positional.
	var mine: bool = data.get("player", 0) == me or data.get("target", 0) == me
	_sound(event_name, Vector3.ZERO if mine else position)


func _sound(event_name: StringName, position: Vector3) -> void:
	# Headless runs (tests, bots) have no one listening.
	if not SOUNDS.has(event_name) or DisplayServer.get_name() == "headless":
		return
	var sound: StringName = SOUNDS[event_name]
	var now: int = Time.get_ticks_msec()
	if _last_ms.has(sound) and now - _last_ms[sound] < COOLDOWN_MS:
		return
	var stream: AudioStream = _stream(sound)
	if stream == null:
		return
	_last_ms[sound] = now
	if position == Vector3.ZERO or EVERYWHERE.has(sound):
		var flat: AudioStreamPlayer = AudioStreamPlayer.new()
		flat.stream = stream
		flat.finished.connect(flat.queue_free)
		add_child(flat)
		flat.play()
	else:
		var spatial: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		spatial.stream = stream
		spatial.max_distance = HEARING_RANGE_M
		spatial.position = position
		spatial.finished.connect(spatial.queue_free)
		add_child(spatial)
		spatial.play()


## Loaded on first use. Null while the .wav file is missing or not imported yet.
func _stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		var path: String = SFX_DIR + sound + ".wav"
		if not ResourceLoader.exists(path):
			return null
		_streams[sound] = load(path) as AudioStream
	return _streams[sound]
