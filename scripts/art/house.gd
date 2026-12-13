# One town building drawn into a MeshKit at real proportions (about 3 m a storey): brick or
# rendered walls with deep window reveals, sills and lintels, a shopfront, cornices, drainpipes
# and a roof. It stays inside the collision box up to the roof.
class_name House
extends RefCounted

const TRIM: Color = Color(0.80, 0.76, 0.68)
const FRAME: Color = Color(0.86, 0.85, 0.81)
const GLASS_COLOR: Color = Color(0.34, 0.52, 0.66)
const STONE: Color = Color(0.62, 0.58, 0.52)
const DARK: Color = Color(0.13, 0.14, 0.15)
const BRASS: Color = Color(0.82, 0.64, 0.30)
const GROUND_H: float = 3.3
const WALL_T: float = 0.25
const BRICKS: Array[Color] = [Color(0.60, 0.33, 0.25), Color(0.68, 0.44, 0.31), Color(0.49, 0.30, 0.25),
		Color(0.73, 0.60, 0.44), Color(0.56, 0.38, 0.30)]
## Brick that does not argue with the street's own colour.
const PLAIN_BRICKS: Array[Color] = [Color(0.73, 0.62, 0.46), Color(0.55, 0.46, 0.39), Color(0.62, 0.58, 0.53)]
const ROOFS: Array[Color] = [Color(0.55, 0.57, 0.62), Color(0.62, 0.36, 0.28), Color(0.40, 0.42, 0.46)]
const SHUTTERS: Array[Color] = [Color(0.16, 0.45, 0.42), Color(0.20, 0.34, 0.62), Color(0.55, 0.20, 0.24),
		Color(0.92, 0.70, 0.22)]
const BLOOMS: Array[Color] = [Color(0.72, 0.20, 0.28), Color(0.86, 0.66, 0.16), Color(0.88, 0.86, 0.82),
		Color(0.48, 0.30, 0.62)]

var kit: MeshKit
var random: RandomNumberGenerator
var _basis: Basis
var _origin: Vector3
var _half: float
var _depth: float
var _wall: StringName
var _color: Color
var _sill_stone: Color


func _init(mesh_kit: MeshKit, rng: RandomNumberGenerator) -> void:
	kit = mesh_kit
	random = rng


## `origin` is the middle of the footprint at ground level; `front` is the way the door faces.
func build(origin: Vector3, width: float, depth: float, height: float, front: Vector3, color: Color,
		shop: Color, detailed: bool = true) -> void:
	_origin = origin
	_basis = Basis(Vector3.UP.cross(front), Vector3.UP, front)
	_half = width * 0.5 - 0.05
	_depth = depth * 0.5 - 0.05
	var brick: bool = random.randf() < 0.55
	_wall = MeshKit.BRICK if brick else MeshKit.PLASTER
	_color = BRICKS[random.randi() % BRICKS.size()] if brick else color
	# Red brick only on the red and orange streets, or the wall would name the wrong street.
	if brick and detailed and shop.h > 0.09 and shop.h < 0.92:
		_color = PLAIN_BRICKS[random.randi() % PLAIN_BRICKS.size()]
	_sill_stone = TRIM.darkened(random.randf() * 0.12)
	# The dark inside of the building, seen through the shop windows.
	_box(MeshKit.SMOOTH, Vector3(0, height * 0.5, 0),
			Vector3(_half * 2 - WALL_T * 2.6, height - 0.1, _depth * 2 - WALL_T * 2.6), DARK)
	var storeys: int = maxi(roundi((height - GROUND_H) / 2.9), 1)
	var storey: float = (height - GROUND_H) / storeys
	for side: int in 4:
		var turn: Basis = Basis(Vector3.UP, side * PI * 0.5)
		var across: float = _half if side % 2 == 0 else _depth
		var out: float = _depth if side % 2 == 0 else _half
		# Sides stop short of the corners so that no two faces lie in the same plane.
		var reach: float = across if side % 2 == 0 else across - WALL_T
		if side > 0 and not detailed:
			_turned(_wall, turn, Vector3(0, height * 0.5, out - WALL_T * 0.5),
					Vector3(reach * 2, height, WALL_T), _color)
			continue
		var columns: int = maxi(int(across * 2.0 / 2.3), 1)
		for level: int in storeys:
			_floor(turn, reach, across, out, GROUND_H + storey * level, storey, columns, 0.8, 1.65, level > 0 or side > 0)
		if side == 0:
			_shopfront(across, out, shop, detailed)
		else:
			_turned(MeshKit.STONE, turn, Vector3(0, 0.3, out - WALL_T * 0.5),
					Vector3(reach * 2, 0.6, WALL_T), STONE)
			_floor(turn, reach, across, out, 0.6, GROUND_H - 0.6, columns, 0.45, 1.5, false)
	_cornice(GROUND_H, width, depth, 0.14)
	_cornice(height - 0.08, width, depth, 0.24)
	if detailed:
		_pipes(height)
		for index: int in int(_half * 2.0 / 0.42):
			_box(MeshKit.SMOOTH, Vector3(-_half + 0.2 + index * 0.42, height - 0.36, _depth + 0.08),
					Vector3(0.16, 0.18, 0.18), _sill_stone)
	_roof(width, depth, height, detailed)


