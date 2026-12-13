# Tabletop Town's art: a miniature city on a giant desk. Books are the buildings, rulers the
# bridges, spilled ink the canal, and a desk lamp the sun. Collision matches CityBuilder's rules.
extends RefCounted

const DESK: Color = Color(0.80, 0.56, 0.33)
const DESK_SIDE: Color = Color(0.45, 0.29, 0.18)
const MAT: Color = Color(0.22, 0.48, 0.40)
const MAT_LINE: Color = Color(0.55, 0.76, 0.66)
const PAPER: Color = Color(0.96, 0.94, 0.86)
const PAGES: Color = Color(0.95, 0.90, 0.76)
const PAGE_LINE: Color = Color(0.68, 0.61, 0.48)
const RULE_BLUE: Color = Color(0.50, 0.66, 0.86)
const RULER: Color = Color(0.97, 0.78, 0.30)
const GOLD: Color = Color(0.98, 0.78, 0.25)
const STEEL: Color = Color(0.74, 0.77, 0.82)
const COVERS: Array[Color] = [Color(0.62, 0.20, 0.22), Color(0.18, 0.30, 0.52), Color(0.20, 0.42, 0.30),
		Color(0.80, 0.52, 0.18), Color(0.42, 0.24, 0.48), Color(0.16, 0.45, 0.50), Color(0.85, 0.80, 0.68)]


