# Proximity voice (spec 7.7, 12.6). Off until the player turns it on in the pause menu. The
# microphone is open only while push-to-talk is held with voice on. The host relays packets to
# players who have voice on and stand near the speaker. Nothing is stored.
# Needs the project setting audio/driver/enable_input.
extends Node

const Adpcm := preload("res://scripts/voice/adpcm.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const TALK: StringName = &"push_to_talk"
const RATE: int = 8000
const PACKET: int = 400 # 50 ms
const MAX_BYTES: int = 512
const HEAR_M: float = 30.0
## Host limits: packets a second from one speaker, and how many may speak at once.
const PER_SECOND: int = 25
const SPEAKERS: int = 3
const HOLD_MS: int = 300
const STATE_EVERY_S: float = 5.0

## Players this machine has silenced, kept from match to match.
static var muted: Dictionary = {}

var view: MatchView

var _capturing: bool = false
var _mic_failed: bool = false
var _pcm: PackedFloat32Array = PackedFloat32Array()
var _take_at: float = 0.0
var _coder: Array[int] = [0, 0]
var _players: Dictionary = {}
var _heard: Dictionary = {}
var _listeners: Dictionary = {}
var _speaking: Dictionary = {}
var _counts: Dictionary = {}
var _state_in: float = 0.0
var _panel_layer: CanvasLayer
var _panel: VBoxContainer
var _mic_layer: CanvasLayer


static func enabled() -> bool:
	return bool(Settings.get_value("voice", "enabled", false))


func _ready() -> void:
	if not InputMap.has_action(TALK):
		InputMap.add_action(TALK)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_V
		InputMap.action_add_event(TALK, key)
	_build_ui()
	Net.message.connect(_on_message)


func _exit_tree() -> void:
	_stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_stop()


func _process(delta: float) -> void:
	_state_in -= delta
	if _state_in <= 0.0:
		_state_in = STATE_EVERY_S
		_tell_host()
	var wanted: bool = enabled() and Net.online and view.controls.enabled \
			and Input.is_action_pressed(TALK)
	if not wanted:
		_mic_failed = false
		_stop()
	elif not _capturing and not _mic_failed:
		_start()
	if _capturing:
		_capture()
	_mic_layer.visible = _capturing
	_show_speakers()
	_show_panel()


func _start() -> void:
	if not bool(ProjectSettings.get_setting("audio/driver/enable_input", false)) \
			or AudioServer.set_input_device_active(true) != OK:
		_mic_failed = true
		view.toast("VOICE_NO_MIC")
		return
	_capturing = true
	_pcm.clear()
	_take_at = 0.0
	_coder = [0, 0]


func _stop() -> void:
	if _capturing:
		AudioServer.set_input_device_active(false)
		_capturing = false
		_pcm.clear()


func _capture() -> void:
	var available: int = AudioServer.get_input_frames_available()
	if available <= 0:
		return
	var frames: PackedVector2Array = AudioServer.get_input_frames(available)
	if frames.is_empty():
		return
	# Down to 8 kHz mono, averaging the frames each sample covers.
	var step: float = maxf(AudioServer.get_input_mix_rate() / RATE, 1.0)
	while _take_at < frames.size():
		var from: int = int(_take_at)
		var to: int = mini(maxi(int(_take_at + step), from + 1), frames.size())
		var sum: float = 0.0
		for i: int in range(from, to):
			sum += frames[i].x + frames[i].y
		_pcm.append(sum * 0.5 / (to - from))
		_take_at += step
	_take_at -= frames.size()
	while _pcm.size() >= PACKET:
		Net.send(1, "voice_up", {"d": Adpcm.encode(_pcm.slice(0, PACKET), _coder)}, false)
		_pcm = _pcm.slice(PACKET)


func _tell_host() -> void:
	Net.send(1, "voice_state", {"on": enabled()})


func _on_message(from: int, type: String, data: Dictionary) -> void:
	if type == "voice_state" and Net.is_host():
		_listeners[from] = data.get("on") == true
	elif type == "voice_up" and Net.is_host():
		_relay(from, data.get("d"))
	elif type == "voice_down" and from == 1:
		_play(data.get("from"), data.get("d"))


## Host only.
func _relay(from: int, packet: Variant) -> void:
	var players: Dictionary = view.session.state.get("players", {})
	if not packet is PackedByteArray or (packet as PackedByteArray).size() > MAX_BYTES \
			or not players.has(from) or not players[from]["connected"] \
			or not _listeners.get(from, false):
		return
	var now: int = Time.get_ticks_msec()
	for peer: int in _speaking.keys():
		if now - int(_speaking[peer]) > HOLD_MS:
			_speaking.erase(peer)
	if not _speaking.has(from) and _speaking.size() >= SPEAKERS:
		return
	var count: Array = _counts.get(from, [now, 0])
	if now - int(count[0]) >= 1000:
		count = [now, 0]
	count[1] += 1
	_counts[from] = count
	if count[1] > PER_SECOND:
		return
	_speaking[from] = now
	var origin: Vector3 = view.position_of(from)
	for peer: int in players:
		if peer == from or not players[peer]["connected"] or not _listeners.get(peer, false):
			continue
		var there: Vector3 = view.position_of(peer)
		if origin != Vector3.INF and there != Vector3.INF and origin.distance_to(there) <= HEAR_M:
			Net.send(peer, "voice_down", {"from": from, "d": packet}, false)


func _play(from: Variant, packet: Variant) -> void:
	if not enabled() or not from is int or muted.has(from) or not view.avatars.has(from) \
			or not packet is PackedByteArray or (packet as PackedByteArray).size() > MAX_BYTES:
		return
	var samples: PackedFloat32Array = Adpcm.decode(packet)
	var speaker: AudioStreamPlayer3D = _players.get(from) if is_instance_valid(_players.get(from)) else null
	if speaker == null:
		speaker = AudioStreamPlayer3D.new()
		var stream: AudioStreamGenerator = AudioStreamGenerator.new()
		stream.mix_rate = RATE
		stream.buffer_length = 0.5
		speaker.stream = stream
		speaker.bus = &"Voice" if AudioServer.get_bus_index(&"Voice") >= 0 else &"Master"
		speaker.unit_size = 8.0
		speaker.max_distance = HEAR_M
		speaker.position.y = 1.4
		(view.avatars[from] as Node3D).add_child(speaker)
		_players[from] = speaker
	var fresh: bool = not speaker.playing
	if fresh:
		speaker.play()
	var playback: AudioStreamGeneratorPlayback = speaker.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var frames: PackedVector2Array = PackedVector2Array()
	# A little silence first, so uneven arrival does not chop the words.
	if fresh or int(_heard.get(from, 0)) + HOLD_MS < Time.get_ticks_msec():
		frames.resize(PACKET * 2)
	for sample: float in samples:
		frames.append(Vector2(sample, sample))
	if playback.can_push_buffer(frames.size()):
		playback.push_buffer(frames)
	_heard[from] = Time.get_ticks_msec()


func _show_speakers() -> void:
	var now: int = Time.get_ticks_msec()
	for peer: int in view.avatars:
		(view.avatars[peer] as Avatar).set_speaking(
				_heard.has(peer) and now - int(_heard[peer]) < HOLD_MS and not muted.has(peer))


func _build_ui() -> void:
	_mic_layer = CanvasLayer.new()
	_mic_layer.visible = false
	add_child(_mic_layer)
	var badge: PanelContainer = PanelContainer.new()
	badge.add_theme_stylebox_override(&"panel", UiKit.Style.sheet(12.0))
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 48)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mic_layer.add_child(badge)
	Picto.strip(badge, ["speaker"], 46.0)
	_panel_layer = CanvasLayer.new()
	_panel_layer.layer = 2
	_panel_layer.visible = false
	add_child(_panel_layer)
	var holder: PanelContainer = PanelContainer.new()
	holder.theme = UiKit.Style.theme()
	holder.add_theme_stylebox_override(&"panel", UiKit.Style.sheet(28.0))
	holder.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.offset_left = 48
	holder.offset_bottom = -48
	_panel_layer.add_child(holder)
	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override(&"separation", 10)
	holder.add_child(_panel)


