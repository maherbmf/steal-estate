# Shows where to go: arrows over the doors the selected card works on, a marker on your vault
# while you carry something to bank, and a landing ring for aimed cards. Local only.
extends Node3D

const COLOUR_AIM: Color = Color(0.45, 0.3, 1.0, 0.7)
const COLOUR_DOOR: Color = Color(1.0, 0.82, 0.15)
const COLOUR_HOME: Color = Color(0.2, 0.9, 0.6)

var view: MatchView
var _arrows: Array[MeshInstance3D] = []
var _home: MeshInstance3D
var _ring: MeshInstance3D
var _time: float = 0.0
var _arrow_mesh: CylinderMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arrow_mesh = CylinderMesh.new()
	_arrow_mesh.top_radius = 0.55
	_arrow_mesh.bottom_radius = 0.0
	_arrow_mesh.height = 0.9
	_arrow_mesh.radial_segments = 4
	_home = _shape(_arrow_mesh, COLOUR_HOME)
	_home.scale = Vector3(1.6, 1.6, 1.6)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	_ring = _shape(torus, COLOUR_AIM)


func _process(delta: float) -> void:
	_time += delta
	var me: Dictionary = view.session.me()
	var board: Dictionary = view.session.state.get("board", {})
	var held: Dictionary = view.actions.card()
	var doors: Array[Vector3] = _doors(held, board)
	while _arrows.size() < doors.size():
		_arrows.append(_shape(_arrow_mesh, COLOUR_DOOR))
	var bob: float = sin(_time * 4.0) * 0.2
	for i: int in _arrows.size():
		_arrows[i].visible = i < doors.size()
		if _arrows[i].visible:
			_arrows[i].position = doors[i] + Vector3(0, 4.7 + bob, 0)
			_arrows[i].rotation.y = _time * 2.0
	_home.visible = not me.is_empty() and _has_something_to_bank(board)
	if _home.visible:
		_home.position = view.own_vault() + Vector3(0, 7.5 + bob, 0)
		_home.rotation.y = _time * 2.0
	_aim(str(held.get("id", "")))


func _has_something_to_bank(board: Dictionary) -> bool:
	if int(view.session.me().get("carried", 0)) > 0:
		return true
	for id: String in board.get("deeds", {}):
		if board["deeds"][id]["carrier"] == view.session.my_id():
			return true
	return false


## Doors where the selected card would do something right now.
func _doors(held: Dictionary, board: Dictionary) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var id: String = str(held.get("id", ""))
	if not ActionController.BUILDING_CARDS.has(id) or board.is_empty():
		return found
	var mine: int = view.session.my_id()
	var alarms: Array = view.session.mine.get("alarms", [])
	var fits_on: Dictionary = view.session.mine.get("fits", {})
	for building: String in view.layout.buildings:
		var info: Dictionary = view.layout.buildings[building]
		var owner: int = board["owners"].get(building, 0)
		var fits: bool = false
		match id:
			"deed":
				fits = owner == 0 and info["street"] == held.get("street", "") \
						and not board.get("deeds", {}).has(building)
			"alarm", "neon_sign", "double_lock", "sticky_step":
				fits = owner == mine and not alarms.has(building) and not fits_on.has(building)
			"open_title":
				fits = owner == 0 and not board.get("deeds", {}).has(building)
			"quick_sale":
				fits = owner == mine
			"buyout", "condemned":
				fits = owner != 0 and owner != mine \
						and int(board["streets"].get(info["street"], {}).get("owner", 0)) == 0
			_:
				fits = owner != 0 and owner != mine
		if fits:
			found.append(info["door"])
	return found


func _aim(id: String) -> void:
	var at: Vector3 = Vector3.ZERO
	var radius: float = 1.0
	match id:
		"smoke_bomb":
			at = view.player.global_position + view.aim_flat() * Rules.f(&"smoke_bomb.throw_m")
			radius = Rules.f(&"smoke_bomb.radius_m")
		"grapple":
			at = view.aim_landing(Rules.f(&"grapple.range_m"))
		"stun_dart":
			at = view.player.global_position + view.aim_flat() * Rules.f(&"stun_dart.range_m")
			radius = Rules.f(&"stun_dart.hit_radius_m")
	_ring.visible = at != Vector3.ZERO
	if _ring.visible:
		_ring.position = Vector3(at.x, 0.12, at.z)
		_ring.scale = Vector3(radius, 1.0, radius)


func _shape(mesh: Mesh, colour: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node