## One storey of one wall: the masonry round the openings, then a window set back in each.
func _floor(turn: Basis, reach: float, across: float, out: float, base: float, tall: float,
		columns: int, sill: float, high: float, boxes: bool) -> void:
	var z: float = out - WALL_T * 0.5
	var head: float = sill + minf(high, tall - sill - 0.3)
	var wide: float = 1.1
	var spacing: float = across * 2.0 / columns
	_turned(_wall, turn, Vector3(0, base + sill * 0.5, z), Vector3(reach * 2, sill, WALL_T), _color)
	_turned(_wall, turn, Vector3(0, base + (head + tall) * 0.5, z), Vector3(reach * 2, tall - head, WALL_T), _color)
	var from: float = -reach
	for column: int in columns + 1:
		var centre: float = -across + spacing * (column + 0.5)
		var to: float = centre - wide * 0.5 if column < columns else reach
		if to > from:
			_turned(_wall, turn, Vector3((from + to) * 0.5, base + (sill + head) * 0.5, z),
					Vector3(to - from, head - sill, WALL_T), _color)
		from = centre + wide * 0.5
		if column < columns:
			_window(turn, Vector3(centre, base + (sill + head) * 0.5, out), wide, head - sill, boxes)


## `at` is the middle of the opening, on the outer face of the wall.
func _window(turn: Basis, at: Vector3, wide: float, high: float, boxes: bool) -> void:
	_turned(MeshKit.GLASS, turn, at + Vector3(0, 0, -0.2), Vector3(wide, high, 0.03), GLASS_COLOR)
	var z: float = -0.165
	for side: float in [-1.0, 1.0]:
		_turned(MeshKit.SMOOTH, turn, at + Vector3(side * (wide * 0.5 - 0.035), 0, z), Vector3(0.07, high, 0.06), FRAME)
		_turned(MeshKit.SMOOTH, turn, at + Vector3(0, side * (high * 0.5 - 0.035), z), Vector3(wide - 0.14, 0.07, 0.06), FRAME)
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, 0, z), Vector3(0.05, high - 0.14, 0.05), FRAME)
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, high * 0.18, z), Vector3(wide - 0.14, 0.045, 0.045), FRAME)
	_turned(MeshKit.CONCRETE, turn, at + Vector3(0, -high * 0.5 - 0.05, -0.02), Vector3(wide + 0.22, 0.1, 0.24), _sill_stone)
	_turned(MeshKit.CONCRETE, turn, at + Vector3(0, high * 0.5 + 0.09, -0.02), Vector3(wide + 0.2, 0.18, 0.09), _sill_stone)
	if boxes and random.randf() < 0.07:
		var spot: Vector3 = at + Vector3(0, -high * 0.5 + 0.08, 0.02)
		_turned(MeshKit.WOOD, turn, spot, Vector3(wide * 0.9, 0.16, 0.16), Color(0.36, 0.24, 0.16))
		var bloom: Color = BLOOMS[random.randi() % BLOOMS.size()]
		for index: int in 16:
			_leaf(turn * (spot + Vector3(random.randf_range(-0.45, 0.45), random.randf_range(0.08, 0.22),
					random.randf_range(-0.03, 0.1))), 0.07, bloom if index % 4 == 0 else Color(0.20, 0.34, 0.13))