static func ground(parent: Node3D, layout: CityLayout, kit: MeshKit) -> void:
	var half: float = layout.n("bound_half")
	var inner: float = layout.n("island_half")
	var outer: float = layout.canal_outer()
	var floor_y: float = layout.n("water_floor_y")
	CityBuilder._slab(parent, kit, Rect2(-inner, -inner, inner * 2, inner * 2), 0.0, -floor_y,
			MeshKit.WOOD, DESK, DESK_SIDE)
	for rect: Rect2 in [Rect2(-half, -half, half * 2, half - outer), Rect2(-half, outer, half * 2, half - outer),
			Rect2(-half, -outer, half - outer, outer * 2), Rect2(outer, -outer, half - outer, outer * 2)]:
		CityBuilder._slab(parent, kit, rect, 0.0, -floor_y, MeshKit.WOOD, DESK, DESK_SIDE)
	# The desk runs on beyond the walls, under the lamp and the mug.
	for side: float in [-1.0, 1.0]:
		kit.box(MeshKit.WOOD, Vector3(0, -0.6, side * (half + 20)), Vector3(half * 2 + 80, 1.0, 40), DESK.darkened(0.08))
		kit.box(MeshKit.WOOD, Vector3(side * (half + 20), -0.6, 0), Vector3(40, 1.0, half * 2), DESK.darkened(0.08))
	CityBuilder._slab(parent, kit, Rect2(-outer, -outer, outer * 2, outer * 2), floor_y, 1.0, MeshKit.SMOOTH,
			Color(0.10, 0.07, 0.22), DESK_SIDE)
	# A green cutting mat with its grid under each block.
	var side: float = layout.n("block_size")
	for quadrant: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var centre: Vector2 = quadrant * layout.n("block_center")
		if centre.y > layout.z_max():
			continue
		kit.box(MeshKit.SMOOTH, Vector3(centre.x, 0.008, centre.y), Vector3(side, 0.012, side), MAT)
		for line: int in 10:
			var at: float = -side * 0.5 + side * line / 9.0
			kit.box(MeshKit.SMOOTH, Vector3(centre.x + at, 0.018, centre.y), Vector3(0.07, 0.008, side), MAT_LINE)
			kit.box(MeshKit.SMOOTH, Vector3(centre.x, 0.019, centre.y + at), Vector3(side, 0.008, 0.07), MAT_LINE)
	# The plaza is a sheet of ruled paper.
	var sheet: float = inner - 1.5
	kit.box(MeshKit.SMOOTH, Vector3(0, 0.008, 0), Vector3(sheet * 2, 0.012, sheet * 2), PAPER)
	var z: float = -sheet + 2.0
	while z < sheet - 0.5:
		kit.box(MeshKit.SMOOTH, Vector3(0, 0.017, z), Vector3(sheet * 2, 0.006, 0.08), RULE_BLUE)
		z += 1.6
	kit.box(MeshKit.SMOOTH, Vector3(-sheet + 3.0, 0.019, 0), Vector3(0.12, 0.006, sheet * 2), Color(0.90, 0.35, 0.35))
	# Steel edging along both banks, broken where bridges land.
	var bridge: float = layout.n("bridge_width")
	for edge: float in [inner, outer]:
		var lift: float = -0.25 if edge == inner else 0.25
		for way: float in [-1.0, 1.0]:
			for part: float in [-1.0, 1.0]:
				var length: float = edge - bridge * 0.5
				var mid: float = part * (bridge * 0.5 + length * 0.5)
				kit.box(MeshKit.METAL, Vector3(mid, 0.05, way * (edge + lift)), Vector3(length, 0.1, 0.5), STEEL)
				kit.box(MeshKit.METAL, Vector3(way * (edge + lift), 0.05, mid), Vector3(0.5, 0.1, length), STEEL)
	# Four ruler bridges with a pencil for a handrail on each side.
	var span: float = outer - inner
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		var centre: Vector3 = turn * Vector3(0, 0, inner + span * 0.5)
		var size: Vector3 = (turn * Vector3(bridge, -floor_y, span)).abs()
		CityBuilder._solid(parent, centre + Vector3(0, floor_y * 0.5, 0), size)
		kit.box(MeshKit.WOOD, centre + Vector3(0, floor_y * 0.5 - 0.02, 0), size, RULER.darkened(0.25))
		kit.box(MeshKit.SMOOTH, centre + Vector3(0, 0.006, 0), Vector3(size.x, 0.012, size.z), RULER)
		for tick: int in 17:
			var long: float = 1.2 if tick % 4 == 0 else 0.6
			for way: float in [-1.0, 1.0]:
				kit.box(MeshKit.SMOOTH, centre + turn * Vector3(way * (bridge * 0.5 - 0.3 - long * 0.5), 0.015,
						-span * 0.5 + span * tick / 16.0), (turn * Vector3(long, 0.006, 0.08)).abs(), Tokens.INK)
		for way: float in [-1.0, 1.0]:
			var rail: Vector3 = centre + turn * Vector3(way * (bridge * 0.5 - 0.12), 0.75, -span * 0.5)
			pencil(kit, rail, turn * Vector3(0, 0, 1), span, 0.16,
					Color(1.0, 0.76, 0.16) if way > 0 else Color(0.85, 0.25, 0.22))
			for post: float in [0.12, 0.5, 0.88]:
				kit.cylinder(MeshKit.METAL, rail + turn * Vector3(0, -0.75, span * post), 0.07, 0.65, STEEL, 0.07, 6)


## A pencil from `from`, `length` long towards `along`.
static func pencil(kit: MeshKit, from: Vector3, along: Vector3, length: float, radius: float, color: Color) -> void:
	var axis: Vector3 = along.normalized()
	var basis: Basis = Basis.IDENTITY
	if absf(axis.y) < 0.99:
		basis = Basis(Vector3.UP.cross(axis).normalized(), Vector3.UP.angle_to(axis))
	var tip: float = minf(radius * 3.0, length * 0.2)
	var rubber: float = minf(radius * 1.6, length * 0.1)
	kit.cylinder(MeshKit.SMOOTH, from, radius, rubber, Color(0.95, 0.55, 0.62), -1.0, 6, basis)
	kit.cylinder(MeshKit.METAL, from + axis * rubber, radius * 1.06, rubber * 0.6, STEEL, -1.0, 6, basis)
	var body: float = length - tip - rubber * 1.6
	kit.cylinder(MeshKit.SMOOTH, from + axis * rubber * 1.6, radius, body, color, -1.0, 6, basis)
	kit.cylinder(MeshKit.WOOD, from + axis * (length - tip), radius, tip * 0.7, Color(0.92, 0.72, 0.50),
			radius * 0.3, 6, basis)
	kit.cylinder(MeshKit.SMOOTH, from + axis * (length - tip * 0.3), radius * 0.3, tip * 0.3, Tokens.INK, 0.0, 6, basis)


