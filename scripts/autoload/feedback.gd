# The only way to trigger motion, sound and rumble: Feedback.play(&"event", position).
# Also the character noises. The music is in scripts/audio/band.gd.
# Local, cosmetic. Audio comes from tools/audio/.
extends Node

signal played(event: StringName, position: Vector3)

const SFX_DIR: String = "res://assets/audio/sfx/"
## Event name -> sound file name. Events not listed here are silent.
## ui_click and ui_focus are not game events: buttons play them.
const SOUNDS: Dictionary[StringName, StringName] = {
	&"ui_click": &"ui_click", &"ui_focus": &"ui_focus", &"countdown_tick": &"countdown_tick",
	&"match_start": &"match_start", &"day_start": &"day_start", &"last_call": &"last_call",
	&"payday": &"payday_start", &"coin_tick": &"coin_tick", &"coin_shower": &"coin_shower",
	&"empty_street": &"house_sigh", &"rank_up": &"rank_up", &"gift": &"rank_up",
	&"match_win": &"win", &"match_lose": &"lose",
	&"tower_warning": &"tower_warning", &"tower_fall": &"tower_fall", &"tower_landed": &"tower_land",
	&"grab": &"grab", &"picked_up": &"grab", &"uprooted": &"uproot_pop", &"uprooted_gold": &"uproot_gold",
	&"settled": &"lot_snap", &"put_down": &"house_land", &"hopped": &"swap_hop",
	&"house_dropped": &"house_land", &"thrown": &"house_throw", &"house_landed": &"house_land",
	&"house_splash": &"splash", &"fake_burst": &"glitter_burst",
	&"set_complete": &"set_complete", &"set_lost": &"house_whimper", &"robbed": &"owner_alert",
	&"tackle_start": &"tackle_start", &"tackle_hit": &"tackle_hit", &"tackle_miss": &"tackle_miss",
	&"knocked_down": &"knockdown", &"get_up": &"get_up", &"stuck": &"stuck", &"splash": &"splash",
	&"hit": &"wobble_hit", &"hit_marker": &"hit_marker", &"pouch_burst": &"pouch_burst",
	&"mailbox_open": &"mailbox_open", &"got_card": &"card_draw", &"hooked": &"tackle_hit",
	&"nope_bounce": &"nope_bounce",
	&"card_hook": &"card_hook", &"card_skates": &"card_skates", &"card_glue": &"card_glue",
	&"card_fake_house": &"card_fake", &"card_smoke": &"card_smoke", &"card_shutters": &"card_shutters",
	&"card_nope": &"card_nope", &"card_deal_breaker": &"card_dealbreaker",
	&"shot_oinkers": &"gun_oinkers", &"shot_vaultie": &"gun_vaultie",
	&"shot_sackett": &"gun_sackett", &"shot_ching": &"gun_ching",
	&"reload_oinkers": &"reload_oinkers", &"reload_vaultie": &"reload_vaultie",
	&"reload_sackett": &"reload_sackett", &"reload_ching": &"reload_ching",
	&"oinkers_step": &"oinkers_step", &"oinkers_oink": &"oinkers_oink", &"oinkers_down": &"oinkers_down",
	&"vaultie_step": &"vaultie_step", &"vaultie_down": &"vaultie_down",
	&"sackett_step": &"sackett_step", &"sackett_down": &"sackett_down",
	&"ching_step": &"ching_step", &"ching_down": &"ching_down",
	&"player_dropped": &"player_away", &"player_left": &"player_away", &"player_back": &"player_back",
}
## Heard at full volume by everyone who receives the event, wherever it happened.
const EVERYWHERE: Array[StringName] = [&"match_start", &"day_start", &"last_call", &"payday_start",
		&"tower_warning", &"tower_land", &"set_complete", &"win", &"lose"]
## The same sound does not restart within this time.
const COOLDOWN_MS: int = 60
const HEARING_RANGE_M: float = 55.0
const Band := preload("res://scripts/audio/band.gd")
## Heard all the time: never twice at exactly the same pitch.
const VARIED: Array[StringName] = [&"oinkers_step", &"vaultie_step", &"sackett_step", &"ching_step", &"oinkers_oink",
		&"gun_oinkers", &"gun_vaultie", &"gun_sackett", &"gun_ching", &"wobble_hit", &"house_land", &"grab", &"coin_tick",
		&"tackle_hit", &"knockdown", &"ui_click", &"get_up"]