func _shopfront(across: float, out: float, shop: Color, detailed: bool) -> void:
	var paint: Color = Color.from_hsv(shop.h, shop.s * 0.82, shop.v * 0.72)
	var z: float = out - WALL_T * 0.5
	var open: float = across - 0.4
	# Stone piers at the ends, painted jambs beside the door, and the band over the openings.
	for side: float in [-1.0, 1.0]:
		_box(MeshKit.STONE, Vector3(side * (across - 0.2), 1.35, z + 0.01), Vector3(0.4, 2.7, WALL_T), STONE)
		_box(MeshKit.SMOOTH, Vector3(side * 0.84, 1.35, z), Vector3(0.28, 2.7, WALL_T), paint.darkened(0.25))
		var wide: float = open - 0.98
		var x: float = side * (0.98 + wide * 0.5)
		_box(MeshKit.STONE, Vector3(x, 0.27, z), Vector3(wide, 0.54, WALL_T), STONE)
		_box(MeshKit.PANE, Vector3(x, 1.62, out - 0.1), Vector3(wide, 2.16, 0.02), GLASS_COLOR)
		for bar: float in [-0.5, -0.17, 0.17, 0.5]:
			_box(MeshKit.SMOOTH, Vector3(x + bar * (wide - 0.08), 1.62, out - 0.09), Vector3(0.08, 2.16, 0.08), paint)
		for rail: float in [0.57, 2.2, 2.66]:
			_box(MeshKit.SMOOTH, Vector3(x, rail, out - 0.09), Vector3(wide, 0.08, 0.08), paint)
		if detailed:
			# Lit shelves of goods behind the glass.
			for shelf: float in [0.75, 1.4]:
				_box(MeshKit.WOOD, Vector3(x, shelf, out - 0.3), Vector3(wide - 0.3, 0.05, 0.28), Color(0.55, 0.40, 0.26))
				for item: int in 7:
					_goods(Vector3(x + (item - 3) * wide * 0.125, shelf + 0.025, out - 0.3))
			_box(MeshKit.GLOW, Vector3(x, 2.5, out - 0.26), Vector3(wide - 0.4, 0.05, 0.12), Color(1.0, 0.86, 0.62))
		_awning(x, out, wide + 0.3, paint)
	_box(_wall, Vector3(0, 3.0, z), Vector3(across * 2, 0.6, WALL_T), _color)
	_box(MeshKit.SMOOTH, Vector3(0, 2.83, out + 0.01), Vector3(across * 2 - 0.1, 0.22, 0.06), paint.darkened(0.3))
	# The door, set back in its frame, with panels, a fanlight, a handle and a step.
	_box(MeshKit.SMOOTH, Vector3(0, 1.17, out - 0.19), Vector3(1.16, 2.34, 0.06), paint)
	for panel: Vector2 in [Vector2(-1, 0.55), Vector2(1, 0.55), Vector2(-1, 1.65), Vector2(1, 1.65)]:
		_box(MeshKit.SMOOTH, Vector3(panel.x * 0.27, panel.y, out - 0.15), Vector3(0.38, 0.8, 0.03), paint.darkened(0.18))
		_box(MeshKit.SMOOTH, Vector3(panel.x * 0.27, panel.y, out - 0.135), Vector3(0.26, 0.66, 0.02), paint.lightened(0.05))
	_box(MeshKit.GLASS, Vector3(0, 2.55, out - 0.18), Vector3(1.16, 0.34, 0.03), GLASS_COLOR)
	_box(MeshKit.SMOOTH, Vector3(0, 2.36, out - 0.13), Vector3(1.4, 0.09, 0.12), FRAME)
	for side: float in [-0.64, 0.64]:
		_box(MeshKit.SMOOTH, Vector3(side, 1.36, out - 0.11), Vector3(0.12, 2.72, 0.16), FRAME)
	_box(MeshKit.METAL, Vector3(0.4, 1.08, out - 0.11), Vector3(0.05, 0.22, 0.05), BRASS)
	_box(MeshKit.METAL, Vector3(0, 0.85, out - 0.155), Vector3(0.34, 0.07, 0.02), BRASS)
	_box(MeshKit.CONCRETE, Vector3(0, 0.05, out + 0.1), Vector3(1.7, 0.1, 0.5), STONE)
	if detailed:
		for side: float in [-0.86, 0.86]:
			_box(MeshKit.METAL, Vector3(side, 2.28, out + 0.14), Vector3(0.06, 0.06, 0.26), DARK)
			_box(MeshKit.GLOW, Vector3(side, 2.1, out + 0.25), Vector3(0.13, 0.22, 0.13), Color(1.0, 0.82, 0.52))
			_box(MeshKit.METAL, Vector3(side, 2.24, out + 0.25), Vector3(0.2, 0.05, 0.2), DARK)