## A tower of hardbacks, one per floor, spines to the front, with the door cut into the lowest.
static func book(kit: MeshKit, random: RandomNumberGenerator, origin: Vector3, width: float, depth: float,
		height: float, front: Vector3, color: Color) -> void:
	var basis: Basis = Basis(Vector3.UP.cross(front), Vector3.UP, front)
	var floors: int = maxi(roundi(height / 3.0), 1)
	var thick: float = height / floors
	var out: float = depth * 0.5
	for floor_index: int in floors:
		var wide: float = width - (0.0 if floor_index == 0 else random.randf_range(0.0, 0.5))
		var cover: Color = color.darkened(0.18) if floor_index % 2 == 1 else color
		var base: Vector3 = Vector3(0, thick * floor_index, 0)
		var put: Callable = func(kind: StringName, at: Vector3, size: Vector3, tint: Color) -> void:
			kit.box(kind, origin + basis * (at + base), size, tint, basis)
		put.call(MeshKit.SMOOTH, Vector3(0, 0.14, 0), Vector3(wide, 0.28, depth), cover)
		put.call(MeshKit.SMOOTH, Vector3(0, thick - 0.14, 0), Vector3(wide, 0.28, depth), cover)
		put.call(MeshKit.PLASTER, Vector3(0, thick * 0.5, -0.1), Vector3(wide - 0.5, thick - 0.5, depth - 0.45), PAGES)
		for line: float in [0.3, 0.5, 0.7]:
			put.call(MeshKit.SMOOTH, Vector3(0, thick * line, -0.1), Vector3(wide - 0.47, 0.045, depth - 0.42), PAGE_LINE)
		# The spine, with gold bands near its ends.
		put.call(MeshKit.SMOOTH, Vector3(0, thick * 0.5, out - 0.2), Vector3(wide, thick, 0.4), cover)
		for end: float in [-1.0, 1.0]:
			for band: float in [0.5, 0.82]:
				put.call(MeshKit.METAL, Vector3(end * (wide * 0.5 - band), thick * 0.5, out + 0.01),
						Vector3(0.14, thick - 0.1, 0.04), GOLD)
		if floor_index > 0:
			for window: float in [-2.2, 0.0, 2.2]:
				var lit: bool = random.randf() < 0.3
				put.call(MeshKit.SMOOTH, Vector3(window, thick * 0.55, out + 0.01), Vector3(1.2, 1.4, 0.05), PAGES)
				put.call(MeshKit.GLOW if lit else MeshKit.GLASS, Vector3(window, thick * 0.55, out + 0.05),
						Vector3(0.95, 1.15, 0.03), Color(1.0, 0.82, 0.5) if lit else House.GLASS_COLOR)
	# Door with a paper label for an awning, and a window each side.
	var face: Callable = func(kind: StringName, at: Vector3, size: Vector3, tint: Color) -> void:
		kit.box(kind, origin + basis * at, size, tint, basis)
	face.call(MeshKit.WOOD, Vector3(0, 1.25, out + 0.02), Vector3(1.6, 2.5, 0.08), DESK_SIDE)
	face.call(MeshKit.SMOOTH, Vector3(0, 1.2, out + 0.07), Vector3(1.2, 2.2, 0.04), color.darkened(0.45))
	face.call(MeshKit.METAL, Vector3(0.4, 1.15, out + 0.12), Vector3(0.12, 0.12, 0.08), GOLD)
	face.call(MeshKit.SMOOTH, Vector3(0, 2.75, out + 0.35), Vector3(2.4, 0.12, 0.7), PAGES)
	for way: float in [-1.0, 1.0]:
		face.call(MeshKit.SMOOTH, Vector3(way * 2.5, 1.5, out + 0.02), Vector3(1.8, 1.6, 0.06), PAGES)
		face.call(MeshKit.GLOW, Vector3(way * 2.5, 1.5, out + 0.07), Vector3(1.55, 1.35, 0.03), Color(0.85, 0.66, 0.40))
	# A ribbon bookmark down one side, and something left on top.
	var lean: float = -1.0 if random.randf() < 0.5 else 1.0
	face.call(MeshKit.SMOOTH, Vector3(lean * (width * 0.5 + 0.02), height - 1.6, -depth * 0.2),
			Vector3(0.05, 3.2, 0.5), Tokens.ALARM_RED if lean > 0 else GOLD)
	var top: Vector3 = origin + basis * Vector3(random.randf_range(-2.5, 2.5), height, random.randf_range(-1.5, 1.0))
	match random.randi() % 3:
		0:
			coins(kit, top, random.randi_range(3, 7), 0.9)
		1:
			die(kit, top, 1.5, random.randf() * TAU)
		_:
			for index: int in 3:
				pencil(kit, top + Vector3(index * 0.4 - 0.4, 0, 0), Vector3((index - 1) * 0.3, 1, 0.1), 2.6, 0.14,
						House.BLOOMS[index])


