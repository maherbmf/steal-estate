# What a trial adds to the street: a tall arrow and ring on the current target, the practice
# dummy (a prop, it never moves) and a bell over alarmed doors.
extends Node3D

const Run := preload("res://scripts/trials/trial_run.gd")
const Art := preload("res://scripts/art/card_icons.gd")
const COLOUR: Color = Color(1.0, 0.35, 0.75)

var view: MatchView
var _arrow: MeshInstance3D
var _ring: MeshInstance3D
var _dummy: Node3D
var _bells: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.9
	cone.bottom_radius = 0.0
	cone.height = 1.6
	_arrow = _shape(self, cone, COLOUR)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.6
	torus.outer_radius = 2.0
	_ring = _shape(self, torus, COLOUR)


func _process(delta: float) -> void:
	_time += delta
	var run: Run = view.get("run")
	var sim: MatchSim = (view.get("host") as HostSession).sim
	if sim == null or view.session.me().is_empty() or view.layout == null:
		return
	var entry: Dictionary = run.current()
	_arrow.visible = not entry.is_empty()
	_ring.visible = not entry.is_empty()
	if not entry.is_empty():
		var at: Vector3
		match str(entry["do"]):
			"claim", "crack":
				at = view.layout.buildings[entry["building"]]["door"]
			"bank":
				at = view.own_vault()
			"cash":
				at = Run.point(entry["at"]) if sim.players[run.peer].carried <= 0.0 else view.own_vault()
			_:
				at = Run.point(entry["at"])
		_arrow.position = at + Vector3(0, 6.5 + sin(_time * 4.0) * 0.4, 0)
		_arrow.rotation.y = _time * 2.0
		_ring.position = at + Vector3(0, 0.2, 0)
		_ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(_time * 4.0))
	var steps: Array = run.course.get("steps", [])
	for index: int in steps.size():
		if steps[index]["do"] == "dummy":
			if _dummy == null:
				_dummy = _build_dummy(Run.point(steps[index]["at"]))
			# It falls over once it has been tackled.
			_dummy.rotation.x = move_toward(_dummy.rotation.x,
					-PI * 0.48 if run.step > index else 0.0, delta * 6.0)
	for house: Dictionary in run.course.get("house", []):
		var id: String = house["building"]
		if house.get("alarm", false) and not _bells.has(id):
			var bell: Sprite3D = Sprite3D.new()
			bell.texture = Art.icon("alarm")
			bell.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			bell.pixel_size = 2.0 / maxf(bell.texture.get_width(), 1.0)
			bell.position = (view.layout.buildings[id]["door"] as Vector3) + Vector3(0, 3.2, 0)
			add_child(bell)
			_bells[id] = bell
		if _bells.has(id):
			(_bells[id] as Sprite3D).visible = sim.buildings[id]["alarm"]


func _build_dummy(at: Vector3) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = at
	add_child(root)
	var post: CylinderMesh = CylinderMesh.new()
	post.top_radius = 0.12
	post.bottom_radius = 0.12
	post.height = 0.8
	_shape(root, post, Tokens.INK).position.y = 0.4
	var body: CapsuleMesh = CapsuleMesh.new()
	body.radius = 0.42
	body.height = 1.2
	_shape(root, body, Color(0.85, 0.65, 0.4)).position.y = 1.3
	var head: SphereMesh = SphereMesh.new()
	head.radius = 0.32
	head.height = 0.64
	_shape(root, head, Color(0.85, 0.65, 0.4)).position.y = 2.15
	for ring: Array in [[0.3, Tokens.ALARM_RED, 0.40], [0.2, Tokens.PAPER, 0.43], [0.1, Tokens.ALARM_RED, 0.46]]:
		var disc: SphereMesh = SphereMesh.new()
		disc.radius = ring[0]
		disc.height = float(ring[0]) * 2.0
		# A target on the front and on the back.
		for side: float in [-1.0, 1.0]:
			var mark: MeshInstance3D = _shape(root, disc, ring[1])
			mark.position = Vector3(0, 1.35, side * float(ring[2]))
			mark.scale.z = 0.2
	return root


func _shape(parent: Node3D, mesh: Mesh, colour: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
