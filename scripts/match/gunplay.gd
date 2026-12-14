# The local side of shooting: buttons, the aim camera, guns in everyone's hands, muzzle flashes,
# tracers, impacts and flying pouches. It asks the host to shoot; the host decides what was hit.
extends Node3D

const Guns := preload("res://scripts/art/weapon_models.gd")
## Camera recoil in radians, and shake, per shot.
const KICK: Dictionary = {"oinkers": [0.004, 0.12], "vaultie": [0.05, 0.7],
		"sackett": [0.03, 0.4], "ching": [0.025, 0.35]}
const TRACE: Dictionary = {"oinkers": Color("#ffc53d"), "vaultie": Color("#c9d6e3"),
		"sackett": Color("#d9b46a"), "ching": Color("#fff6e3")}
const TRACER_M: Dictionary = {"oinkers": 0.16, "vaultie": 0.5, "sackett": 0.4, "ching": 3.0}
## How long the body keeps facing the aim after a shot.
const FACE_S: float = 0.8

var view: MatchView
## Rounds as we expect the host to count them, between its updates.
var ammo: int = 0
var aiming: bool = false

var _guns: Dictionary = {}
var _cooldown: float = 0.0
var _face: float = 0.0
var _ammo_hold: float = 0.0
var _balls: Array[MeshInstance3D] = []
var _facing: Dictionary = {}


func _ready() -> void:
	view.session.game_event.connect(_on_event)
	view.session.state_changed.connect(_on_state)


func gun_data() -> Dictionary:
	return Combat.weapon(view.session.me().get("character", "oinkers"))


## Until when a player's body faces their aim rather than the way they run.
func facing_until(peer: int) -> float:
	return _facing.get(peer, 0.0)


## A click that threw a house must not also shoot.
func hold_fire(seconds: float) -> void:
	_cooldown = maxf(_cooldown, seconds)


func _process(delta: float) -> void:
	var session: ClientSession = view.session
	if not session.state.has("players"):
		return
	_dress()
	_draw_pouches()
	if session.me().is_empty() or view.player == null:
		return
	_cooldown -= delta
	_face -= delta
	_ammo_hold -= delta
	# Both hands are busy while carrying or pulling.
	var ready: bool = view.actions.enabled and view.actions.running() and session.me()["carrying"] == 0 \
			and view.actions.own_action().is_empty()
	aiming = ready and Input.is_action_pressed(&"aim")
	view.camera.aiming = aiming
	view.player.get_node("Visual").set("face_yaw", view.camera.yaw if aiming or _face > 0.0 else NAN)
	if ready:
		if Input.is_action_just_pressed(&"reload"):
			session.request("reload")
		if Input.is_action_pressed(&"shoot") and _captured():
			shoot()


## Fires if the gun is ready: our flash and tracer at once, the host's verdict after.
func shoot() -> void:
	var session: ClientSession = view.session
	var me: Dictionary = session.me()
	var gun: Dictionary = gun_data()
	var limits: PlayerLimits = view.player.limits
	if _cooldown > 0.0 or float(session.mine.get("reload", 0.0)) > session.time or limits.frozen or limits.flopped \
			or limits.knocked or view.player.state in [Player.State.SWIMMING, Player.State.CLIMBING]:
		return
	if ammo <= 0:
		session.request("reload")
		_cooldown = 0.3
		return
	ammo -= 1
	_ammo_hold = Net.rtt + 0.3
	_cooldown = float(gun["interval_s"])
	_face = FACE_S
	var character: String = me["character"]
	var origin: Vector3 = view.player.global_position + Vector3.UP * Combat.MUZZLE_UP
	var target: Vector3 = aim_point()
	var age: float = (0.0 if Net.is_host() else Net.rtt) + Rules.f(&"net.interp_ms") / 1000.0
	# The host must see us where we shoot from.
	session.send_move(view.player.global_position, view.camera.yaw)
	session.request("fire", {"origin": origin, "dir": (target - origin).normalized(),
			"view_age": age, "aim": aiming})
	var kick: Array = KICK.get(character, KICK["oinkers"])
	view.camera.pitch += kick[0]
	CameraRig.kick(kick[1], view.player.global_position)
	Feedback.play(StringName("shot_" + character))
	var from: Vector3 = muzzle_of(session.my_id(), origin)
	_flash(from, character)
	if str(gun["kind"]) != "lob":
		_tracer(from, target, character)


## What the middle of the screen is on: a rival, a wall, or far away.
func aim_point() -> Vector3:
	var eye: Camera3D = view.camera.camera
	var forward: Vector3 = -eye.global_transform.basis.z
	# Start beside the player, so nothing between camera and character can catch the ray.
	var skip: float = maxf((view.player.global_position - eye.global_position).dot(forward), 0.0)
	var from: Vector3 = eye.global_position + forward * skip
	var to: Vector3 = from + forward * 70.0
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.get("position", to)
	var best: float = from.distance_to(point) / 70.0
	var feet: Array[Vector3] = []
	for peer: int in view.avatars:
		feet.append((view.avatars[peer] as Node3D).position)
	for at: Vector3 in feet:
		var reach: float = Combat.body_at(at, from, to)
		if reach < best:
			best = reach
			point = from.lerp(to, reach)
	return point


