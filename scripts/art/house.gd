# One townhouse drawn into a MeshKit: walls, corner stones, windows with shutters and flower
# boxes, shopfront, awning, roof and chimney. It stays inside the collision box up to the roof.
class_name House
extends RefCounted

const TRIM: Color = Color(0.97, 0.94, 0.87)
const FRAME: Color = Color(1.0, 0.98, 0.93)
const GLASS_COLOR: Color = Color(0.34, 0.52, 0.66)
const STONE: Color = Color(0.72, 0.68, 0.62)
const ROOFS: Array[Color] = [Color(0.78, 0.34, 0.24), Color(0.66, 0.27, 0.22), Color(0.86, 0.45, 0.24),
		Color(0.36, 0.42, 0.56)]
const SHUTTERS: Array[Color] = [Color(0.16, 0.45, 0.42), Color(0.20, 0.34, 0.62), Color(0.55, 0.20, 0.24),
		Color(0.92, 0.70, 0.22)]
const BLOOMS: Array[Color] = [Color(0.95, 0.35, 0.45), Color(1.0, 0.80, 0.20), Color(0.98, 0.97, 0.95),
		Color(0.72, 0.45, 0.90)]

var kit: MeshKit
var random: RandomNumberGenerator
var _basis: Basis
var _origin: Vector3
var _half: float
var _depth: float


func _init(mesh_kit: MeshKit, rng: RandomNumberGenerator) -> void:
	kit = mesh_kit
	random = rng


## `origin` is the middle of the footprint at ground level; `front` is the way the door faces.
func build(origin: Vector3, width: float, depth: float, height: float, front: Vector3, color: Color,
		shop: Color, detailed: bool = true) -> void:
	_origin = origin
	_basis = Basis(Vector3.UP.cross(front), Vector3.UP, front)
	_half = width * 0.5
	_depth = depth * 0.5
	var roof: Color = ROOFS[random.randi() % ROOFS.size()]
	var shutter: Color = SHUTTERS[random.randi() % SHUTTERS.size()]
	_box(MeshKit.PLASTER, Vector3(0, height * 0.5, 0), Vector3(width - 0.1, height, depth - 0.1), color)
	_box(MeshKit.BRICK, Vector3(0, 0.35, 0), Vector3(width, 0.7, depth), STONE)
	_cornice(height, width, depth)
	_cornice(3.3, width, depth)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var step: int = 0
		var y: float = 0.9
		while y < height - 0.3:
			var long: float = 0.62 if step % 2 == 0 else 0.44
			_box(MeshKit.SMOOTH, Vector3(corner.x * (_half - long * 0.5), y, corner.y * (_depth - long * 0.5)),
					Vector3(long, 0.38, long), TRIM)
			y += 0.46
			step += 1
	var sides: int = 4 if detailed else 1
	for side: int in sides:
		_facade(side, height, shutter, shop, side == 0, detailed)
	_roof(width, depth, height, color, roof, detailed)


## Draws on one wall. side 0 is the front, then right, back, left.
func _facade(side: int, height: float, shutter: Color, shop: Color, front: bool, detailed: bool) -> void:
	var turn: Basis = Basis(Vector3.UP, side * PI * 0.5)
	var across: float = _half if side % 2 == 0 else _depth
	var out: float = _depth if side % 2 == 0 else _half
	var columns: int = maxi(int(across * 2.0 / 3.0), 1)
	var spacing: float = across * 2.0 / columns
	var floor_y: float = 4.6
	while floor_y < height - 0.9:
		for column: int in columns:
			var x: float = -across + spacing * (column + 0.5)
			# No flower boxes right above the shop, where the street sign hangs.
			var flowers: bool = floor_y > 5.0 if front else random.randf() < 0.35
			_window(turn, Vector3(x, floor_y, out), shutter, detailed and flowers)
		floor_y += 2.7
	if front:
		_shopfront(across, out, shop, detailed)
	else:
		for column: int in columns:
			var x: float = -across + spacing * (column + 0.5)
			_window(turn, Vector3(x, 1.9, out), shutter, false)
		if detailed:
			# A drain pipe breaks up the plain walls.
			_turned(MeshKit.METAL, turn, Vector3(across - 0.7, height * 0.5, out + 0.02),
					Vector3(0.1, height - 0.2, 0.1), Color(0.35, 0.5, 0.48))


