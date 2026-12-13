# Builds scenery as a few big meshes instead of thousands of small ones: add shapes with a
# colour and a surface kind, then commit once. Cosmetic only.
class_name MeshKit
extends RefCounted

## Surface kinds. Each becomes one mesh surface with its own material (see ArtMaterials).
const SMOOTH: StringName = &"smooth"
const PLASTER: StringName = &"plaster"
const ROOF: StringName = &"roof"
const COBBLE: StringName = &"cobble"
const PAVING: StringName = &"paving"
const BRICK: StringName = &"brick"
const WOOD: StringName = &"wood"
const GLASS: StringName = &"glass"
const GLOW: StringName = &"glow"
const METAL: StringName = &"metal"
const LEAF: StringName = &"leaf"

var _surfaces: Dictionary = {}


## A box. basis turns it about its own centre.
func box(kind: StringName, at: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var h: Vector3 = size * 0.5
	for face: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
			[Vector3.UP, Vector3.FORWARD, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.RIGHT],
			[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var c: Vector3 = n * h
		var du: Vector3 = u * h
		var dv: Vector3 = v * h
		var quad_points: Array[Vector3] = [c - du - dv, c + du - dv, c + du + dv, c - du + dv]
		for index: int in 4:
			quad_points[index] = at + basis * quad_points[index]
		quad(kind, quad_points, color, basis * n)


## Four corners in order round the face; the winding is fixed up to face along `normal`.
func quad(kind: StringName, points: Array[Vector3], color: Color, normal: Vector3) -> void:
	triangle(kind, points[0], points[1], points[2], color, normal)
	triangle(kind, points[0], points[2], points[3], color, normal)


func triangle(kind: StringName, a: Vector3, b: Vector3, c: Vector3, color: Color, normal: Vector3) -> void:
	# Godot treats clockwise triangles as facing the viewer.
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
	_vertex(kind, a, normal, color)
	_vertex(kind, b, normal, color)
	_vertex(kind, c, normal, color)


## An upright cylinder or cone (top_radius 0), standing on `base`.
func cylinder(kind: StringName, base: Vector3, radius: float, height: float, color: Color,
		top_radius: float = -1.0, sides: int = 10, basis: Basis = Basis.IDENTITY) -> void:
	var top: float = radius if top_radius < 0.0 else top_radius
	var up: Vector3 = basis * Vector3(0, height, 0)
	for index: int in sides:
		var a0: float = TAU * index / sides
		var a1: float = TAU * (index + 1) / sides
		var d0: Vector3 = basis * Vector3(cos(a0), 0, sin(a0))
		var d1: Vector3 = basis * Vector3(cos(a1), 0, sin(a1))
		var slope: float = (radius - top) / maxf(height, 0.001)
		var normal: Vector3 = (d0 + d1).normalized() + up.normalized() * slope
		var lower: Array[Vector3] = [base + d0 * radius, base + d1 * radius]
		var upper: Array[Vector3] = [base + up + d0 * top, base + up + d1 * top]
		if top > 0.001:
			quad(kind, [lower[0], lower[1], upper[1], upper[0]], color, normal.normalized())
			triangle(kind, base + up, upper[0], upper[1], color, up.normalized())
		else:
			triangle(kind, lower[0], lower[1], base + up, color, normal.normalized())


func sphere(kind: StringName, at: Vector3, radius: Vector3, color: Color, rings: int = 6,
		sides: int = 10) -> void:
	for ring: int in rings:
		var p0: float = PI * ring / rings - PI * 0.5
		var p1: float = PI * (ring + 1) / rings - PI * 0.5
		for side: int in sides:
			var a0: float = TAU * side / sides
			var a1: float = TAU * (side + 1) / sides
			var d: Array[Vector3] = [_on_sphere(p0, a0), _on_sphere(p0, a1), _on_sphere(p1, a1), _on_sphere(p1, a0)]
			var normal: Vector3 = (d[0] + d[1] + d[2] + d[3]).normalized()
			if ring == 0:
				triangle(kind, at + d[0] * radius, at + d[2] * radius, at + d[3] * radius, color, normal)
			else:
				triangle(kind, at + d[0] * radius, at + d[1] * radius, at + d[2] * radius, color, normal)
				if ring < rings - 1:
					triangle(kind, at + d[0] * radius, at + d[2] * radius, at + d[3] * radius, color, normal)


## A pitched roof: ridge along the local x axis, sitting on `base`.
func gable(kind: StringName, base: Vector3, size: Vector3, color: Color, basis: Basis,
		gable_color: Color) -> void:
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var p: Callable = func(x: float, y: float, z: float) -> Vector3: return base + basis * Vector3(x, y, z)
	for side: float in [-1.0, 1.0]:
		var normal: Vector3 = basis * Vector3(0, hz, side * size.y).normalized()
		quad(kind, [p.call(-hx, 0.0, side * hz), p.call(hx, 0.0, side * hz), p.call(hx, size.y, 0.0),
				p.call(-hx, size.y, 0.0)], color, normal)
		triangle(PLASTER, p.call(side * hx, 0.0, -hz), p.call(side * hx, 0.0, hz), p.call(side * hx, size.y, 0.0),
				gable_color, basis * Vector3(side, 0, 0))


## Adds everything collected so far to `parent` as one MeshInstance3D.
func commit(parent: Node3D, shadows: bool = true) -> MeshInstance3D:
	var mesh: ArrayMesh = ArrayMesh.new()
	for kind: StringName in _surfaces:
		var data: Dictionary = _surfaces[kind]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = data["vertex"]
		arrays[Mesh.ARRAY_NORMAL] = data["normal"]
		arrays[Mesh.ARRAY_COLOR] = data["color"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, ArtMaterials.of(kind))
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	_surfaces.clear()
	return instance


func _on_sphere(pitch: float, angle: float) -> Vector3:
	return Vector3(cos(pitch) * cos(angle), sin(pitch), cos(pitch) * sin(angle))


func _vertex(kind: StringName, at: Vector3, normal: Vector3, color: Color) -> void:
	if not _surfaces.has(kind):
		_surfaces[kind] = {"vertex": PackedVector3Array(), "normal": PackedVector3Array(),
				"color": PackedColorArray()}
	var data: Dictionary = _surfaces[kind]
	# Packed arrays are values: append through the dictionary.
	data["vertex"].append(at)
	data["normal"].append(normal)
	data["color"].append(color)