## A parcel, a bottle or a jar on a shelf.
func _goods(at: Vector3) -> void:
	var color: Color = Color.from_hsv(random.randf(), random.randf_range(0.2, 0.55), random.randf_range(0.45, 0.85))
	var spot: Vector3 = _origin + _basis * at
	var radius: float = random.randf_range(0.05, 0.1)
	match random.randi() % 3:
		0:
			var tall: float = random.randf_range(0.14, 0.32)
			_box(MeshKit.SMOOTH, at + Vector3(0, tall * 0.5, 0), Vector3(random.randf_range(0.14, 0.3), tall, 0.14), color)
		1:
			kit.detail().cylinder(MeshKit.SMOOTH, spot, radius, 0.22, color, radius, 10)
			kit.detail().cylinder(MeshKit.SMOOTH, spot + Vector3(0, 0.22, 0), radius, 0.07, color, 0.025, 10)
			kit.detail().cylinder(MeshKit.METAL, spot + Vector3(0, 0.29, 0), 0.025, 0.09, BRASS, -1.0, 8)
		_:
			kit.detail().sphere(MeshKit.SMOOTH, spot + Vector3(0, radius * 1.25, 0), Vector3(radius * 1.3, radius * 1.25,
					radius * 1.3), color, 8, 12)
			kit.detail().cylinder(MeshKit.METAL, spot + Vector3(0, radius * 2.35, 0), radius * 0.6, 0.04, BRASS, -1.0, 10)


## A canvas awning in the street's colour over one shop window.
func _awning(x: float, out: float, wide: float, color: Color) -> void:
	var tilt: Basis = Basis(Vector3.RIGHT, 0.5)
	var cloth: Color = color.lightened(0.18)
	kit.box(MeshKit.FABRIC, _origin + _basis * Vector3(x, 2.62, out + 0.42), Vector3(wide, 0.04, 0.95), cloth, _basis * tilt)
	_box(MeshKit.FABRIC, Vector3(x, 2.3, out + 0.84), Vector3(wide, 0.2, 0.03), cloth)
	for side: float in [-0.5, 0.5]:
		kit.box(MeshKit.METAL, _origin + _basis * Vector3(x + side * wide, 2.45, out + 0.42),
				Vector3(0.03, 0.03, 0.95), DARK, _basis * Basis(Vector3.RIGHT, 0.2))


func _pipes(height: float) -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = _origin + _basis * Vector3(side * (_half - 0.14), 0, _depth + 0.08)
		kit.cylinder(MeshKit.METAL, at, 0.055, height - 0.3, Color(0.22, 0.24, 0.25), -1.0, 8)
		_box(MeshKit.METAL, Vector3(side * (_half - 0.14), height - 0.42, _depth + 0.1), Vector3(0.24, 0.24, 0.18), DARK)
		var y: float = 0.6
		while y < height - 0.8:
			_box(MeshKit.METAL, Vector3(side * (_half - 0.14), y, _depth + 0.05), Vector3(0.17, 0.05, 0.1), DARK)
			y += 1.9


func _cornice(y: float, width: float, depth: float, out: float) -> void:
	_box(MeshKit.CONCRETE, Vector3(0, y + 0.07, 0), Vector3(width + out * 2.0, 0.1, depth + out * 2.0), _sill_stone)
	_box(MeshKit.CONCRETE, Vector3(0, y - 0.03, 0), Vector3(width + out, 0.11, depth + out), _sill_stone.darkened(0.08))
	_box(MeshKit.CONCRETE, Vector3(0, y - 0.14, 0), Vector3(width + out * 0.35, 0.12, depth + out * 0.35), STONE)


