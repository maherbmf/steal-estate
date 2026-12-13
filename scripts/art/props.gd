# Street furniture and decorations drawn into a MeshKit. None of it has collision, so it is
# kept against walls, overhead or out of the walkable area.
class_name Props
extends RefCounted

const IRON: Color = Color(0.13, 0.15, 0.20)
const FLAGS: Array[Color] = [Color(0.95, 0.30, 0.26), Color(1.0, 0.78, 0.20), Color(0.18, 0.77, 0.65),
		Color(0.18, 0.44, 0.93), Color(0.48, 0.38, 1.0), Color(1.0, 0.98, 0.93)]


static func lamp(kit: MeshKit, at: Vector3) -> void:
	kit.cylinder(MeshKit.METAL, at, 0.22, 0.25, IRON, 0.14, 8)
	kit.cylinder(MeshKit.METAL, at + Vector3(0, 0.25, 0), 0.08, 3.1, IRON, 0.06, 8)
	kit.box(MeshKit.GLOW, at + Vector3(0, 3.62, 0), Vector3(0.34, 0.46, 0.34), Color(1.0, 0.86, 0.55))
	kit.cylinder(MeshKit.METAL, at + Vector3(0, 3.85, 0), 0.34, 0.24, IRON, 0.0, 4)
	kit.cylinder(MeshKit.METAL, at + Vector3(0, 3.34, 0), 0.16, 0.06, IRON, 0.24, 4)


static func tree(kit: MeshKit, at: Vector3, random: RandomNumberGenerator, size: float = 1.0) -> void:
	kit.cylinder(MeshKit.WOOD, at, 0.22 * size, 2.0 * size, Color(0.42, 0.29, 0.18), 0.15 * size, 8)
	var green: Color = Color(0.27, 0.56, 0.22).lerp(Color(0.45, 0.68, 0.20), random.randf())
	for index: int in 7:
		var offset: Vector3 = Vector3(random.randf_range(-0.8, 0.8), random.randf_range(2.1, 3.4),
				random.randf_range(-0.8, 0.8)) * size
		kit.sphere(MeshKit.LEAF, at + offset, Vector3.ONE * random.randf_range(0.6, 0.95) * size,
				green.darkened(random.randf() * 0.18), 6, 9)


static func planter(kit: MeshKit, at: Vector3, along: Vector3, random: RandomNumberGenerator) -> void:
	var size: Vector3 = Vector3(0.45, 0.35, 0.45) + along.abs() * 1.2
	kit.box(MeshKit.WOOD, at + Vector3(0, 0.18, 0), size, Color(0.50, 0.33, 0.20))
	var bloom: Color = House.BLOOMS[random.randi() % House.BLOOMS.size()]
	for index: int in 7:
		var spot: Vector3 = at + along * (-0.72 + index * 0.24) + Vector3(0, 0.42, 0)
		kit.detail().sphere(MeshKit.LEAF, spot, Vector3.ONE * 0.17, Color(0.28, 0.55, 0.22), 4, 6)
		kit.detail().sphere(MeshKit.SMOOTH, spot + Vector3(0, 0.15, random.randf_range(-0.06, 0.06)),
				Vector3.ONE * 0.09, bloom, 3, 5)


static func bench(kit: MeshKit, at: Vector3, facing: Vector3) -> void:
	var basis: Basis = Basis(Vector3.UP.cross(facing), Vector3.UP, facing)
	var wood: Color = Color(0.62, 0.40, 0.22)
	kit.box(MeshKit.WOOD, at + Vector3(0, 0.45, 0), Vector3(1.8, 0.09, 0.55), wood, basis)
	kit.box(MeshKit.WOOD, at + basis * Vector3(0, 0.85, -0.25), Vector3(1.8, 0.4, 0.08), wood, basis)
	for side: float in [-0.75, 0.75]:
		kit.box(MeshKit.METAL, at + basis * Vector3(side, 0.22, 0), Vector3(0.09, 0.45, 0.5), IRON, basis)


## A string of triangle flags hanging in a gentle curve.
static func bunting(kit: MeshKit, from: Vector3, to: Vector3) -> void:
	var count: int = int(from.distance_to(to) / 0.75)
	var along: Vector3 = (to - from).normalized()
	var side: Vector3 = along.cross(Vector3.UP).normalized()
	var last: Vector3 = from
	for index: int in range(1, count + 1):
		var t: float = float(index) / count
		var point: Vector3 = from.lerp(to, t) + Vector3.DOWN * sin(t * PI) * 0.7
		var middle: Vector3 = (last + point) * 0.5
		kit.box(MeshKit.SMOOTH, middle, Vector3(0.025, 0.025, last.distance_to(point)), IRON,
				Basis.looking_at((point - last).normalized(), Vector3.UP))
		if index < count:
			var color: Color = FLAGS[index % FLAGS.size()]
			for facing: float in [1.0, -1.0]:
				kit.triangle(MeshKit.SMOOTH, point - along * 0.22, point + along * 0.22,
						point + Vector3.DOWN * 0.55, color, side * facing)
		last = point


