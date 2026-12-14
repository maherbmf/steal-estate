# Small things the match leaves lying about: glue, smoke, shutters, mailbox cards and the bubbles
# around players. Drawn from the public state. Cosmetic only.
extends Node3D

const Picto := preload("res://scripts/ui/picto.gd")

var view: MatchView

var _glue: Dictionary = {}
var _smoke: Dictionary = {}
var _cages: Dictionary = {}
var _mail: Array[Sprite3D] = []
var _bubbles: Dictionary = {}
var _sparks: Dictionary = {}
var _clock: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for at: Vector3 in view.layout.mailboxes:
		var icon: Sprite3D = Picto.sprite(self, "card", 0.95)
		icon.position = at + Vector3.UP * 2.9
		_mail.append(icon)


func _process(delta: float) -> void:
	var state: Dictionary = view.session.state
	if not state.has("items") or not state.has("players"):
		return
	_clock += delta
	var items: Dictionary = state["items"]
	var now: float = view.session.time
	for index: int in mini(_mail.size(), (items["mail"] as Array).size()):
		_mail[index].visible = now >= float(items["mail"][index])
		_mail[index].position.y = 2.9 + sin(_clock * 2.4 + index) * 0.12
	_sync(_glue, items["glue"], _make_glue)
	_sync(_smoke, items["smokes"], _make_smoke)
	for id: int in _smoke:
		var left: float = float((items["smokes"][id] as Dictionary)["until"]) - now
		(_smoke[id] as Node3D).scale = Vector3.ONE * clampf(minf(left * 1.6, 1.0), 0.05, 1.0)
		(_smoke[id] as Node3D).rotation.y = _clock * 0.25
		_thin_smoke(_smoke[id], delta)
	_update_cages(items["shutters"], state["houses"], now)
	var players: Dictionary = state["players"]
	for peer: int in players:
		_show_on(_bubbles, peer, now < players[peer]["nope"], _make_bubble)
		_show_on(_sparks, peer, now < players[peer]["skates"], _make_sparks)


func _sync(made: Dictionary, wanted: Dictionary, maker: Callable) -> void:
	for id: int in wanted:
		if not made.has(id):
			made[id] = maker.call(wanted[id])
	for id: int in made.keys():
		if not wanted.has(id):
			(made[id] as Node).queue_free()
			made.erase(id)


func _show_on(made: Dictionary, peer: int, on: bool, maker: Callable) -> void:
	if on and not made.has(peer):
		made[peer] = maker.call()
	if not made.has(peer):
		return
	var node: Node3D = made[peer]
	var at: Vector3 = view.position_of(peer)
	if not on or at == Vector3.INF:
		node.queue_free()
		made.erase(peer)
		return
	node.position = at


func _make_glue(info: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = info["pos"]
	add_child(root)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color("5f9e3a")
	paint.roughness = 0.12
	paint.emission_enabled = true
	paint.emission = Color("173208")
	var blobs: RandomNumberGenerator = RandomNumberGenerator.new()
	blobs.seed = hash(info["pos"])
	for index: int in 7:
		var ball: MeshInstance3D = MeshInstance3D.new()
		var mesh: SphereMesh = SphereMesh.new()
		mesh.radius = blobs.randf_range(0.35, 0.7) if index > 0 else 0.85
		mesh.height = mesh.radius * 2.0
		mesh.material = paint
		ball.mesh = mesh
		ball.scale.y = 0.12
		ball.position = Vector3(cos(index * 1.05), 0.02, sin(index * 1.05)) * (0.6 if index > 0 else 0.0)
		ball.position.y = 0.03
		root.add_child(ball)
	return root


## Whoever stands in the cloud, or looks at themself through it, sees enough to run. Everyone else
## sees a wall.
func _thin_smoke(cloud: Node3D, delta: float) -> void:
	var eye: Vector3 = view.eye()
	var me: Vector3 = view.me_at()
	var near: Vector3 = Geometry3D.get_closest_point_to_segment(cloud.position, eye, me)
	var inside: bool = TownLayout.flat_distance(near, cloud.position) < Rules.f(&"cards.smoke_radius_m") + 1.0
	var thin: float = move_toward(float(cloud.get_meta(&"thin", 0.0)), 0.93 if inside else 0.0, delta * 4.0)
	cloud.set_meta(&"thin", thin)
	for ball: Node in cloud.get_children():
		(ball as MeshInstance3D).set_instance_shader_parameter(&"thin", thin)


func _make_smoke(info: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = info["pos"]
	add_child(root)
	var radius: float = Rules.f(&"cards.smoke_radius_m")
	for index: int in 34:
		var puff: MeshInstance3D = MeshInstance3D.new()
		var mesh: QuadMesh = QuadMesh.new()
		mesh.size = Vector2.ONE * randf_range(3.4, 5.4)
		mesh.material = Vfx.smoke()
		puff.mesh = mesh
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle: float = index * 2.4
		var out: float = sqrt((index + 0.5) / 34.0) * (radius - 0.8)
		puff.position = Vector3(cos(angle) * out, randf_range(0.7, 2.9), sin(angle) * out)
		root.add_child(puff)
	return root


func _update_cages(shutters: Dictionary, houses: Dictionary, now: float) -> void:
	var wanted: Dictionary = {}
	for slot: int in shutters:
		if now < float(shutters[slot]):
			for entry: Array in Houses.on_street(houses, slot):
				wanted[entry[0]] = entry[1]
	_sync(_cages, wanted, _make_cage)


func _make_cage(house: Dictionary) -> Node3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	var tall: float = 1.5 * float(house["floors"]) + 0.3
	box.size = Vector3(3.0, tall, 2.6)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load("res://assets/shaders/shutter.gdshader") as Shader
	box.material = paint
	node.mesh = box
	node.position = (house["pos"] as Vector3) + Vector3.UP * tall * 0.5
	node.rotation.y = house["yaw"]
	add_child(node)
	node.scale.y = 0.05
	node.create_tween().tween_property(node, ^"scale:y", 1.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return node


func _make_bubble() -> Node3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.25
	ball.height = 2.5
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load("res://assets/shaders/bubble.gdshader") as Shader
	ball.material = paint
	node.mesh = ball
	node.position.y = 1.0
	var root: Node3D = Node3D.new()
	root.add_child(node)
	add_child(root)
	return root


## Speed lines of sparks behind skates.
func _make_sparks() -> Node3D:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	var star: BoxMesh = BoxMesh.new()
	star.size = Vector3(0.022, 0.24, 0.022)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("ffd08a")
	star.material = paint
	sparks.mesh = star
	sparks.amount = 40
	sparks.lifetime = 0.5
	sparks.local_coords = false
	sparks.particle_flag_align_y = true
	sparks.spread = 75.0
	sparks.direction = Vector3.UP
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 3.6
	sparks.gravity = Vector3(0, -5, 0)
	add_child(sparks)
	return sparks
