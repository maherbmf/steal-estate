# The shared rig of the four characters and its procedural animation. It reads nothing but its
# own movement and its parent's tilt, so local and remote players animate the same way.
# Cosmetic only; never touches collision. Preload by path.
extends Node3D

const Vfx := preload("res://scripts/art/vfx.gd")
const Kit := preload("res://scripts/art/character_kit.gd")

const LID_SHUT: float = -1.35
## Faster than this in one frame is a teleport, not a run.
const TELEPORT_M: float = 3.0
const FULL_RUN_MPS: float = 5.0

var character: String = "oinkers"
var accent: Color = Color.WHITE
var hip_y: float = 0.45
var head_y: float = 1.5
var lid_open: float = 0.35
## Both arms up, holding a house. The body sinks a little more with every floor.
var load_floors: int = 0
## Hands on a wall, pulling a house out of the ground.
var pulling: bool = false
var _load: float = 0.0

var hips: Node3D = Node3D.new()
var body: Node3D = Node3D.new()
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
## One dictionary per eye: "lid" and "gaze" nodes.
var eyes: Array[Dictionary] = []
var parts: Dictionary = {}

var _last_at: Vector3 = Vector3.INF
var _velocity: Vector3 = Vector3.ZERO
var _last_yaw: float = 0.0
var _turn: float = 0.0
var _phase: float = 0.0
var _clock: float = 0.0
var _run: float = 0.0
var _squash: float = 0.0
var _squash_speed: float = 0.0
var _air: float = 0.0
var _fall_speed: float = 0.0
var _blink_in: float = 2.0
var _blink: float = 0.0
var _look_in: float = 1.0
var _look: Vector2 = Vector2.ZERO
var _down: bool = false
var _down_for: float = 0.0
var _stars: Node3D


## Sets up the body pivots; the model is then built into `body`, `legs` and `arms`.
func setup(hip: float) -> void:
	hip_y = hip
	hips.position.y = hip
	add_child(hips)
	body.position.y = -hip
	hips.add_child(body)
	_clock = randf() * 10.0
	_phase = randf() * TAU
	_blink_in = 1.0 + randf() * 3.0


func _process(delta: float) -> void:
	if delta <= 0.0 or not is_visible_in_tree():
		_last_at = Vector3.INF
		return
	delta = minf(delta, 0.1)
	_clock += delta
	_measure(delta)
	var parent: Node3D = get_parent_node_3d()
	var down: bool = parent != null and parent.global_basis.y.normalized().dot(Vector3.UP) < 0.7
	if down != _down:
		_down = down
		_down_for = 0.0
		_on_down_changed()
	if down:
		_down_for += delta
		_animate_down(delta)
	else:
		_animate_up(delta)
	_animate_eyes(delta)
	_animate_flavour(delta)


func _measure(delta: float) -> void:
	var here: Vector3 = get_global_transform_interpolated().origin
	var yaw: float = global_basis.get_euler().y
	if _last_at == Vector3.INF or here.distance_to(_last_at) > TELEPORT_M:
		_last_at = here
		_last_yaw = yaw
		_velocity = Vector3.ZERO
		return
	# The tumble and the bob move the parent a little; only real travel counts.
	var raw: Vector3 = (here - _last_at) / delta
	_velocity = _velocity.lerp(raw, 1.0 - exp(-14.0 * delta))
	_turn = lerpf(_turn, angle_difference(_last_yaw, yaw) / delta, 1.0 - exp(-8.0 * delta))
	_last_at = here
	_last_yaw = yaw