static func coins(kit: MeshKit, at: Vector3, count: int, radius: float) -> void:
	for index: int in count:
		var shift: Vector3 = Vector3(sin(index * 2.3), 0, cos(index * 1.7)) * radius * 0.12
		kit.cylinder(MeshKit.METAL, at + shift + Vector3(0, index * radius * 0.22, 0), radius, radius * 0.18,
				GOLD.darkened(0.12 * (index % 2)), -1.0, 14)


static func die(kit: MeshKit, at: Vector3, side: float, heading: float) -> void:
	var basis: Basis = Basis(Vector3.UP, heading)
	kit.box(MeshKit.SMOOTH, at + Vector3(0, side * 0.5, 0), Vector3.ONE * side, House.FRAME, basis)
	for pip: Vector2 in [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)]:
		kit.box(MeshKit.SMOOTH, at + basis * Vector3(pip.x * side * 0.27, side, pip.y * side * 0.27),
				Vector3(0.18, 0.02, 0.18) * side, Tokens.INK, basis)
		kit.box(MeshKit.SMOOTH, at + basis * Vector3(pip.x * side * 0.27, side * (0.5 + pip.y * 0.27), side * 0.5),
				Vector3(0.18, 0.18, 0.02) * side, Tokens.INK, basis)


## The walls of town: books standing shoulder to shoulder, as on a shelf.
static func shelf(kit: MeshKit, random: RandomNumberGenerator, from: Vector3, to: Vector3, front: Vector3) -> void:
	var length: float = from.distance_to(to)
	var along: Vector3 = (to - from) / length
	var basis: Basis = Basis(Vector3.UP.cross(front), Vector3.UP, front)
	var done: float = 0.0
	while done < length - 0.5:
		var width: float = minf(random.randf_range(1.6, 3.4), length - done)
		var height: float = random.randf_range(6.5, 11.5)
		var cover: Color = COVERS[random.randi() % COVERS.size()]
		var at: Vector3 = from + along * (done + width * 0.5) - front * 3.0
		kit.box(MeshKit.SMOOTH, at + Vector3(0, height * 0.5, 0), Vector3(width - 0.1, height, 6.0), cover, basis)
		kit.box(MeshKit.PLASTER, at + Vector3(0, height + 0.02, 0) - front * 0.2,
				Vector3(width - 0.4, 0.1, 5.2), PAGES, basis)
		for y: float in [0.9, height - 1.1]:
			kit.box(MeshKit.METAL, at + front * 3.02 + Vector3(0, y, 0), Vector3(width - 0.1, 0.22, 0.05), GOLD, basis)
		kit.box(MeshKit.SMOOTH, at + front * 3.02 + Vector3(0, height * 0.62, 0),
				Vector3(width * 0.65, 1.8, 0.04), PAGES, basis)
		done += width


