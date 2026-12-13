# The only way to trigger motion, sound and rumble: Feedback.play(&"event", position).
# Also plays the adaptive music, the character noises and the radio announcer stings.
# Local, cosmetic. Audio comes from tools/audio/ (task 2.17).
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
	&"owner_alert": &"owner_alert",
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
	&"shot_oinkers": &"gun_oinkers",
	&"shot_vaultie": &"gun_vaultie",
	&"shot_sackett": &"gun_sackett",
	&"shot_ching": &"gun_ching",
	&"reload_oinkers": &"reload_oinkers",
	&"reload_vaultie": &"reload_vaultie",
	&"reload_sackett": &"reload_sackett",
	&"reload_ching": &"reload_ching",
	&"pouch_burst": &"pouch_burst",
	&"hit_marker": &"hit_marker",
	&"killed": &"knockdown",
	&"respawn": &"get_up",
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
	&"toll_received": &"toll_received",
	&"crack_tick": &"crack_tick",
	&"get_up": &"get_up",
	&"countdown_tick": &"countdown_tick",
	&"knocked_down": &"knockdown",
	&"match_win": &"win",
	&"match_lose": &"lose",
	&"oinkers_step": &"oinkers_step",
	&"oinkers_oink": &"oinkers_oink",
	&"oinkers_down": &"oinkers_down",
	&"vaultie_step": &"vaultie_step",
	&"vaultie_down": &"vaultie_down",
	&"sackett_step": &"sackett_step",
	&"sackett_down": &"sackett_down",
	&"ching_step": &"ching_step",
	&"ching_down": &"ching_down",
	&"player_dropped": &"player_away",
	&"player_left": &"player_away",
}
## Heard at full volume by everyone who receives the event, wherever it happened.
const EVERYWHERE: Array[StringName] = [&"street_complete", &"alarm", &"rush_start", &"big_job",
		&"drop_incoming", &"sudden_death", &"match_start", &"win", &"lose"]
## The same sound does not restart within this time (alarm_trip and owner_alert arrive together).
const COOLDOWN_MS: int = 80
const HEARING_RANGE_M: float = 60.0
const MUSIC_DIR: String = "res://assets/audio/music/"
const TRACKS: Array[StringName] = [&"menu", &"loop", &"rush", &"results"]
## The music sits well under the effects.
const MUSIC_LEVEL: float = 0.45
const DEFAULT_MUSIC: float = 0.6
const CROSSFADE_S: float = 1.2
## Music level while the announcer is on the air.
const DUCK: float = 0.5
## Event name -> [radio sting, seconds to wait so the event's own sound is heard first].
const ANNOUNCEMENTS: Dictionary[StringName, Array] = {
	&"alarm_trip": [&"announce_breakin", 0.9],
	&"street_complete": [&"announce_street", 1.0],
	&"big_job": [&"announce_bigjob", 0.7],
	&"drop_incoming": [&"announce_drop", 0.8],
	&"rush_start": [&"announce_rush", 0.9],
	&"countdown": [&"announce_countdown", 0.0],
	&"match_over": [&"announce_winner", 1.3],
}
const COUNTDOWN_S: int = 10
## Ground covered between two step noises.
const STRIDE_M: float = 1.6
## Further than this in one frame is a teleport, not a step.
const JUMP_M: float = 2.0
## Oinkers oinks once in this many steps.
const OINK_EVERY: int = 9
const CRACK_TICK_MS: int = 220

var _streams: Dictionary[StringName, AudioStream] = {}
var _last_ms: Dictionary[StringName, int] = {}
var _tracks: Dictionary[StringName, AudioStreamPlayer] = {}
var _weights: Dictionary[StringName, float] = {}
var _announcer: AudioStreamPlayer
var _pending: StringName = &""
var _pending_in: float = 0.0
## Per player: where they were, ground covered since the last step, steps taken, knocked down.
var _movers: Dictionary[int, Dictionary] = {}
var _counted: int = 0
var _ticked_ms: int = 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	_announcer = AudioStreamPlayer.new()
	add_child(_announcer)
	for track: StringName in TRACKS:
		var path: String = MUSIC_DIR + track + ".wav"
		if not ResourceLoader.exists(path):
			continue
		var stream: AudioStreamWAV = load(path) as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = stream
		add_child(player)
		_tracks[track] = player
		_weights[track] = 0.0


func _process(delta: float) -> void:
	_update_music(delta)
	_update_announcer(delta)
	_update_match()


## Which track fits what is on screen. A missing track leaves the match loop or silence.
func _wanted_track() -> StringName:
	if Game.state == Game.State.RESULTS:
		return &"results"
	if Game.state != Game.State.MATCH or Game.session == null:
		return &"menu"
	var phase: int = Game.session.phase()
	var rushing: bool = phase == MatchSim.Phase.RUSH or phase == MatchSim.Phase.SUDDEN
	return &"rush" if rushing and _tracks.has(&"rush") else &"loop"