func _window(turn: Basis, at: Vector3, shutter: Color, flowers: bool) -> void:
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, 0, 0.02), Vector3(1.14, 1.54, 0.08), FRAME)
	var lit: bool = random.randf() < 0.12
	_turned(MeshKit.GLOW if lit else MeshKit.GLASS, turn, at + Vector3(0, 0, 0.07),
			Vector3(0.9, 1.3, 0.02), Color(1.0, 0.82, 0.5) if lit else GLASS_COLOR)
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, 0, 0.09), Vector3(0.07, 1.3, 0.03), FRAME)
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, 0.18, 0.09), Vector3(0.9, 0.07, 0.03), FRAME)
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, 0.9, 0.09), Vector3(1.36, 0.16, 0.16), TRIM)
	_turned(MeshKit.SMOOTH, turn, at + Vector3(0, -0.84, 0.12), Vector3(1.34, 0.13, 0.22), TRIM)
	for side: float in [-1.0, 1.0]:
		_turned(MeshKit.WOOD, turn, at + Vector3(side * 0.8, 0, 0.06), Vector3(0.36, 1.46, 0.07), shutter)
	if flowers:
		_turned(MeshKit.WOOD, turn, at + Vector3(0, -1.03, 0.2), Vector3(1.1, 0.24, 0.26), Color(0.45, 0.29, 0.18))
		var bloom: Color = BLOOMS[random.randi() % BLOOMS.size()]
		for index: int in 5:
			var spot: Vector3 = turn * (at + Vector3(-0.44 + index * 0.22, -0.86, 0.22))
			kit.detail().sphere(MeshKit.LEAF, _origin + _basis * spot, Vector3.ONE * 0.13, Color(0.28, 0.55, 0.22), 4, 6)
			kit.detail().sphere(MeshKit.SMOOTH, _origin + _basis * (spot + Vector3(0, 0.1, 0.03)), Vector3.ONE * 0.07,
					bloom, 3, 5)


func _shopfront(across: float, out: float, shop: Color, detailed: bool) -> void:
	_box(MeshKit.WOOD, Vector3(0, 1.3, out - 0.02), Vector3(1.55, 2.6, 0.1), shop.darkened(0.35))
	_box(MeshKit.SMOOTH, Vector3(0, 1.3, out + 0.04), Vector3(1.2, 2.3, 0.04), shop.darkened(0.15))
	_box(MeshKit.GLASS, Vector3(0, 1.75, out + 0.07), Vector3(0.7, 0.9, 0.02), GLASS_COLOR)
	kit.detail().sphere(MeshKit.METAL, _origin + _basis * Vector3(0.42, 1.15, out + 0.14), Vector3.ONE * 0.08,
			Color(0.95, 0.76, 0.3), 4, 6)
	_box(MeshKit.PAVING, Vector3(0, 0.06, out + 0.2), Vector3(1.9, 0.12, 0.5), STONE)
	var room: float = across - 1.2
	for side: float in [-1.0, 1.0]:
		var x: float = side * (0.95 + room * 0.45)
		var wide: float = minf(room * 0.85, 2.6)
		_box(MeshKit.SMOOTH, Vector3(x, 1.55, out + 0.02), Vector3(wide + 0.22, 1.9, 0.08), FRAME)
		_box(MeshKit.GLOW, Vector3(x, 1.55, out + 0.07), Vector3(wide, 1.68, 0.02), Color(0.85, 0.66, 0.40))
		for bar: float in [-0.33, 0.33]:
			_box(MeshKit.SMOOTH, Vector3(x + bar * wide, 1.55, out + 0.09), Vector3(0.07, 1.68, 0.03), FRAME)
		if detailed:
			for item: int in 4:
				var spot: Vector3 = Vector3(x + (item - 1.5) * wide * 0.22, 0.95, out + 0.12)
				kit.detail().sphere(MeshKit.SMOOTH, _origin + _basis * spot, Vector3.ONE * 0.14,
						BLOOMS[random.randi() % BLOOMS.size()], 4, 6)
	# Striped awning across the whole front.
	var stripes: int = int(across * 2.0 / 0.6)
	var wide_stripe: float = across * 2.0 / maxi(stripes, 1)
	var tilt: Basis = Basis(Vector3.RIGHT, 0.42)
	for index: int in stripes:
		var color: Color = shop if index % 2 == 0 else FRAME
		var x: float = -across + wide_stripe * (index + 0.5)
		var at: Vector3 = Vector3(x, 2.86, out + 0.45)
		kit.box(MeshKit.SMOOTH, _origin + _basis * at, Vector3(wide_stripe, 0.07, 1.0), color, _basis * tilt)
		kit.box(MeshKit.SMOOTH, _origin + _basis * Vector3(x, 2.58, out + 0.9),
				Vector3(wide_stripe, 0.22, 0.04), color, _basis)


