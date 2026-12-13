# The only way to trigger motion, sound and rumble: Feedback.play(&"event", position).
# Local, cosmetic. Sounds come from tools/audio/generate_sounds.py (task 2.17).
extends Node

signal played(event: StringName, position: Vector3)

const SFX_DIR: String = "res://assets/audio/sfx/"
## Event name -> sound file name. Events not listed here are silent.
## ui_click and ui_focus are not game events: buttons play them.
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
	&"ui_click": &"ui_click",
	&"ui_focus": &"ui_focus",
	&"rush_start": &"rush_start",
	&"card_draw": &"card_draw",
	&"card_play": &"card_play",
	&"card_offer": &"card_draw",
	&"income": &"deposit",
	&"discard": &"card_play",
	&"action_start": &"action_start",
	&"grapple": &"grapple",
	&"zip": &"zip",
	&"smoke": &"smoke",
	&"dart_fire": &"dart_fire",
	&"dart_hit": &"dart_hit",
	&"trap_set": &"trap_set",
	&"splash": &"splash",
	&"drop_incoming": &"drop_incoming",
	&"drop_landed": &"drop_landed",
	&"drop_taken": &"drop_taken",
	&"debt": &"debt",
	&"tax_day": &"tax_day",
	&"collector": &"collector",
	&"collector_failed": &"collector_failed",
	&"tackle_start": &"tackle_start",
	&"deed_taken": &"deed_taken",
	&"deed_banked": &"deed_banked",
	&"deed_returned": &"deed_returned",
	&"swapped": &"swapped",
	&"big_job": &"big_job",
	&"sudden_death": &"sudden_death",
	&"match_start": &"match_start",
	&"player_back": &"player_back",
	&"trap_triggered": &"glue",
	&"toll_paid": &"toll",
	&"knocked_down": &"knockdown",
	&"match_over": &"match_end",
	&"player_dropped": &"player_away",
	&"player_left": &"player_away",
}
## Heard at full volume by everyone who receives the event, wherever it happened.
const EVERYWHERE: Array[StringName] = [&"street_complete", &"alarm", &"rush_start", &"big_job",
		&"drop_incoming", &"sudden_death", &"match_start", &"match_end"]
## The same sound does not restart within this time (alarm_trip and owner_alert arrive together).
const COOLDOWN_MS: int = 80
const HEARING_RANGE_M: float = 60.0
const MUSIC: String = "res://assets/audio/music/loop.wav"
## The music sits well under the effects.
const MUSIC_LEVEL: float = 0.45
const DEFAULT_MUSIC: float = 0.6

var _streams: Dictionary[StringName, AudioStream] = {}
var _last_ms: Dictionary[StringName, int] = {}
var _music: AudioStreamPlayer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	get_tree().node_added.connect(_on_node_added)
	if not ResourceLoader.exists(MUSIC):
		return
	var stream: AudioStreamWAV = load(MUSIC) as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	add_child(_music)
	Settings.changed.connect(func(section: String, key: String) -> void:
		if section == "audio" and key == "music":
			_set_music_level())
	_set_music_level()
	_music.play()


## Every button in the game gets a soft click and focus sound.
func _on_node_added(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	# A node that is moved in the tree is added again.
	if button == null or button.has_meta(&"ui_sounds"):
		return
	button.set_meta(&"ui_sounds", true)
	button.pressed.connect(_sound.bind(&"ui_click", Vector3.ZERO))
	button.focus_entered.connect(_on_button_focus)


func _on_button_focus() -> void:
	# A mouse press focuses the button just before it clicks: one sound is enough.
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_sound(&"ui_focus", Vector3.ZERO)


func _set_music_level() -> void:
	var level: float = clampf(float(Settings.get_value("audio", "music", DEFAULT_MUSIC)), 0.0, 1.0)
	_music.volume_db = linear_to_db(maxf(level * MUSIC_LEVEL, 0.0001))


## A zero position plays a non-positional sound.
func play(event: StringName, position: Vector3 = Vector3.ZERO) -> void:
	played.emit(event, position)
	_sound(event, position)


func event(type: String, data: Dictionary, me: int) -> void:
	var event_name: StringName = StringName(type)
	var position: Vector3 = data.get("pos", Vector3.ZERO)
	played.emit(event_name, position)
	# What happens to the local player is not positional.
	var mine: bool = false
	for key: String in ["player", "target", "from", "to"]:
		mine = mine or data.get(key, 0) == me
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
		# Menus stay audible while the game is paused.
		flat.process_mode = Node.PROCESS_MODE_ALWAYS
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