## The landmark: a pile of big books with a giant alarm clock on top.
static func tower(parent: Node3D, layout: CityLayout, kit: MeshKit) -> Label3D:
	var side: float = layout.data["tower"]["size"]
	var high: float = layout.data["tower"]["height"]
	CityBuilder._solid(parent, Vector3(0, high * 0.5, 0), Vector3(side, high, side))
	var base: float = high - 6.0
	for index: int in 7:
		var thick: float = base / 7.0
		var y: float = thick * index
		var cover: Color = COVERS[index % COVERS.size()]
		var turn: Basis = Basis(Vector3.UP, (index % 2) * PI * 0.5)
		kit.box(MeshKit.SMOOTH, Vector3(0, y + thick * 0.12, 0), Vector3(side, thick * 0.24, side), cover)
		kit.box(MeshKit.SMOOTH, Vector3(0, y + thick * 0.88, 0), Vector3(side, thick * 0.24, side), cover)
		kit.box(MeshKit.PLASTER, Vector3(0, y + thick * 0.5, 0), Vector3(side - 0.4, thick * 0.52, side - 0.4), PAGES)
		kit.box(MeshKit.SMOOTH, turn * Vector3(0, y + thick * 0.5, side * 0.5 - 0.15),
				Vector3(side, thick, 0.3), cover, turn)
		kit.box(MeshKit.METAL, turn * Vector3(0, y + thick * 0.5, side * 0.5 + 0.01),
				Vector3(side * 0.6, 0.16, 0.04), GOLD, turn)
	kit.box(MeshKit.SMOOTH, Vector3(0, base + 3.0, 0), Vector3(side - 0.4, 6.0, side - 0.4), Color(0.86, 0.24, 0.22))
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		var face: Vector3 = turn * Vector3(0, base + 3.0, side * 0.5 - 0.15)
		var tip: Basis = turn * Basis(Vector3.RIGHT, PI * 0.5)
		kit.cylinder(MeshKit.METAL, face, 2.75, 0.2, GOLD, -1.0, 32, tip)
		kit.cylinder(MeshKit.SMOOTH, face + turn * Vector3(0, 0, 0.14), 2.4, 0.1, House.FRAME, -1.0, 32, tip)
		for hour: int in 12:
			var at: Vector2 = Vector2.from_angle(TAU * hour / 12.0) * 2.0
			kit.box(MeshKit.SMOOTH, face + turn * Vector3(at.x, at.y, 0.27), Vector3(0.18, 0.18, 0.04), Tokens.INK, turn)
		kit.box(MeshKit.SMOOTH, face + turn * Vector3(0, 0.65, 0.3), Vector3(0.18, 1.5, 0.04), Tokens.INK, turn)
		kit.box(MeshKit.SMOOTH, face + turn * Vector3(0.5, 0, 0.31), Vector3(1.2, 0.22, 0.04), Tokens.INK, turn)
	for way: float in [-1.0, 1.0]:
		kit.cylinder(MeshKit.METAL, Vector3(way * 1.5, high, 0), 0.15, 0.7, STEEL)
		kit.sphere(MeshKit.METAL, Vector3(way * 1.7, high + 1.2, 0), Vector3(1.4, 1.0, 1.4), GOLD, 8, 14)
	kit.box(MeshKit.METAL, Vector3(0, high + 1.9, 0), Vector3(1.0, 0.45, 0.45), STEEL)
	kit.cylinder(MeshKit.METAL, Vector3(0, high, 0), 0.1, 1.9, STEEL)
	return CityBuilder._text(parent, Vector3(0, high + 9.0, 0), "", 3.0)