const VARY: float = 0.07
## Ground covered between two step noises.
const STRIDE_M: float = 1.6
## Further than this in one frame is a teleport, not a step.
const JUMP_M: float = 2.0
## Oinkers oinks once in this many steps.
const OINK_EVERY: int = 9

var _streams: Dictionary[StringName, AudioStream] = {}
var _last_ms: Dictionary[StringName, int] = {}
var _band: Band
## Per player: where they were, ground covered since the last step, steps taken, knocked down.
var _movers: Dictionary[int, Dictionary] = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	# Many loud things at once must not crackle.
	var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	_band = Band.new()
	add_child(_band)


func _process(_delta: float) -> void:
	_update_match()


## Things the host sends no event for: steps, getting up and falling over.
func _update_match() -> void:
	var session: ClientSession = Game.session
	var view: MatchView = Game.view
	if session == null or not is_instance_valid(view) or session.state.size() < StateBuilder.SECTIONS.size():
		_movers.clear()
		return
	var players: Dictionary = session.state["players"]
	for peer: int in players:
		var mine: bool = peer == session.my_id()
		var at: Vector3 = view.position_of(peer)
		if at != Vector3.INF:
			_follow(peer, players[peer], at, mine, session.time)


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
	if down != bool(mover["down"]):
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
	_sound(event, position)


func event(type: String, data: Dictionary, me: int) -> void:
	var who: int = data.get("player", 0)
	var at: Vector3 = data.get("pos", Vector3.ZERO)
	if at == Vector3.ZERO and who != 0 and is_instance_valid(Game.view):
		at = Game.view.position_of(who)
		at = Vector3.ZERO if at == Vector3.INF else at
	played.emit(StringName(type), at)
	# Our own shots were heard when we pulled the trigger.
	if type.begins_with("shot_") and who == me:
		return
	var heard: StringName = StringName(type)
	# The same event can be good or bad news, depending on who hears it.
	match type:
		"match_over":
			heard = &"match_win" if (data.get("winners", []) as Array).has(me) else &"match_lose"
		"uprooted":
			if data["owner"] == me:
				_sound(&"robbed", Vector3.ZERO)
			if data["golden"]:
				heard = &"uprooted_gold"
		"set_broken":
			if who != me:
				return
			heard = &"set_lost"
		"set_complete":
			# Somebody else's set is worth a smaller noise.
			if who != me:
				heard = &"rank_up"
		"hit":
			# The shooter hears a tick; the one who was hit hears the wobble.
			if who == me or data["target"] != me:
				return
	var mine: bool = who == me or data.get("target", 0) == me
	_sound(heard, Vector3.ZERO if mine else at)


## One sound at another pitch, for counting up.
func play_pitched(event_name: StringName, pitch: float) -> void:
	var stream: AudioStream = _stream(SOUNDS.get(event_name, event_name))
	if stream == null or DisplayServer.get_name() == "headless":
		return
	var flat: AudioStreamPlayer = AudioStreamPlayer.new()
	flat.stream = stream
	flat.pitch_scale = pitch
	flat.bus = _bus(&"SFX")
	flat.finished.connect(flat.queue_free)
	add_child(flat)
	flat.play()


## A sound that repeats until it is stopped (snoring, screaming). Null when there is none.
func looped(sound: StringName) -> AudioStream:
	var key: StringName = StringName(sound + "#")
	if not _streams.has(key):
		var found: AudioStreamWAV = _stream(sound) as AudioStreamWAV
		if found == null:
			return null
		var endless: AudioStreamWAV = found.duplicate() as AudioStreamWAV
		endless.loop_mode = AudioStreamWAV.LOOP_FORWARD
		endless.loop_end = int(found.get_length() * found.mix_rate)
		_streams[key] = endless
	return _streams[key]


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
	var pitch: float = randf_range(1.0 - VARY, 1.0 + VARY) if VARIED.has(sound) else 1.0
	if EVERYWHERE.has(sound) or sound == &"owner_alert":
		_band.duck()
	if position == Vector3.ZERO or EVERYWHERE.has(sound):
		var flat: AudioStreamPlayer = AudioStreamPlayer.new()
		flat.stream = stream
		flat.pitch_scale = pitch
		flat.bus = _bus(&"UI" if String(sound).begins_with("ui_") else &"SFX")
		flat.finished.connect(flat.queue_free)
		# Menus stay audible while the game is paused.
		flat.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(flat)
		flat.play()
	else:
		var spatial: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		spatial.stream = stream
		spatial.pitch_scale = pitch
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