## The voice buttons sit beside the pause menu, and hide under its help and settings screens.
func _show_panel() -> void:
	var paused: bool = Game.state == Game.State.MATCH and not view.controls.enabled \
			and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and Net.online and not _covered()
	if paused and not _panel_layer.visible:
		_fill_panel()
	_panel_layer.visible = paused


func _covered() -> bool:
	for node: Node in view.get_parent().get_children():
		if node is MatchOverlay:
			for child: Node in node.get_children():
				if not child is CanvasLayer:
					return true
	return false


func _fill_panel() -> void:
	for child: Node in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	var on: bool = enabled()
	UiKit.button(_panel, tr("VOICE_CHAT") + ": " + tr("SET_ON" if on else "SET_OFF"), _toggle, "chosen" if on else "plain")
	if not on:
		return
	Picto.strip(_panel, ["&push_to_talk", "speaker"], 42.0)
	for peer: int in view.session.state.get("players", {}):
		if peer != view.session.my_id():
			UiKit.button(_panel, "%s  %s" % [view.player_label(peer), tr("LOBBY_UNMUTE" if muted.has(peer) else "LOBBY_MUTE")],
					_mute.bind(peer), "chosen" if muted.has(peer) else "plain")


func _toggle() -> void:
	Settings.set_value("voice", "enabled", not enabled())
	if not enabled():
		_stop()
		for speaker: Variant in _players.values():
			if is_instance_valid(speaker):
				(speaker as AudioStreamPlayer3D).stop()
	_tell_host()
	_fill_panel.call_deferred()


func _mute(peer: int) -> void:
	if muted.has(peer):
		muted.erase(peer)
	else:
		muted[peer] = true
		if is_instance_valid(_players.get(peer)):
			(_players[peer] as AudioStreamPlayer3D).stop()
	_fill_panel.call_deferred()