func muzzle_of(peer: int, fallback: Vector3) -> Vector3:
	if not is_instance_valid(_guns.get(peer)):
		return fallback
	return ((_guns[peer] as Node3D).get_node("Muzzle") as Node3D).global_position


## Everyone visible gets their gun, hidden while they carry a house.
func _dress() -> void:
	var players: Dictionary = view.session.state["players"]
	for peer: int in players:
		var info: Dictionary = players[peer]
		if is_instance_valid(_guns.get(peer)) and (_guns[peer] as Node).is_inside_tree():
			(_guns[peer] as Node3D).visible = info["carrying"] == 0 and info["action"].is_empty()
			continue
		var holder: Node = null
		if view.player != null and peer == view.session.my_id():
			holder = view.player.get_node("Visual")
		elif view.avatars.has(peer):
			holder = (view.avatars[peer] as Avatar).body
		if holder != null:
			_guns[peer] = Guns.attach(holder, info["character"])


func _captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not Input.get_connected_joypads().is_empty()


func _on_state() -> void:
	if _ammo_hold <= 0.0:
		ammo = int(view.session.mine.get("ammo", ammo))


func _on_event(type: String, data: Dictionary) -> void:
	var me: int = view.session.my_id()
	if type.begins_with("shot_"):
		var shooter: int = data["player"]
		_facing[shooter] = view.session.time + FACE_S
		var character: String = data["weapon"]
		var from: Vector3 = muzzle_of(shooter, data["pos"])
		if shooter != me:
			_flash(from, character)
		for end: Vector3 in data["ends"]:
			if shooter != me:
				_tracer(from, end, character)
			_puff(end, TRACE[character], 0.14)
	elif type == "pouch_burst":
		_puff(data["pos"], TRACE["sackett"], float(Combat.weapon("sackett")["splash_m"]) * 0.6)
		CameraRig.kick(0.8, data["pos"])
	elif type.begins_with("reload_") and data["player"] == me:
		_ammo_hold = 0.0
	elif type == "shoved" and data["target"] == me and view.player != null:
		var push: Vector3 = data["push"]
		view.player.limits.lunge = push / 0.18
		view.player.limits.lunge_left_s = 0.18
	elif type == "hit" and data["player"] == me:
		Feedback.play(&"hit_marker")


func _flash(at: Vector3, character: String) -> void:
	_puff(at, Color("#ffe27a"), 0.3 if character == "vaultie" else 0.16, 0.07)


## A bright ball that swells and fades.
func _puff(at: Vector3, color: Color, radius: float, seconds: float = 0.22) -> void:
	var ball: MeshInstance3D = _glow(SphereMesh.new(), color)
	ball.scale = Vector3.ONE * radius
	ball.position = at
	var tween: Tween = ball.create_tween().set_parallel()
	tween.tween_property(ball, ^"scale", Vector3.ONE * radius * 2.0, seconds)
	tween.tween_property(ball, ^"transparency", 1.0, seconds)
	tween.chain().tween_callback(ball.queue_free)


## Coins fly from the snout, slugs are stubby and a receipt is a long ribbon.
func _tracer(from: Vector3, to: Vector3, character: String) -> void:
	var length: float = from.distance_to(to)
	if length < 0.3:
		return
	var long: float = minf(length, TRACER_M.get(character, 0.4))
	var streak: MeshInstance3D = _glow(BoxMesh.new(), TRACE[character])
	var thick: float = 0.13 if character == "oinkers" else 0.06
	var along: Vector3 = (to - from) / length
	streak.look_at_from_position(from + along * long * 0.5, to + along,
			Vector3.UP if absf(along.y) < 0.99 else Vector3.RIGHT)
	streak.scale = Vector3(thick, thick * (0.3 if character == "ching" else 1.0), long)
	var speed: float = 55.0 if character == "oinkers" else 110.0
	var tween: Tween = streak.create_tween()
	tween.tween_property(streak, ^"position", to - along * long * 0.5, (length - long) / speed + 0.02)
	tween.tween_callback(streak.queue_free)


func _glow(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if mesh is SphereMesh:
		(mesh as SphereMesh).radius = 0.5
		(mesh as SphereMesh).height = 1.0
	mesh.material = material
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return node


func _draw_pouches() -> void:
	var shots: PackedVector3Array = view.session.shots
	while _balls.size() < shots.size():
		_balls.append(_glow(SphereMesh.new(), TRACE["sackett"].darkened(0.15)))
	for index: int in _balls.size():
		_balls[index].visible = index < shots.size()
		if index < shots.size():
			_balls[index].scale = Vector3.ONE * 0.34
			_balls[index].position = shots[index]
