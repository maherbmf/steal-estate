# The ping wheel (spec 12.6): point at a building, player or drop, hold "ping", flick to a
# picture, let go. Every machine asks the host, which checks the request and tells everyone.
extends Node

const VoiceChat := preload("res://scripts/voice/voice_chat.gd")
const Picto := preload("res://scripts/ui/picto.gd")
## Line string key -> pictures.
const LINES: Dictionary = {
	"PING_THIEF": ["rival", "bag"],
	"PING_DROP": ["crate", "arrow"],
	"PING_HEIST": ["star", "tick"],
	"PING_HELP": ["friends", "walk"],
	"PING_WATCH": ["warn"],
}
## What a quick tap says, by what was aimed at.
const TAP: Dictionary = {"player": "PING_THIEF", "drop": "PING_DROP", "building": "PING_WATCH",
		"spot": "PING_DROP"}
const WHEEL_RADIUS: float = 230.0
const FLICK_PX: float = 60.0
const SHOWN_S: float = 5.0
## Host limits per sender: a pause between pings, and a few per window.
const GAP_MS: int = 1000
const WINDOW_MS: int = 10000
const PER_WINDOW: int = 5
const REACH_M: float = 90.0

var view: MatchView

var _layer: CanvasLayer
var _choices: Dictionary = {}
var _open: bool = false
var _target: Dictionary = {}
var _flick: Vector2 = Vector2.ZERO
var _chosen: String = ""
var _markers: Dictionary = {}
var _sent: Dictionary = {}


func _ready() -> void:
	_build_wheel()
	Net.message.connect(_on_message)


func _unhandled_input(event: InputEvent) -> void:
	if not _open and event.is_action_pressed(&"ping") and view.actions.enabled \
			and not view.session.me().is_empty():
		_target = _aimed()
		_flick = Vector2.ZERO
		_chosen = ""
		_open = true
		_layer.visible = true
		view.camera.look_enabled = false
		_paint()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseMotion:
		_flick = (_flick + (event as InputEventMouseMotion).screen_relative).limit_length(FLICK_PX * 2.0)
		_choose(_flick / FLICK_PX)
	elif event.is_action_released(&"ping"):
		var line: String = _chosen if not _chosen.is_empty() else str(TAP[_target["kind"]])
		_close()
		var request: Dictionary = _target.duplicate()
		request["line"] = line
		Net.send(1, "mark_req", request)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	for peer: int in _markers.keys():
		if now >= int(_markers[peer]["until"]):
			(_markers[peer]["node"] as Node).queue_free()
			_markers.erase(peer)
	if not _open:
		return
	if not view.actions.enabled:
		_close()
		return
	var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick.length() > 0.5:
		_choose(stick * 2.0)


func _close() -> void:
	_open = false
	_layer.visible = false
	view.camera.look_enabled = view.controls.enabled


func _choose(way: Vector2) -> void:
	if way.length() < 1.0:
		return
	var step: float = TAU / LINES.size()
	var index: int = posmod(roundi((way.angle() + PI * 0.5) / step), LINES.size())
	var line: String = LINES.keys()[index]
	if line != _chosen:
		_chosen = line
		_paint()


func _build_wheel() -> void:
	_layer = CanvasLayer.new()
	_layer.visible = false
	add_child(_layer)
	var centre: Control = Control.new()
	centre.set_anchors_preset(Control.PRESET_CENTER)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(centre)
	var index: int = 0
	for line: String in LINES:
		var holder: PanelContainer = PanelContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(190, 120)
		holder.size = holder.custom_minimum_size
		holder.position = Vector2.from_angle(TAU * index / LINES.size() - PI * 0.5) * WHEEL_RADIUS \
				- holder.size * 0.5
		centre.add_child(holder)
		var column: VBoxContainer = VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(column)
		Picto.strip(column, LINES[line], 68.0)
		var word: Label = UiKit.label(column, tr(line), UiKit.SMALL, Tokens.INK)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_choices[line] = holder
		index += 1


func _paint() -> void:
	for line: String in _choices:
		var colour: Color = Tokens.LOOT_GOLD if line == _chosen else Color.WHITE
		(_choices[line] as PanelContainer).add_theme_stylebox_override(&"panel", UiKit.style(colour, 20.0))