func _update_music(delta: float) -> void:
	var wanted: StringName = _wanted_track()
	var level: float = clampf(float(Settings.get_value("audio", "music", DEFAULT_MUSIC)), 0.0, 1.0) \
			* MUSIC_LEVEL * (DUCK if _announcer.playing else 1.0)
	for track: StringName in _tracks:
		var player: AudioStreamPlayer = _tracks[track]
		_weights[track] = move_toward(_weights[track], 1.0 if track == wanted else 0.0, delta / CROSSFADE_S)
		if _weights[track] <= 0.0:
			player.stop()
			continue
		player.volume_db = linear_to_db(maxf(level * _weights[track], 0.0001))
		if not player.playing:
			player.bus = _bus(&"Music")
			player.play()


func _announce(event_name: StringName) -> void:
	if DisplayServer.get_name() == "headless" or not ANNOUNCEMENTS.has(event_name) \
			or not bool(Settings.get_value("announcer", "voice", true)):
		return
	if event_name == &"drop_incoming" and not Rules.b(&"comeback.announce_drops"):
		return
	_pending = ANNOUNCEMENTS[event_name][0]
	_pending_in = ANNOUNCEMENTS[event_name][1]


func _update_announcer(delta: float) -> void:
	if _pending.is_empty():
		return
	_pending_in -= delta
	if _pending_in > 0.0:
		return
	var stream: AudioStream = _stream(_pending)
	_pending = &""
	if stream != null:
		_announcer.stream = stream
		_announcer.bus = _bus(&"Announcer")
		_announcer.play()


## Things the host sends no event for: steps, getting up, the dial and the last seconds.
func _update_match() -> void:
	var session: ClientSession = Game.session
	var view: MatchView = Game.view
	if Game.state != Game.State.MATCH or session == null or not is_instance_valid(view) \
			or session.state.size() < StateBuilder.SECTIONS.size():
		_movers.clear()
		_counted = 0
		return
	var now: int = Time.get_ticks_msec()
	var safe: Dictionary = session.mine.get("safe", {})
	# The listen lock is solved by ear, so no ticking over its click.
	if not safe.is_empty() and str(safe.get("kind", "")) != "listen" and now - _ticked_ms >= CRACK_TICK_MS:
		_ticked_ms = now
		play(&"crack_tick")
	var left: int = ceili(session.state["match"]["ends"] - session.time)
	if session.phase() == MatchSim.Phase.RUSH and left > 0 and left <= COUNTDOWN_S and left != _counted:
		if _counted == 0:
			_announce(&"countdown")
		_counted = left
		play(&"countdown_tick")
	var players: Dictionary = session.state["players"]
	for peer: int in players:
		var mine: bool = peer == session.my_id()
		var body: Node3D = view.player if mine else view.avatars.get(peer) as Node3D
		if body != null:
			_follow(peer, players[peer], body.global_position, mine, session.time)


func _follow(peer: int, info: Dictionary, at: Vector3, mine: bool, time: float) -> void:
	var down: bool = time < info["down"]
	if not _movers.has(peer):
		_movers[peer] = {"at": at, "walked": 0.0, "steps": 0, "down": down}
		return
	var mover: Dictionary = _movers[peer]
	var moved: Vector3 = at - (mover["at"] as Vector3)
	mover["at"] = at
	if not info["connected"]:
		return
	var character: String = info["character"]
	# Your own noises are not positional.
	var where: Vector3 = Vector3.ZERO if mine else at
	if down != mover["down"]:
		mover["down"] = down
		play(StringName(character + "_down") if down else &"get_up", where)
	var flat: float = Vector2(moved.x, moved.z).length()
	# No steps while down, riding, in the air or teleported.
	if down or not info["ride"].is_empty() or absf(moved.y) > 0.05 or flat > JUMP_M:
		return
	mover["walked"] += flat
	if mover["walked"] < STRIDE_M:
		return
	mover["walked"] = 0.0
	mover["steps"] += 1
	var oink: bool = character == "oinkers" and int(mover["steps"]) % OINK_EVERY == 0
	play(StringName(character + ("_oink" if oink else "_step")), where)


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


## A zero position plays a non-positional sound.
func play(event: StringName, position: Vector3 = Vector3.ZERO) -> void:
	played.emit(event, position)
	_announce(event)
	_sound(event, position)


func event(type: String, data: Dictionary, me: int) -> void:
	var event_name: StringName = StringName(type)
	var position: Vector3 = data.get("pos", Vector3.ZERO)
	played.emit(event_name, position)
	_announce(event_name)
	# What happens to the local player is not positional.
	# Our own shots were heard when we pulled the trigger.
	if type.begins_with("shot_") and data.get("player", 0) == me:
		return
	var mine: bool = false
	for key: String in ["player", "target", "from", "to"]:
		mine = mine or data.get(key, 0) == me
	# The same event can be good or bad news, depending on who hears it.
	var heard: StringName = event_name
	if event_name == &"match_over":
		heard = &"match_win" if data.get("winner", 0) == me else &"match_lose"
	elif event_name == &"toll_paid" and data.get("to", 0) == me:
		heard = &"toll_received"
	_sound(heard, Vector3.ZERO if mine else position)


## The named mix bus, or Master if it has not been made.
func _bus(bus: StringName) -> StringName:
	return bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"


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
		flat.bus = _bus(&"UI" if String(sound).begins_with("ui_") else &"SFX")
		flat.finished.connect(flat.queue_free)
		# Menus stay audible while the game is paused.
		flat.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(flat)
		flat.play()
	else:
		var spatial: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		spatial.stream = stream
		spatial.bus = _bus(&"SFX")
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