func _animate_up(delta: float) -> void:
	var speed: float = Vector2(_velocity.x, _velocity.z).length()
	var rising: float = _velocity.y
	var airborne: bool = absf(rising) > 2.0
	_air = lerpf(_air, 1.0 if airborne else 0.0, 1.0 - exp(-12.0 * delta))
	if airborne:
		_fall_speed = minf(_fall_speed, rising)
		if rising > 3.0 and _air < 0.3:
			_squash_speed -= 14.0 * delta * 8.0 # stretch on take-off
	elif _fall_speed < -3.0:
		_squash_speed += minf(-_fall_speed * 0.35, 3.2) # squash on landing
		_fall_speed = 0.0

	var before: float = _run
	_run = lerpf(_run, clampf(speed / FULL_RUN_MPS, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	_squash_speed -= maxf(_run - before, 0.0) * 1.6 # stretch on setting off
	_squash_speed += (-230.0 * _squash - 17.0 * _squash_speed) * delta
	_squash = clampf(_squash + _squash_speed * delta, -0.2, 0.28)

	if speed > 0.3:
		_phase = fposmod(_phase + delta * TAU * clampf(speed * 0.36, 1.1, 2.7), TAU)
	var ground: float = 1.0 - _air
	_load = move_toward(_load, 1.0 if load_floors > 0 else 0.0, delta * 8.0)
	var run: float = _run * ground
	var breath: float = sin(_clock * 2.3) * (1.0 - _run)
	var bob: float = absf(cos(_phase)) * 0.075 * run

	hips.position = Vector3(0, hip_y + bob - maxf(_squash, 0.0) * 0.18 - load_floors * 0.02 * _load, 0)
	hips.rotation = Vector3(-0.22 * _run * (1.0 - _load * 0.7) + (0.25 if pulling else 0.0), sin(_phase) * 0.12 * run,
			cos(_phase) * 0.075 * run + clampf(_turn * 0.035, -0.16, 0.16) * _run)
	var tall: float = 1.0 - _squash + breath * 0.014
	var wide: float = 1.0 + _squash * 0.55 - breath * 0.007
	hips.scale = Vector3(wide, tall, wide)

	for side: int in 2:
		var at: float = _phase + PI * side
		var leg: Node3D = legs[side]
		var lift: float = maxf(cos(at), 0.0) * 0.16 * run
		leg.position.y = hip_y + lift + _air * 0.1
		leg.position.z = -sin(at) * 0.05 * run
		leg.rotation.x = sin(at) * 0.85 * run + _air * (0.5 if side == 0 else -0.35)
		var sign_x: float = -1.0 if side == 0 else 1.0
		var arm: Node3D = arms[side]
		var swing: float = -sin(at) * 1.35 * run
		var raise: float = sign_x * (0.06 + 0.04 * breath + 0.22 * run + 1.5 * _air)
		var pitch: float = swing + sin(_clock * 1.7 + side) * 0.04 * (1.0 - _run)
		if _load > 0.01:
			raise = lerpf(raise, sign_x * (2.72 + sin(_clock * 9.0 + side) * 0.04), _load)
			pitch = lerpf(pitch, sin(_phase * 2.0) * 0.05 * run, _load)
		if pulling:
			raise = sign_x * 0.15
			pitch = 1.5 + sin(_clock * 16.0 + side) * 0.16
		arm.rotation = Vector3(pitch, 0, raise)
		# Rubber arms: they reach all the way up to the floor of the house.
		arm.scale.y = lerpf(1.0, 1.35, _load)


## The tumble itself is the parent's tilt; this adds the flailing on top of it.
func _animate_down(delta: float) -> void:
	_run = lerpf(_run, 0.0, 1.0 - exp(-8.0 * delta))
	_squash_speed += (-230.0 * _squash - 12.0 * _squash_speed) * delta
	_squash += _squash_speed * delta
	var wild: float = exp(-_down_for * 2.6)
	# Lying on the face: local +z points up, so lift the body clear of the ground.
	hips.position = Vector3(0, hip_y, 0.16 + absf(sin(_down_for * 13.0)) * 0.22 * wild)
	hips.rotation = Vector3(0, sin(_down_for * 11.0) * 0.5 * wild, sin(_down_for * 7.0) * 0.12 * wild)
	var wide: float = 1.0 + _squash * 0.4
	hips.scale = Vector3(wide, 1.0 - _squash, wide)
	for side: int in 2:
		var sign_x: float = -1.0 if side == 0 else 1.0
		var kick: float = sin(_down_for * 17.0 + side * 2.0) * (0.25 + 0.8 * wild)
		legs[side].position = Vector3(legs[side].position.x, hip_y, 0.14)
		legs[side].rotation.x = -0.25 + kick * 0.6
		arms[side].rotation = Vector3(kick * 0.5, 0, sign_x * (2.0 + kick * 0.3))
	if _stars != null:
		var up: Vector3 = Vector3.UP
		var head: Vector3 = global_transform * Vector3(0, head_y - 0.3, 0)
		_stars.global_transform = Transform3D(Basis(up, _clock * 4.0), head + up * 0.62)


func _on_down_changed() -> void:
	_squash_speed += 2.2
	if _down:
		if _stars == null:
			_stars = _make_stars()
		_stars.visible = true
		if character == "sackett":
			_shed_bill()
		elif character == "ching":
			Vfx.play(self, "bell", global_position + Vector3.UP * 0.9, Color("ffd45e"))
	else:
		if _stars != null:
			_stars.visible = false
		for side: int in 2:
			legs[side].position.z = 0.0


func _make_stars() -> Node3D:
	var root: Node3D = Node3D.new()
	root.top_level = true
	add_child(root)
	var kit: Kit = Kit.new()
	for i: int in 3:
		var angle: float = TAU * i / 3.0
		kit.slab(Kit.GLINT, Vector3(cos(angle), 0, sin(angle)) * 0.34, Kit.star(5, 0.11, 0.05), 0.03,
				Color("ffdc4a"), Basis(Vector3.UP, -angle + PI * 0.5))
	kit.commit(root)
	return root


func _shed_bill() -> void:
	var kit: Kit = Kit.new()
	kit.box(Kit.MATTE, Vector3.ZERO, Vector3(0.28, 0.012, 0.14), 0.005, Color("9fdc9a"))
	kit.ring(Kit.MATTE_FLAT, Vector3(0, 0.008, 0), 0.035, 0.008, Color("2f7a4a"),
			Basis(Vector3.RIGHT, PI * 0.5), 10, 4)
	var holder: Node3D = Node3D.new()
	holder.top_level = true
	add_child(holder)
	kit.commit(holder)
	var from: Vector3 = global_position + Vector3(0, 1.3, 0)
	holder.global_position = from
	var side: Vector3 = global_basis.x.normalized() * (0.7 if randf() > 0.5 else -0.7)
	var tween: Tween = holder.create_tween()
	tween.tween_property(holder, "global_position", from + side * 0.6 + Vector3.UP * 0.6, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(holder, "global_position", from + side + Vector3.DOWN * 1.25, 0.9)
	tween.parallel().tween_property(holder, "rotation", Vector3(1.5, 5.0, 1.0), 0.9).from(Vector3.ZERO)
	tween.tween_interval(0.8)
	tween.tween_callback(holder.queue_free)


func _animate_eyes(delta: float) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.16
		_blink_in = 2.0 + randf() * 3.5
	_blink = maxf(_blink - delta, 0.0)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.8 + randf() * 2.2
		_look = Vector2(randf_range(-0.28, 0.28), randf_range(-0.12, 0.1)) if _run < 0.3 else Vector2.ZERO
	var lid: float = lid_open - 0.12 * _run + _air * 0.35
	if _blink > 0.0:
		lid = lerpf(lid, LID_SHUT, sin(PI * _blink / 0.16))
	if _down:
		lid = -0.25
	for side: int in eyes.size():
		var lid_node: Node3D = eyes[side]["lid"]
		var gaze: Node3D = eyes[side]["gaze"]
		lid_node.rotation.x = lid
		var want: Vector2 = _look
		if _down:
			want = Vector2(cos(_clock * 9.0 + side * PI), sin(_clock * 9.0 + side * PI)) * 0.34
		gaze.rotation.y = lerp_angle(gaze.rotation.y, want.x, 1.0 - exp(-14.0 * delta))
		gaze.rotation.x = lerp_angle(gaze.rotation.x, want.y, 1.0 - exp(-14.0 * delta))


func _animate_flavour(delta: float) -> void:
	var run: float = _run
	var jolt: float = sin(_phase * 2.0 - 1.1) * run
	# Every coat streams out behind.
	(parts["coat"] as Node3D).rotation.x = -run * 0.1 - _air * 0.12 + jolt * 0.015
	(parts["coat_mesh"] as GeometryInstance3D).set_instance_shader_parameter(&"flutter", run)
	match character:
		"oinkers":
			var coin: Node3D = parts["coin"]
			coin.position.y = float(coin.get_meta(&"rest")) + maxf(jolt, 0.0) * 0.07
			coin.rotation = Vector3(sin(_phase * 2.0 - 1.6) * 0.22 * run, sin(_clock * 0.9) * 0.25,
					sin(_phase * 2.0) * 0.28 * run)
			for side: int in 2:
				var ear: Node3D = (parts["ears"] as Array)[side]
				ear.rotation.x = 0.1 + jolt * 0.22 + run * 0.3 + sin(_clock * 1.3 + side * 2.0) * 0.04
			(parts["tail"] as Node3D).rotation.z = sin(_clock * 3.0) * 0.12 + jolt * 0.5
		"vaultie":
			(parts["dial"] as Node3D).rotate_z(-delta * (run * 9.0 + (24.0 if _down else 0.0)))
			(parts["wheel"] as Node3D).rotation.z = sin(_phase) * 0.5 * run + sin(_clock * 0.7) * 0.06
		"sackett":
			var top: Node3D = parts["top"]
			top.rotation = Vector3(run * 0.4 + jolt * 0.2 + sin(_clock * 1.4) * 0.03, 0,
					cos(_phase) * 0.22 * run + clampf(_turn * 0.05, -0.2, 0.2))
			top.scale.y = 1.0 - jolt * 0.12
		"ching":
			var keys: Node3D = parts["keys"]
			keys.position.y = maxf(jolt, 0.0) * 0.025
			(parts["crank"] as Node3D).rotate_x(-delta * run * 9.0)
			(parts["receipt"] as Node3D).rotation = Vector3(jolt * 0.18 + run * 0.25, 0, sin(_clock * 2.1) * 0.05)
			var drawer: Node3D = parts["drawer"]
			var out: float = -0.24 if _down else -maxf(jolt, 0.0) * 0.015
			drawer.position.z = lerpf(drawer.position.z, float(drawer.get_meta(&"rest")) + out, 1.0 - exp(-20.0 * delta))