## What the camera points at: a player or the supply drop near the middle of the screen, else
## the building by the spot looked at, else the spot itself.
func _aimed() -> Dictionary:
	var eye: Camera3D = view.camera.camera
	var forward: Vector3 = -eye.global_transform.basis.z
	var best: Dictionary = {}
	var closest: float = deg_to_rad(8.0)
	for peer: int in view.avatars:
		var avatar: Node3D = view.avatars[peer]
		var angle: float = forward.angle_to(avatar.global_position + Vector3.UP - eye.global_position)
		if avatar.visible and angle < closest:
			closest = angle
			best = {"kind": "player", "peer": peer}
	if not (view.session.state.get("board", {}).get("crate", {}) as Dictionary).is_empty() \
			and forward.angle_to(Drops.SPOT + Vector3.UP - eye.global_position) < closest:
		best = {"kind": "drop"}
	if not best.is_empty():
		return best
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye.global_position,
			eye.global_position + forward * REACH_M, 1)
	var hit: Dictionary = view.get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.get("position", view.aim_landing(30.0))
	var near: float = 8.0
	for id: String in view.layout.buildings:
		var distance: float = CityLayout.flat_distance(point, view.layout.buildings[id]["door"])
		if distance < near:
			near = distance
			best = {"kind": "building", "id": id}
	return best if not best.is_empty() else {"kind": "spot", "pos": point}


func _on_message(from: int, type: String, data: Dictionary) -> void:
	if type == "mark_req" and Net.is_host():
		_judge(from, data)
	elif type == "mark" and from == 1 and not VoiceChat.muted.has(data.get("from", 0)):
		_show_marker(data)


## Host only: the sender must be playing, not flooding, and pointing at something real.
func _judge(from: int, data: Dictionary) -> void:
	var players: Dictionary = view.session.state.get("players", {})
	var line: Variant = data.get("line")
	if not players.has(from) or not players[from]["connected"] or not line is String \
			or not LINES.has(line):
		return
	var now: int = Time.get_ticks_msec()
	var recent: Array = (_sent.get(from, []) as Array).filter(
			func(at: int) -> bool: return now - at < WINDOW_MS)
	if recent.size() >= PER_WINDOW or (not recent.is_empty() and now - int(recent[-1]) < GAP_MS):
		return
	var at: Vector3 = _place_of(from, data, players)
	if at == Vector3.INF:
		return
	recent.append(now)
	_sent[from] = recent
	Net.broadcast("mark", {"from": from, "line": line, "pos": at})


## Where the marked thing is according to the host, or INF when the request makes no sense.
func _place_of(from: int, data: Dictionary, players: Dictionary) -> Vector3:
	match str(data.get("kind", "")):
		"building":
			var id: String = str(data.get("id", ""))
			if view.layout.buildings.has(id):
				return (view.layout.buildings[id]["door"] as Vector3) + Vector3.UP * 3.0
		"player":
			var peer: Variant = data.get("peer")
			if peer is int and peer != from and players.has(peer) and players[peer]["connected"]:
				var there: Vector3 = view.position_of(peer)
				return there + Vector3.UP * 2.8 if there != Vector3.INF else there
		"drop":
			if not (view.session.state.get("board", {}).get("crate", {}) as Dictionary).is_empty():
				return Drops.SPOT + Vector3.UP * 2.0
		"spot":
			var point: Variant = data.get("pos")
			var origin: Vector3 = view.position_of(from)
			if point is Vector3 and (point as Vector3).is_finite() and origin != Vector3.INF \
					and origin.distance_to(point) <= REACH_M + 10.0:
				return (point as Vector3) + Vector3.UP * 0.8
	return Vector3.INF


## One marker per sender, seen through walls at the same size from any distance.
func _show_marker(data: Dictionary) -> void:
	var from: Variant = data.get("from")
	var line: Variant = data.get("line")
	var at: Variant = data.get("pos")
	if not from is int or not line is String or not LINES.has(line) or not at is Vector3 \
			or not view.session.state.get("players", {}).has(from):
		return
	if _markers.has(from):
		(_markers[from]["node"] as Node).queue_free()
	var node: Node3D = Node3D.new()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.position = at
	view.add_child(node)
	var icons: Array = LINES[line]
	for index: int in icons.size():
		var sprite: Sprite3D = CityBuilder.icon(node, Vector3.ZERO, icons[index], 1.0)
		sprite.pixel_size = 0.06 / maxf(sprite.texture.get_width(), 1.0)
		sprite.offset = Vector2((index - (icons.size() - 1) * 0.5) * sprite.texture.get_width(), 0.0)
		sprite.fixed_size = true
		sprite.no_depth_test = true
	var word: Label3D = Label3D.new()
	word.text = "%s\n%s" % [tr(line), view.player_label(from)]
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	word.fixed_size = true
	word.no_depth_test = true
	word.pixel_size = 0.001
	word.font_size = 30
	word.outline_size = 10
	word.modulate = view.color_of(from)
	word.outline_modulate = Tokens.INK
	word.offset = Vector2(0, -70)
	node.add_child(word)
	_markers[from] = {"node": node, "until": Time.get_ticks_msec() + int(SHOWN_S * 1000.0)}