static func dressing(layout: CityLayout, kit: MeshKit, random: RandomNumberGenerator) -> void:
	var half: float = layout.n("bound_half")
	var inner: float = layout.n("island_half")
	var outer: float = layout.canal_outer()
	# Drawing pins stand in for lamps along the banks.
	for reach: float in [inner - 0.9, outer + 0.9]:
		for along: float in [-reach + 0.9, -reach * 0.55, -4.5, 4.5, reach * 0.55, reach - 0.9]:
			_pin(kit, Vector3(along, 0, -reach), 0)
			_pin(kit, Vector3(along, 0, reach), 1)
			if absf(along) < reach - 1.0:
				_pin(kit, Vector3(-reach, 0, along), 2)
				_pin(kit, Vector3(reach, 0, along), 3)
	# A pencil cup and loose change in each corner of the plaza.
	for quadrant: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var cup: Vector3 = Vector3(quadrant.x * (inner - 3.0), 0, quadrant.y * (inner - 3.0))
		kit.cylinder(MeshKit.SMOOTH, cup, 1.0, 2.0, Tokens.CASH_MINT, -1.0, 16)
		for index: int in 5:
			var lean: Vector3 = Vector3(random.randf_range(-0.25, 0.25), 1, random.randf_range(-0.25, 0.25))
			pencil(kit, cup + Vector3(random.randf_range(-0.4, 0.4), 0.5, random.randf_range(-0.4, 0.4)), lean,
					random.randf_range(2.8, 3.8), 0.14, House.SHUTTERS[index % House.SHUTTERS.size()])
		coins(kit, Vector3(quadrant.x * (inner - 1.5), 0, quadrant.y * (inner - 6.0)), 4, 0.55)
		coins(kit, Vector3(quadrant.x * (inner - 6.0), 0, quadrant.y * (inner - 1.5)), 2, 0.55)
	# A coin stack against one side wall of each tower.
	for id: String in layout.buildings:
		var data: Dictionary = layout.buildings[id]
		var centre: Vector3 = data["center"]
		var face: Vector3 = data["face"]
		var across: Vector3 = Vector3.UP.cross(face)
		var side: float = -1.0 if int(data["index"]) % 2 == 0 else 1.0
		coins(kit, Vector3(centre.x, 0, centre.z) + across * side * (float(data["width"]) * 0.5 + 0.45)
				+ face * random.randf_range(-2.5, 2.5), random.randi_range(2, 6), 0.45)
	# Paper-clip chains strung over the lanes between blocks.
	var near: float = layout.n("block_center") - layout.n("block_size") * 0.5
	for along: float in [36.0, 46.0, 56.0]:
		for sign: float in [-1.0, 1.0]:
			if sign * along < layout.z_max():
				_clips(kit, Vector3(-near, 6.4, sign * along), Vector3(near, 6.4, sign * along))
			_clips(kit, Vector3(sign * along, 6.4, -near), Vector3(sign * along, 6.4, near))
	# Giant pencils and dice along the shelves.
	for along: float in [-52.0, -26.0, 26.0, 52.0]:
		var color: Color = House.BLOOMS[0] if along < 0.0 else GOLD
		pencil(kit, Vector3(along - 5.0, 0.4, -half + 0.6), Vector3.RIGHT, 10.0, 0.4, color)
		if along < layout.z_max() - 8.0:
			pencil(kit, Vector3(-half + 0.6, 0.4, along - 5.0), Vector3.BACK, 10.0, 0.4, Tokens.CASH_MINT)
			die(kit, Vector3(half - 1.4, 0, along), 2.0, random.randf() * 0.6)
	# Paper boats and floating erasers on the ink.
	var middle: float = (inner + outer) * 0.5
	var water: float = layout.n("water_surface_y")
	for spot: Vector3 in [Vector3(-9, water, middle), Vector3(middle, water, -9), Vector3(10, water, -middle)]:
		var basis: Basis = Basis(Vector3.UP, random.randf() * TAU)
		kit.box(MeshKit.SMOOTH, spot + Vector3(0, 0.1, 0), Vector3(1.0, 0.35, 2.0), PAPER, basis)
		for way: float in [-1.0, 1.0]:
			kit.triangle(MeshKit.SMOOTH, spot + basis * Vector3(0, 0.25, -0.8), spot + basis * Vector3(0, 0.25, 0.8),
					spot + basis * Vector3(0, 1.3, 0), PAPER, basis * Vector3(way, 0, 0))
	for spot: Vector3 in [Vector3(-middle, water, 9), Vector3(middle, water, 11), Vector3(11, water, middle)]:
		var basis: Basis = Basis(Vector3.UP, random.randf() * TAU)
		kit.box(MeshKit.SMOOTH, spot + Vector3(0, 0.08, 0), Vector3(0.7, 0.3, 1.1), Color(0.95, 0.55, 0.62), basis)
		kit.box(MeshKit.SMOOTH, spot + Vector3(0, 0.09, 0), Vector3(0.74, 0.32, 0.5), Tokens.PAPER, basis)
	_desk_lamp(kit, Vector3(-24, 0, -half - 20))
	_mug(kit, Vector3(half + 16, 0, -24))


