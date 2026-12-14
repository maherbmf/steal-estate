# The dotted line and landing ring shown while aiming a throw. Cosmetic; the host throws.
extends Node3D

const DOTS: int = 12

var _dots: Array[MeshInstance3D] = []
var _ring: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("fff3c4")
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	ball.material = paint
	for index: int in DOTS:
		var dot: MeshInstance3D = MeshInstance3D.new()
		dot.mesh = ball
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_dots.append(dot)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.35
	torus.material = paint
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.scale.y = 0.2
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	visible = false


## floors 0 hides it.
func show_for(view: MatchView, floors: int) -> void:
	visible = floors > 0
	if not visible:
		return
	var from: Vector3 = view.player.get_global_transform_interpolated().origin
	var reach: float = float((Rules.value(&"houses.throw_m") as Array)[floors - 1])
	var to: Vector3 = view.layout.slide_to(from, from + view.aim_flat() * reach)
	var flight: Dictionary = {"pos": to, "flight": {"from": TownLayout.flat(from), "start": 0.0, "end": 1.0}}
	for index: int in DOTS:
		_dots[index].global_position = Houses.flight_point(flight, (index + 1.0) / (DOTS + 1.0)) + Vector3.UP * 0.5
	_ring.global_position = to + Vector3.UP * 0.08
