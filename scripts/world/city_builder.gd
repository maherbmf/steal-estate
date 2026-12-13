# Builds the city from a CityLayout: collision first (simple boxes, the same on every machine),
# then the scenery drawn over it. Only the boxes affect play.
class_name CityBuilder
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")
const Tabletop := preload("res://scripts/world/city_tabletop.gd")
const WALL_H: float = 6.0
const COBBLE_COLOR: Color = Color(0.48, 0.45, 0.41)
const PAVE_COLOR: Color = Color(0.45, 0.44, 0.42)
const ROAD_COLOR: Color = Color(0.24, 0.24, 0.25)
const PAINT_COLOR: Color = Color(0.78, 0.77, 0.72)
const EDGE: Color = Color(0.66, 0.64, 0.59)
const BANK: Color = Color(0.52, 0.48, 0.42)


## Returns what changes during a match: {buildings: {id: Label3D}, flags: {id: Node3D},
## clock: Label3D, hands: [hour Node3D, minute Node3D]}.
static func build(parent: Node3D, layout: CityLayout, vault_owners: Dictionary) -> Dictionary:
	var kit: MeshKit = MeshKit.new()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 2026
	var tabletop: bool = _is_tabletop(layout)
	if parent.is_inside_tree():
		parent.get_tree().call_group(Scenery.GROUP, &"set_room", tabletop)
	if tabletop:
		Tabletop.ground(parent, layout, kit)
	else:
		_ground(parent, layout, kit)
	kit.commit(parent, false)
	var labels: Dictionary = {}
	var flags: Dictionary = {}
	for id: String in layout.buildings:
		var data: Dictionary = layout.buildings[id]
		labels[id] = _building(parent, layout, data, kit, random)
		kit.commit(parent)
		flags[id] = _flag(parent, data)
	for index: int in layout.vaults.size():
		_vault(parent, layout, layout.vaults[index], vault_owners.get(index, {}), kit)
	kit.commit(parent)
	var clock: Label3D = Tabletop.tower(parent, layout, kit) if tabletop else _tower(parent, layout, kit)
	for line: Dictionary in layout.ziplines:
		_zipline(kit, line)
	for ladder: Vector3 in layout.ladders:
		_ladder(kit, ladder)
	kit.commit(parent)
	_edges(parent, layout, kit, random)
	kit.commit(parent, false)
	if tabletop:
		Tabletop.dressing(layout, kit, random)
	else:
		_dressing(layout, kit, random)
	kit.commit(parent)
	var small: MeshInstance3D = kit.detail().commit(parent, false)
	small.add_to_group(Scenery.DECOR_GROUP)
	small.visible = not Scenery.is_low()
	_water(parent, layout)
	return {"buildings": labels, "flags": flags, "clock": clock}


## The city file says which art draws it; collision rules are the same for all.
static func _is_tabletop(layout: CityLayout) -> bool:
	return layout.data.get("style", "") == "tabletop"