static func _pin(kit: MeshKit, at: Vector3, tint: int) -> void:
	kit.cylinder(MeshKit.METAL, at, 0.05, 2.4, STEEL, 0.07, 8)
	var color: Color = Props.FLAGS[tint]
	kit.cylinder(MeshKit.SMOOTH, at + Vector3(0, 2.4, 0), 0.34, 0.14, color, -1.0, 12)
	kit.cylinder(MeshKit.SMOOTH, at + Vector3(0, 2.54, 0), 0.18, 0.4, color, 0.14, 12)
	kit.cylinder(MeshKit.SMOOTH, at + Vector3(0, 2.94, 0), 0.3, 0.16, color, 0.24, 12)


static func _clips(kit: MeshKit, from: Vector3, to: Vector3) -> void:
	var count: int = int(from.distance_to(to) / 0.9)
	var along: Vector3 = (to - from).normalized()
	var basis: Basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))
	for index: int in count:
		var t: float = (index + 0.5) / count
		var at: Vector3 = from.lerp(to, t) + Vector3.DOWN * sin(t * PI) * 0.7
		var color: Color = Props.FLAGS[index % Props.FLAGS.size()]
		for way: float in [-1.0, 1.0]:
			kit.box(MeshKit.METAL, at + Vector3(0, way * 0.16, 0), Vector3(1.0, 0.05, 0.05), color, basis)
			kit.box(MeshKit.METAL, at + along * way * 0.48, Vector3(0.05, 0.36, 0.05), color, basis)


## The sun of this town, leaning over the north wall.
static func _desk_lamp(kit: MeshKit, at: Vector3) -> void:
	var enamel: Color = Color(0.16, 0.45, 0.42)
	kit.cylinder(MeshKit.METAL, at, 11.0, 2.5, enamel, 9.0, 28)
	var elbow: Vector3 = at + Vector3(-6, 30, -6)
	var neck: Vector3 = at + Vector3(10, 46, 12)
	for part: Array in [[at + Vector3(0, 2, 0), elbow], [elbow, neck]]:
		var from: Vector3 = part[0]
		var to: Vector3 = part[1]
		kit.box(MeshKit.METAL, (from + to) * 0.5, Vector3(1.6, 1.6, from.distance_to(to)), STEEL,
				Basis.looking_at((to - from).normalized(), Vector3.UP))
		kit.sphere(MeshKit.METAL, to, Vector3.ONE * 1.8, enamel, 8, 14)
	var aim: Vector3 = Vector3(0.25, -0.65, 0.72).normalized()
	var basis: Basis = Basis(Vector3.UP.cross(aim).normalized(), Vector3.UP.angle_to(aim))
	kit.cylinder(MeshKit.METAL, neck, 3.0, 10.0, enamel, 9.0, 28, basis)
	kit.cylinder(MeshKit.GLOW, neck + aim * 10.05, 8.2, 0.2, Color(1.0, 0.93, 0.66), -1.0, 28, basis)


static func _mug(kit: MeshKit, at: Vector3) -> void:
	var glaze: Color = Color(0.20, 0.36, 0.70)
	kit.cylinder(MeshKit.SMOOTH, at, 8.0, 18.0, glaze, -1.0, 32)
	kit.cylinder(MeshKit.SMOOTH, at + Vector3(0, 18.0, 0), 7.2, 0.1, Color(0.30, 0.17, 0.10), -1.0, 32)
	for part: Array in [[Vector3(10.5, 13, 0), Vector3(6, 1.8, 2)], [Vector3(10.5, 5, 0), Vector3(6, 1.8, 2)],
			[Vector3(13, 9, 0), Vector3(1.8, 9.8, 2)]]:
		kit.box(MeshKit.SMOOTH, at + (part[0] as Vector3), part[1], glaze)