static func boat(kit: MeshKit, at: Vector3, heading: float) -> void:
	var basis: Basis = Basis(Vector3.UP, heading)
	var hull: Color = Color(0.55, 0.32, 0.18)
	kit.box(MeshKit.WOOD, at + Vector3(0, 0.1, 0), Vector3(1.3, 0.2, 2.6), hull, basis)
	for side: float in [-0.65, 0.65]:
		kit.box(MeshKit.WOOD, at + basis * Vector3(side, 0.34, 0), Vector3(0.12, 0.35, 2.6), hull.lightened(0.12), basis)
	for end: float in [-1.0, 1.0]:
		kit.box(MeshKit.WOOD, at + basis * Vector3(0, 0.3, end * 1.45), Vector3(0.8, 0.34, 0.35), hull.lightened(0.2), basis)
	kit.box(MeshKit.SMOOTH, at + basis * Vector3(0, 0.36, 0.3), Vector3(1.2, 0.08, 0.35), Color(0.16, 0.34, 0.62), basis)


static func duck(kit: MeshKit, at: Vector3, heading: float) -> void:
	var basis: Basis = Basis(Vector3.UP, heading)
	kit.sphere(MeshKit.SMOOTH, at + Vector3(0, 0.1, 0), Vector3(0.22, 0.18, 0.3), Color(1.0, 0.97, 0.9))
	kit.sphere(MeshKit.SMOOTH, at + basis * Vector3(0, 0.36, -0.2), Vector3.ONE * 0.13, Color(1.0, 0.97, 0.9))
	kit.box(MeshKit.SMOOTH, at + basis * Vector3(0, 0.33, -0.35), Vector3(0.09, 0.05, 0.12), Color(1.0, 0.6, 0.15), basis)


## The shape that goes with each street's colour, so streets read without colour (spec 10.1).
static func street_icon(kit: MeshKit, icon: String, at: Vector3, facing: Vector3, color: Color) -> void:
	var across: Vector3 = Vector3.UP.cross(facing)
	var shapes: Dictionary = {
		"diamond": [Vector2(0, 1), Vector2(0.75, 0), Vector2(0, -1), Vector2(-0.75, 0)],
		"drop": [Vector2(0, 1), Vector2(0.55, -0.1), Vector2(0.6, -0.55), Vector2(0, -0.95), Vector2(-0.6, -0.55), Vector2(-0.55, -0.1)],
		"crown": [Vector2(-0.9, 0.7), Vector2(-0.45, 0.05), Vector2(0, 0.9), Vector2(0.45, 0.05), Vector2(0.9, 0.7), Vector2(0.75, -0.7), Vector2(-0.75, -0.7)],
		"leaf": [Vector2(0.8, 0.85), Vector2(0.65, -0.25), Vector2(-0.25, -0.75), Vector2(-0.8, -0.85), Vector2(-0.7, 0.2), Vector2(0, 0.7)],
		"square": [Vector2(-0.75, 0.75), Vector2(0.75, 0.75), Vector2(0.75, -0.75), Vector2(-0.75, -0.75)],
		"note": [Vector2(-1, 0.55), Vector2(1, 0.55), Vector2(1, -0.55), Vector2(-1, -0.55)],
		"flower": [Vector2(0, 0.95), Vector2(0.28, 0.35), Vector2(0.9, 0.3), Vector2(0.45, -0.15), Vector2(0.56, -0.8), Vector2(0, -0.45), Vector2(-0.56, -0.8), Vector2(-0.45, -0.15), Vector2(-0.9, 0.3), Vector2(-0.28, 0.35)],
		"coin": [Vector2(0, 0.9), Vector2(0.64, 0.64), Vector2(0.9, 0), Vector2(0.64, -0.64), Vector2(0, -0.9), Vector2(-0.64, -0.64), Vector2(-0.9, 0), Vector2(-0.64, 0.64)],
	}
	var outline: Array = shapes.get(icon, shapes["square"])
	for index: int in outline.size():
		var a: Vector2 = outline[index] * 0.32
		var b: Vector2 = outline[(index + 1) % outline.size()] * 0.32
		kit.triangle(MeshKit.GLOW, at, at + across * a.x + Vector3.UP * a.y,
				at + across * b.x + Vector3.UP * b.y, color, facing)