func _cornice(y: float, width: float, depth: float) -> void:
	_box(MeshKit.SMOOTH, Vector3(0, y, 0), Vector3(width + 0.26, 0.2, depth + 0.26), TRIM)
	_box(MeshKit.SMOOTH, Vector3(0, y - 0.16, 0), Vector3(width + 0.08, 0.14, depth + 0.08), STONE)


func _roof(width: float, depth: float, height: float, wall: Color, roof: Color, detailed: bool) -> void:
	var rise: float = 2.0 + random.randf() * 0.8
	var cross: bool = random.randf() < 0.35
	var basis: Basis = _basis * Basis(Vector3.UP, PI * 0.5) if cross else _basis
	var size: Vector3 = Vector3(depth + 0.5, rise, width + 0.5) if cross else Vector3(width + 0.5, rise, depth + 0.5)
	kit.gable(MeshKit.ROOF, _origin + Vector3(0, height + 0.08, 0), size, roof, basis, wall)
	_box(MeshKit.SMOOTH, Vector3(0, height + rise + 0.1, 0),
			Vector3(0.22, 0.16, size.x) if cross else Vector3(size.x, 0.16, 0.22), roof.darkened(0.3))
	if not detailed:
		return
	var at: Vector3 = Vector3(width * random.randf_range(-0.3, 0.3), height + rise * 0.6, -depth * 0.22)
	_box(MeshKit.BRICK, at + Vector3(0, 0.5, 0), Vector3(0.7, 1.6, 0.7), Color(0.72, 0.38, 0.28))
	_box(MeshKit.SMOOTH, at + Vector3(0, 1.38, 0), Vector3(0.9, 0.18, 0.9), STONE)
	if not cross:
		# A dormer window looking over the street.
		var dormer: Vector3 = Vector3(random.randf_range(-0.25, 0.25) * width, height + rise * 0.42, depth * 0.27)
		_box(MeshKit.PLASTER, dormer, Vector3(1.3, 1.1, 1.3), wall)
		_box(MeshKit.GLASS, dormer + Vector3(0, 0, 0.67), Vector3(0.7, 0.7, 0.03), GLASS_COLOR)
		_box(MeshKit.SMOOTH, dormer + Vector3(0, 0, 0.66), Vector3(0.86, 0.86, 0.02), FRAME)
		kit.gable(MeshKit.ROOF, _origin + _basis * (dormer + Vector3(0, 0.55, 0)), Vector3(1.6, 0.7, 1.6),
				roof, _basis * Basis(Vector3.UP, PI * 0.5), wall)


## A box in the house's own frame: x across the front, z out of the front.
func _box(kind: StringName, at: Vector3, size: Vector3, color: Color) -> void:
	kit.box(kind, _origin + _basis * at, size, color, _basis)


func _turned(kind: StringName, turn: Basis, at: Vector3, size: Vector3, color: Color) -> void:
	kit.box(kind, _origin + _basis * (turn * at), size, color, _basis * turn)