static func _solid(parent: Node3D, center: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = center
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


static func _ground(parent: Node3D, layout: CityLayout, kit: MeshKit) -> void:
	var half: float = layout.n("bound_half")
	var inner: float = layout.n("island_half")
	var outer: float = layout.canal_outer()
	var floor_y: float = layout.n("water_floor_y")
	_slab(parent, kit, Rect2(-inner, -inner, inner * 2, inner * 2), 0.0, -floor_y, MeshKit.COBBLE, COBBLE_COLOR, BANK)
	for rect: Rect2 in [Rect2(-half, -half, half * 2, half - outer), Rect2(-half, outer, half * 2, half - outer),
			Rect2(-half, -outer, half - outer, outer * 2), Rect2(outer, -outer, half - outer, outer * 2)]:
		_slab(parent, kit, rect, 0.0, -floor_y, MeshKit.PAVING, PAVE_COLOR, BANK)
	_slab(parent, kit, Rect2(-outer, -outer, outer * 2, outer * 2), floor_y, 1.0, MeshKit.PAVING,
			Color(0.20, 0.22, 0.20), BANK)
	# Warmer flagstones on each block, and rings of setts round the tower.
	for quadrant: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var centre: Vector2 = quadrant * layout.n("block_center")
		var side: float = layout.n("block_size")
		kit.box(MeshKit.PAVING, Vector3(centre.x, 0.006, centre.y), Vector3(side, 0.012, side),
				Color(0.55, 0.50, 0.43))
	for radius: float in [7.0, 11.0]:
		for index: int in 64:
			var angle: float = TAU * index / 64.0
			kit.box(MeshKit.CONCRETE, Vector3(cos(angle) * radius, 0.008, sin(angle) * radius),
					Vector3(0.35, 0.016, radius * TAU / 64.0 - 0.02), EDGE, Basis(Vector3.UP, -angle))
	_roads(layout, kit)
	_lawns(layout, kit)
	# Stone kerbs along both banks, broken where bridges land.
	var bridge: float = layout.n("bridge_width")
	for edge: float in [inner, outer]:
		var reach: float = edge
		var lift: float = -0.25 if edge == inner else 0.25
		for side: float in [-1.0, 1.0]:
			for part: float in [-1.0, 1.0]:
				var length: float = reach - bridge * 0.5
				var mid: float = part * (bridge * 0.5 + length * 0.5)
				kit.box(MeshKit.CONCRETE, Vector3(mid, 0.05, side * (edge + lift)), Vector3(length, 0.12, 0.5), EDGE)
				kit.box(MeshKit.CONCRETE, Vector3(side * (edge + lift), 0.05, mid), Vector3(0.5, 0.12, length), EDGE)
	var span: float = outer - inner
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		var centre: Vector3 = turn * Vector3(0, 0, inner + span * 0.5)
		# Bridges reach the canal floor, so nothing passes underneath.
		var size: Vector3 = (turn * Vector3(bridge, -floor_y, span)).abs()
		_solid(parent, centre + Vector3(0, floor_y * 0.5, 0), size)
		kit.box(MeshKit.STONE, centre + Vector3(0, floor_y * 0.5 - 0.02, 0), size, Color(0.62, 0.58, 0.52))
		kit.box(MeshKit.COBBLE, centre + Vector3(0, 0.006, 0), Vector3(size.x, 0.012, size.z), COBBLE_COLOR)
		for side: float in [-1.0, 1.0]:
			var rail: Vector3 = centre + turn * Vector3(side * (bridge * 0.5 - 0.12), 0, 0)
			kit.box(MeshKit.METAL, rail + Vector3(0, 1.0, 0), (turn * Vector3(0.09, 0.08, span)).abs(), Props.IRON)
			kit.box(MeshKit.METAL, rail + Vector3(0, 0.55, 0), (turn * Vector3(0.04, 0.04, span)).abs(), Props.IRON)
			for post: int in 25:
				var at: Vector3 = rail + turn * Vector3(0, 0, -span * 0.5 + span * post / 24.0)
				kit.cylinder(MeshKit.METAL, at, 0.028, 1.0, Props.IRON, -1.0, 6)
			kit.box(MeshKit.CONCRETE, centre + turn * Vector3(side * bridge * 0.5, -0.2, 0),
					(turn * Vector3(0.16, 0.18, span)).abs(), EDGE)


## Flat lawns with stone edging in the open ground either side of each street. Walked over like
## the paving: they have no height.
static func _lawns(layout: CityLayout, kit: MeshKit) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 11
	for quadrant: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		for swap: bool in [false, true]:
			var size: Vector2 = Vector2(26, 12) if swap else Vector2(12, 26)
			var spot: Vector2 = Vector2(48, 17) if swap else Vector2(17, 48)
			var centre: Vector3 = Vector3(quadrant.x * spot.x, 0, quadrant.y * spot.y)
			if centre.z + size.y * 0.5 > layout.z_max() - 2.0:
				continue
			kit.box(MeshKit.ASPHALT, centre + Vector3(0, 0.01, 0), Vector3(size.x, 0.02, size.y), Color(0.29, 0.36, 0.15))
			for side: float in [-0.5, 0.5]:
				kit.box(MeshKit.CONCRETE, centre + Vector3(side * size.x, 0.03, 0), Vector3(0.25, 0.06, size.y + 0.25), EDGE)
				kit.box(MeshKit.CONCRETE, centre + Vector3(0, 0.03, side * size.y), Vector3(size.x - 0.25, 0.06, 0.25), EDGE)
			for clump: int in int(size.x * size.y * 7.0):
				var root_at: Vector3 = centre + Vector3(random.randf_range(-0.48, 0.48) * size.x, 0.02,
						random.randf_range(-0.48, 0.48) * size.y)
				var green: Color = Color(0.25, 0.34, 0.12).lerp(Color(0.40, 0.45, 0.19), random.randf())
				for blade: int in 3:
					var at: Vector3 = root_at + Vector3(random.randf_range(-0.07, 0.07), 0, random.randf_range(-0.07, 0.07))
					var tip: Vector3 = Vector3(random.randf_range(-0.04, 0.04), random.randf_range(0.05, 0.11),
							random.randf_range(-0.04, 0.04))
					var wide: Vector3 = Vector3(tip.z, 0, -tip.x).normalized() * 0.011
					kit.detail().triangle(MeshKit.LEAF, at - wide, at + wide, at + tip, green, Vector3.UP)


## Carriageways with kerbs and lane markings up the middle of each wide street and along the
## walls. All of it is paint-thin, so nothing changes underfoot.
static func _roads(layout: CityLayout, kit: MeshKit) -> void:
	var half: float = layout.n("bound_half")
	var from: float = layout.canal_outer() + 3.0
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		var far: float = half - 7.0 if quarter != 0 else minf(half - 7.0, layout.z_max() - 2.0)
		if far - from < 4.0:
			continue
		var long: float = far - from
		var edge: float = (half if quarter != 0 else layout.z_max()) - 9.5
		var span: float = (minf(half, layout.z_max()) if quarter % 2 == 1 else half) - 9.5
		var lift: float = 0.006 + 0.001 * (quarter % 2)
		kit.box(MeshKit.ASPHALT, turn * Vector3(0, lift, edge), (turn * Vector3(span * 2.0, 0.012, 6.0)).abs(), ROAD_COLOR)
		var middle: Vector3 = turn * Vector3(0, 0, from + long * 0.5)
		kit.box(MeshKit.ASPHALT, middle + Vector3(0, 0.008, 0), (turn * Vector3(10.0, 0.016, long)).abs(), ROAD_COLOR)
		for side: float in [-1.0, 1.0]:
			kit.box(MeshKit.CONCRETE, middle + turn * Vector3(side * 5.15, 0.022, 0),
					(turn * Vector3(0.3, 0.044, long)).abs(), EDGE)
			kit.box(MeshKit.SMOOTH, middle + turn * Vector3(side * 4.65, 0.017, 0),
					(turn * Vector3(0.12, 0.006, long)).abs(), PAINT_COLOR)
		var along: float = from + 4.5
		while along < far - 2.0:
			kit.box(MeshKit.SMOOTH, turn * Vector3(0, 0.017, along), (turn * Vector3(0.12, 0.006, 2.2)).abs(), PAINT_COLOR)
			along += 5.0
		# A zebra crossing where the street meets the quay, and iron covers further on.
		for stripe: int in 8:
			kit.box(MeshKit.SMOOTH, turn * Vector3(-4.2 + stripe * 1.2, 0.019, from + 1.4),
					(turn * Vector3(0.6, 0.006, 2.6)).abs(), PAINT_COLOR)
		for cover: float in [from + 9.0, from + 27.0]:
			if cover < far - 2.0:
				kit.cylinder(MeshKit.CONCRETE, turn * Vector3(2.2, 0.008, cover), 0.38, 0.012, Color(0.28, 0.27, 0.25), -1.0, 24)


## A flat floor tile whose top is at the given height.
static func _slab(parent: Node3D, kit: MeshKit, rect: Rect2, top: float, thick: float,
		kind: StringName, color: Color, sides: Color) -> void:
	var center: Vector3 = Vector3(rect.get_center().x, top - thick * 0.5, rect.get_center().y)
	var size: Vector3 = Vector3(rect.size.x, thick, rect.size.y)
	_solid(parent, center, size)
	kit.box(MeshKit.STONE, center - Vector3(0, 0.02, 0), size, sides)
	kit.box(kind, Vector3(center.x, top - 0.005, center.z), Vector3(size.x, 0.01, size.z), color)


static func _building(parent: Node3D, layout: CityLayout, data: Dictionary, kit: MeshKit,
		random: RandomNumberGenerator) -> Label3D:
	var street: Dictionary = layout.streets[data["street"]]
	var color: Color = Color(street["color"] as String)
	var centre: Vector3 = data["center"]
	var size: Vector3 = data["size"]
	var face: Vector3 = data["face"]
	_solid(parent, centre, size)
	var width: float = data["width"]
	var depth: float = data["depth"]
	var base: Vector3 = Vector3(centre.x, 0, centre.z)
	if _is_tabletop(layout):
		Tabletop.book(kit, random, base, width, depth, size.y, face, color)
	else:
		var walls: Color = Color.from_hsv(color.h, color.s * (0.22 + 0.1 * (int(data["index"]) % 2)),
				0.80 - 0.08 * (int(data["index"]) % 3))
		House.new(kit, random).build(base, width, depth, size.y, face, walls, color)
	kit.box(MeshKit.FABRIC, (data["door"] as Vector3) + Vector3(0, 0.016, 0), Vector3(1.3, 0.012, 0.9), color.darkened(0.45),
			Basis(Vector3.UP.cross(data["face"]), Vector3.UP, data["face"]))
	# The street sign over the awning, with the street's own shape.
	var sign_at: Vector3 = Vector3(centre.x, 3.72, centre.z) + face * (depth * 0.5 + 0.16)
	var across: Vector3 = Vector3.UP.cross(face)
	var basis: Basis = Basis(across, Vector3.UP, face)
	kit.box(MeshKit.METAL, sign_at, Vector3(4.6, 0.82, 0.12), House.BRASS, basis)
	kit.box(MeshKit.SMOOTH, sign_at + face * 0.04, Vector3(4.46, 0.68, 0.1), color.darkened(0.72), basis)
	Props.street_icon(kit, street["icon"], sign_at + face * 0.11 - across * 1.75, face, color.lightened(0.15))
	var name_label: Label3D = Label3D.new()
	name_label.text = TranslationServer.translate(street["name_key"])
	name_label.font_size = 64
	name_label.pixel_size = 0.0062
	name_label.outline_size = 3
	name_label.outline_modulate = Tokens.INK
	name_label.modulate = Tokens.PAPER
	name_label.transform = Transform3D(basis, sign_at + face * 0.11 + across * 0.3)
	# A few pixels tall beyond this, and each label costs two draws.
	name_label.visibility_range_end = 60.0
	parent.add_child(name_label)
	GreyBox.label(parent, Vector3(centre.x, size.y + 4.4, centre.z), "")
	var label: Label3D = parent.get_child(parent.get_child_count() - 1) as Label3D
	label.pixel_size *= 1.3
	return label


## A pennant over the door, hidden until someone owns the building. Tinted by the match view.
static func _flag(parent: Node3D, data: Dictionary) -> Node3D:
	var face: Vector3 = data["face"]
	var across: Vector3 = Vector3.UP.cross(face)
	var flag: Node3D = Node3D.new()
	flag.position = (data["center"] as Vector3) + face * (float(data["depth"]) * 0.5 + 0.1) \
			+ across * (float(data["width"]) * 0.5 - 1.4)
	flag.position.y = 5.4
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.roughness = 0.9
	var cloth: BoxMesh = BoxMesh.new()
	cloth.size = Vector3(1.1, 1.7, 0.06)
	cloth.material = material
	var banner: MeshInstance3D = MeshInstance3D.new()
	banner.mesh = cloth
	banner.basis = Basis(across, Vector3.UP, face)
	banner.position = face * 0.25
	flag.add_child(banner)
	var rod: BoxMesh = BoxMesh.new()
	rod.size = Vector3(1.35, 0.09, 0.12)
	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.albedo_color = Tokens.LOOT_GOLD
	gold.metallic = 0.8
	gold.roughness = 0.3
	rod.material = gold
	var bar: MeshInstance3D = MeshInstance3D.new()
	bar.mesh = rod
	bar.basis = banner.basis
	bar.position = face * 0.25 + Vector3(0, 0.9, 0)
	flag.add_child(bar)
	flag.visible = false
	flag.set_meta("cloth", material)
	parent.add_child(flag)
	return flag


static func _vault(parent: Node3D, layout: CityLayout, at: Vector3, owner: Dictionary, kit: MeshKit) -> void:
	var color: Color = owner.get("color", Tokens.GREY_BLOCK)
	var radius: float = layout.n("vault_zone_m")
	var ring: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.04
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(color, 0.4)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	ring.mesh = mesh
	ring.position = at + Vector3(0, 0.045, 0)
	parent.add_child(ring)
	for index: int in 40:
		var angle: float = TAU * index / 40.0
		kit.box(MeshKit.METAL, at + Vector3(cos(angle) * radius, 0.07, sin(angle) * radius),
				Vector3(0.25, 0.08, radius * TAU / 40.0 - 0.3), Color(0.98, 0.78, 0.25), Basis(Vector3.UP, -angle))
	# Four flag posts in the owner's colour mark the safe ground from far away.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var base: Vector3 = at + Vector3(corner.x, 0, corner.y) * radius * 0.707
		kit.cylinder(MeshKit.METAL, base, 0.09, 3.4, Props.IRON, 0.07, 8)
		kit.sphere(MeshKit.METAL, base + Vector3(0, 3.5, 0), Vector3.ONE * 0.15, Color(0.98, 0.78, 0.25))
		kit.box(MeshKit.SMOOTH, base + Vector3(-corner.x * 0.5, 2.95, 0), Vector3(0.95, 0.65, 0.05), color)
	# Small, and hidden up close, so it never fills the screen when you stand in your own vault.
	var sign: Label3D = _text(parent, at + Vector3(0, 4.0, 0), owner.get("label", ""), 0.7)
	sign.visibility_range_begin = 18.0
	var picture: Sprite3D = icon(parent, at + Vector3(0, 5.3, 0), "vault", 1.6)
	picture.visibility_range_begin = 18.0


static func _tower(parent: Node3D, layout: CityLayout, kit: MeshKit) -> Label3D:
	var tower: Dictionary = layout.data["tower"]
	var side: float = tower["size"]
	var high: float = tower["height"]
	_solid(parent, Vector3(0, high * 0.5, 0), Vector3(side, high, side))
	var stone: Color = Color(0.70, 0.62, 0.50)
	kit.box(MeshKit.STONE, Vector3(0, 1.2, 0), Vector3(side + 0.3, 2.4, side + 0.3), Color(0.60, 0.56, 0.50))
	kit.box(MeshKit.BRICK, Vector3(0, high * 0.5, 0), Vector3(side - 0.3, high, side - 0.3), Color(0.62, 0.40, 0.30))
	for y: float in [2.5, 9.0, 13.5, 19.0]:
		kit.box(MeshKit.CONCRETE, Vector3(0, y, 0), Vector3(side + 0.5, 0.35, side + 0.5), stone)
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		var out: float = side * 0.5 - 0.1
		for x: float in [-2.6, 2.6]:
			kit.box(MeshKit.CONCRETE, turn * Vector3(x, high * 0.5, out), Vector3(0.55, high, 0.35), stone, turn)
		for y: float in [5.6, 11.2]:
			kit.box(MeshKit.SMOOTH, turn * Vector3(0, y, out), Vector3(1.3, 2.0, 0.1), House.FRAME, turn)
			kit.box(MeshKit.GLASS, turn * Vector3(0, y, out + 0.07), Vector3(1.0, 1.7, 0.05), House.GLASS_COLOR, turn)
		var face: Vector3 = turn * Vector3(0, 16.2, out + 0.1)
		var tip: Basis = turn * Basis(Vector3.RIGHT, PI * 0.5)
		kit.cylinder(MeshKit.METAL, face, 2.05, 0.14, Color(0.98, 0.78, 0.25), -1.0, 28, tip)
		kit.cylinder(MeshKit.SMOOTH, face + turn * Vector3(0, 0, 0.1), 1.75, 0.08, House.FRAME, -1.0, 28, tip)
		for hour: int in 12:
			var at: Vector2 = Vector2.from_angle(TAU * hour / 12.0) * 1.45
			kit.box(MeshKit.SMOOTH, face + turn * Vector3(at.x, at.y, 0.2), Vector3(0.12, 0.12, 0.04), Tokens.INK, turn)
		kit.box(MeshKit.SMOOTH, face + turn * Vector3(0, 0.45, 0.23), Vector3(0.13, 1.1, 0.04), Tokens.INK, turn)
		kit.box(MeshKit.SMOOTH, face + turn * Vector3(0.35, 0, 0.24), Vector3(0.85, 0.15, 0.04), Tokens.INK, turn)
	kit.cylinder(MeshKit.ROOF, Vector3(0, high, 0), side * 0.82, 6.0, Color(0.42, 0.55, 0.52), 0.0, 4,
			Basis(Vector3.UP, PI * 0.25))
	kit.cylinder(MeshKit.METAL, Vector3(0, high + 5.6, 0), 0.08, 1.6, Color(0.98, 0.78, 0.25))
	kit.sphere(MeshKit.METAL, Vector3(0, high + 6.3, 0), Vector3.ONE * 0.4, Color(0.98, 0.78, 0.25))
	return _text(parent, Vector3(0, high + 9.0, 0), "", 3.0)


static func _zipline(kit: MeshKit, line: Dictionary) -> void:
	var from: Vector3 = (line["from"] as Vector3) + Vector3(0, 9, 0)
	var to: Vector3 = (line["to"] as Vector3) + Vector3(0, 4, 0)
	kit.box(MeshKit.METAL, (from + to) * 0.5, Vector3(0.07, 0.07, from.distance_to(to)), Props.IRON,
			Basis.looking_at((to - from).normalized(), Vector3.UP))
	var post: Vector3 = line["to"]
	kit.cylinder(MeshKit.WOOD, post, 0.18, 4.2, Color(0.45, 0.30, 0.18), 0.13, 8)
	kit.sphere(MeshKit.METAL, post + Vector3(0, 4.25, 0), Vector3.ONE * 0.22, Color(0.98, 0.78, 0.25))
	var start: Vector3 = line["from"]
	kit.cylinder(MeshKit.GLOW, start + Vector3(0, 0.02, 0), 0.9, 0.02, Color(1.0, 0.8, 0.3), -1.0, 20)


static func _ladder(kit: MeshKit, at: Vector3) -> void:
	var across: Vector3 = Vector3(0, 0, 1) if absf(at.x) >= absf(at.z) else Vector3(1, 0, 0)
	var gold: Color = Color(0.98, 0.78, 0.25)
	for side: float in [-0.3, 0.3]:
		kit.box(MeshKit.METAL, at + across * side + Vector3(0, -0.8, 0), Vector3(0.09, 2.1, 0.09), gold)
	for rung: int in 6:
		kit.box(MeshKit.METAL, at + Vector3(0, -1.6 + rung * 0.34, 0),
				Vector3(0.07, 0.07, 0.07) + across * 0.55, gold)


## The town goes on past the walls: rows of houses stand where the invisible barriers are.
static func _edges(parent: Node3D, layout: CityLayout, kit: MeshKit, random: RandomNumberGenerator) -> void:
	var half: float = layout.n("bound_half")
	var far: float = layout.z_max()
	var length: float = far + half
	var mid: float = (far - half) * 0.5
	_solid(parent, Vector3(0, WALL_H / 2, -half - 0.5), Vector3(half * 2, WALL_H, 1))
	_solid(parent, Vector3(0, WALL_H / 2, far + 0.5), Vector3(half * 2, WALL_H, 1))
	_solid(parent, Vector3(-half - 0.5, WALL_H / 2, mid), Vector3(1, WALL_H, length))
	_solid(parent, Vector3(half + 0.5, WALL_H / 2, mid), Vector3(1, WALL_H, length))
	var row: Callable = Tabletop.shelf if _is_tabletop(layout) else _row
	row.call(kit, random, Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(0, 0, 1))
	row.call(kit, random, Vector3(half, 0, far), Vector3(-half, 0, far), Vector3(0, 0, -1))
	row.call(kit, random, Vector3(-half, 0, far), Vector3(-half, 0, -half), Vector3(1, 0, 0))
	row.call(kit, random, Vector3(half, 0, -half), Vector3(half, 0, far), Vector3(-1, 0, 0))
	var from: float = layout.blocked_from()
	for quadrant: Vector2 in layout.blocked_quadrants():
		_solid(parent, Vector3(quadrant.x * (from + half) * 0.5, WALL_H / 2, quadrant.y * (from + half) * 0.5),
				Vector3(half - from, WALL_H, half - from))
		var corner: Vector3 = Vector3(quadrant.x * from, 0, quadrant.y * from)
		row.call(kit, random, Vector3(quadrant.x * half, 0, corner.z), corner, Vector3(0, 0, -quadrant.y))
		row.call(kit, random, corner, Vector3(corner.x, 0, quadrant.y * half), Vector3(-quadrant.x, 0, 0))


## Houses side by side from one point to another, fronts facing into town.
static func _row(kit: MeshKit, random: RandomNumberGenerator, from: Vector3, to: Vector3, front: Vector3) -> void:
	var house: House = House.new(kit, random)
	var length: float = from.distance_to(to)
	var along: Vector3 = (to - from) / length
	var done: float = 0.0
	while done < length - 2.0:
		var width: float = minf(random.randf_range(7.0, 11.0), length - done)
		var height: float = random.randf_range(6.5, 11.5)
		var tint: Color = Color.from_hsv(random.randf_range(0.02, 0.17), random.randf_range(0.08, 0.28),
				random.randf_range(0.62, 0.84))
		var at: Vector3 = from + along * (done + width * 0.5) - front * 3.1
		house.build(at, width - 0.15, 6.0, height, front, tint,
				Color.from_hsv(random.randf(), 0.5, 0.55), false)
		done += width


static func _dressing(layout: CityLayout, kit: MeshKit, random: RandomNumberGenerator) -> void:
	var half: float = layout.n("bound_half")
	var inner: float = layout.n("island_half")
	var outer: float = layout.canal_outer()
	# Lamps along the banks, clear of bridges and ladders.
	for reach: float in [inner - 0.9, outer + 0.9]:
		for along: float in [-reach + 0.9, -reach * 0.55, -5.0, 5.0, reach * 0.55, reach - 0.9]:
			Props.lamp(kit, Vector3(along, 0, -reach))
			Props.lamp(kit, Vector3(along, 0, reach))
			if absf(along) < reach - 1.0:
				Props.lamp(kit, Vector3(-reach, 0, along))
				Props.lamp(kit, Vector3(reach, 0, along))
	# Trees and planters in the corners of the plaza, benches beside the tower.
	for quadrant: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		Props.tree(kit, Vector3(quadrant.x * (inner - 2.6), 0, quadrant.y * (inner - 2.6)), random, 1.1)
		Props.planter(kit, Vector3(quadrant.x * (inner - 1.2), 0, quadrant.y * (inner - 5.0)), Vector3(0, 0, 1), random)
		Props.planter(kit, Vector3(quadrant.x * (inner - 5.0), 0, quadrant.y * (inner - 1.2)), Vector3(1, 0, 0), random)
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		Props.bench(kit, turn * Vector3(0, 0, 3.6), turn * Vector3(0, 0, 1))
	# Planters against each building's side walls, and bunting across the streets between blocks.
	for id: String in layout.buildings:
		var data: Dictionary = layout.buildings[id]
		var centre: Vector3 = Vector3((data["center"] as Vector3).x, 0, (data["center"] as Vector3).z)
		var face: Vector3 = data["face"]
		var across: Vector3 = Vector3.UP.cross(face)
		for side: float in [-3.4, 3.4]:
			Props.planter(kit, centre + face * 5.45 + across * side, across.abs(), random)
	# A bin against each shop front.
	for id: String in layout.buildings:
		var data: Dictionary = layout.buildings[id]
		var face: Vector3 = data["face"]
		var at: Vector3 = (data["center"] as Vector3) + face * 5.3 + Vector3.UP.cross(face) * 4.6
		Props.bin(kit, Vector3(at.x, 0, at.z))
	# Trees behind the vaults' side of town.
	for along: float in [-52.0, -26.0, 26.0, 52.0]:
		for spot: Vector3 in [Vector3(along, 0, -half + 1.6), Vector3(-half + 1.6, 0, along),
				Vector3(half - 1.6, 0, along)]:
			if spot.z < layout.z_max() - 2.0:
				Props.tree(kit, spot, random)
	# Life on the water.
	var middle: float = (inner + outer) * 0.5
	var water: float = layout.n("water_surface_y")
	Props.boat(kit, Vector3(-9.0, water - 0.1, middle), PI * 0.5)
	Props.boat(kit, Vector3(middle, water - 0.1, -9.0), 0.0)
	for spot: Vector3 in [Vector3(8, water, -middle), Vector3(9.3, water, -middle + 1.4),
			Vector3(-middle, water, 9), Vector3(-middle - 1.2, water, 10.4), Vector3(middle, water, 11)]:
		Props.duck(kit, spot, random.randf() * TAU)


static func _water(parent: Node3D, layout: CityLayout) -> void:
	var inner: float = layout.n("island_half")
	var outer: float = layout.canal_outer()
	var span: float = outer - inner
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://assets/shaders/water.gdshader") as Shader
	if _is_tabletop(layout):
		# Spilled ink instead of canal water.
		material.set_shader_parameter("deep", Color(0.05, 0.03, 0.20))
		material.set_shader_parameter("shallow", Color(0.22, 0.14, 0.55))
	for quarter: int in 4:
		var turn: Basis = Basis(Vector3.UP, quarter * PI * 0.5)
		var plane: PlaneMesh = PlaneMesh.new()
		var size: Vector3 = (turn * Vector3(outer + inner, 0, span)).abs()
		plane.size = Vector2(size.x, size.z)
		plane.subdivide_width = int(size.x)
		plane.subdivide_depth = int(size.z)
		plane.material = material
		var water: MeshInstance3D = MeshInstance3D.new()
		water.mesh = plane
		# Four strips that meet end to end, pinwheel fashion.
		water.position = turn * Vector3(-span * 0.5, 0, inner + span * 0.5)
		water.position.y = layout.n("water_surface_y")
		parent.add_child(water)


## A floating picture that always faces the camera.
static func icon(parent: Node3D, at: Vector3, id: String, metres: float) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = Art.icon(id)
	sprite.pixel_size = metres / maxf(sprite.texture.get_width(), 1.0)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.position = at
	parent.add_child(sprite)
	return sprite


static func _text(parent: Node3D, at: Vector3, text: String, scale: float) -> Label3D:
	GreyBox.label(parent, at, text)
	var label: Label3D = parent.get_child(parent.get_child_count() - 1) as Label3D
	label.pixel_size *= scale
	return label