func _roof(width: float, depth: float, height: float, detailed: bool) -> void:
	if random.randf() < 0.45:
		var rise: float = 1.5 + random.randf() * 0.9
		var roof: Color = ROOFS[random.randi() % ROOFS.size()]
		kit.gable(MeshKit.ROOF, _origin + Vector3(0, height + 0.12, 0), Vector3(width + 0.4, rise, depth + 0.4),
				roof, _basis, _color)
		_box(MeshKit.METAL, Vector3(0, height + rise + 0.14, 0), Vector3(width + 0.45, 0.1, 0.2), DARK)
		_box(MeshKit.METAL, Vector3(0, height + 0.15, depth * 0.5 + 0.24), Vector3(width + 0.4, 0.1, 0.14), DARK)
		if detailed:
			var chimney: Vector3 = Vector3(width * random.randf_range(-0.3, 0.3), height + rise * 0.55, -depth * 0.2)
			_box(MeshKit.BRICK, chimney + Vector3(0, 0.45, 0), Vector3(0.9, 1.6, 0.55), BRICKS[0])
			_box(MeshKit.CONCRETE, chimney + Vector3(0, 1.3, 0), Vector3(1.04, 0.1, 0.7), STONE)
			for pot: float in [-0.22, 0.22]:
				kit.cylinder(MeshKit.SMOOTH, _origin + _basis * (chimney + Vector3(pot, 1.35, 0)), 0.11, 0.34,
						Color(0.62, 0.36, 0.24), 0.09, 8)
		return
	# A flat roof behind a parapet, with the things that live up there.
	_box(MeshKit.ASPHALT, Vector3(0, height + 0.06, 0), Vector3(width - 0.3, 0.1, depth - 0.3), Color(0.30, 0.30, 0.31))
	for side: float in [-1.0, 1.0]:
		_box(_wall, Vector3(0, height + 0.34, side * (_depth - 0.11)), Vector3(_half * 2, 0.56, 0.22), _color)
		_box(_wall, Vector3(side * (_half - 0.11), height + 0.34, 0), Vector3(0.22, 0.56, _depth * 2 - 0.44), _color)
		_box(MeshKit.CONCRETE, Vector3(0, height + 0.66, side * (_depth - 0.11)), Vector3(width + 0.04, 0.1, 0.34), _sill_stone)
		_box(MeshKit.CONCRETE, Vector3(side * (_half - 0.11), height + 0.66, 0), Vector3(0.34, 0.1, depth - 0.44), _sill_stone)
	if not detailed:
		return
	var unit: Vector3 = Vector3(random.randf_range(-2.0, 2.0), height + 0.5, random.randf_range(-2.0, 0.5))
	_box(MeshKit.METAL, unit, Vector3(1.4, 0.8, 1.0), Color(0.62, 0.64, 0.64))
	_box(MeshKit.SMOOTH, unit + Vector3(0, 0, 0.51), Vector3(1.1, 0.55, 0.02), DARK)
	for vent: int in 3:
		var at: Vector3 = Vector3(random.randf_range(-3.0, 3.0), height + 0.1, random.randf_range(-3.0, 2.0))
		kit.cylinder(MeshKit.METAL, _origin + _basis * at, 0.1, 0.7, Color(0.55, 0.56, 0.58), -1.0, 8)
		kit.cylinder(MeshKit.METAL, _origin + _basis * (at + Vector3(0, 0.7, 0)), 0.18, 0.1, DARK, 0.04, 8)


func _leaf(at: Vector3, size: float, color: Color) -> void:
	var a: Vector3 = Vector3(random.randf() - 0.5, random.randf() - 0.5, random.randf() - 0.5).normalized() * size
	var b: Vector3 = a.cross(Vector3(random.randf() - 0.5, 1.0, random.randf() - 0.5)).normalized() * size * 0.7
	var spot: Vector3 = _origin + _basis * at
	kit.detail().triangle(MeshKit.LEAF, spot - a, spot + b, spot + a, color, a.cross(b).normalized())


## A box in the house's own frame: x across the front, z out of the front.
func _box(kind: StringName, at: Vector3, size: Vector3, color: Color) -> void:
	kit.box(kind, _origin + _basis * at, size, color, _basis)


func _turned(kind: StringName, turn: Basis, at: Vector3, size: Vector3, color: Color) -> void:
	kit.box(kind, _origin + _basis * (turn * at), size, color, _basis * turn)
