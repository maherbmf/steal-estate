# Builds the 3D town from TownLayout: ground, moat, house rows, clock tower, decorations and walls
# to bump into. Local and cosmetic, except that its walls are the ones players collide with.
class_name TownBuilder
extends Node3D

const MOAT_FLOOR: float = -2.4
## Extra wall layer that only somebody carrying a tower bumps into: the alleys are too low.
const LOW_ARCH_LAYER: int = 1 << 3
const LAMP: Color = Color("ffb765")
const STONE: Color = Color("4a4358")
const NEON: Array[Color] = [Color("ff3d7f"), Color("28d7e6"), Color("ffb32e"), Color("8a6bff"), Color("3dff9e"), Color("ff5a36")]
## Shop signs on the house fronts: brand-like words, the same in every language.
const SIGNS: Array[String] = ["LOANS", "HOTEL", "24 H", "BAR", "PAWN", "OPEN"]

var layout: TownLayout
## Street -> {board: StandardMaterial3D, name: Label3D, bulbs: StandardMaterial3D}.
var gates: Array[Dictionary] = []
## Street -> array of lot plates.
var lots: Array = []
## One per mailbox: the model, so that an empty one can look empty.
var mailboxes: Array[Node3D] = []
var tower: Node3D
var _hands: Array[Node3D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(town: TownLayout) -> TownBuilder:
	var builder: TownBuilder = TownBuilder.new()
	builder.layout = town
	builder._rng.seed = 21
	builder._build()
	return builder


func _build() -> void:
	_ground()
	_walls()
	_rows()
	_square()
	for slot: int in layout.count:
		_street(slot)
	_gardens()
	_far_away()


## Shows the owner of a street on its gate and string lights.
func set_owner_of(slot: int, color: Color, text: String) -> void:
	var gate: Dictionary = gates[slot]
	(gate["board"] as StandardMaterial3D).albedo_color = color
	(gate["bulbs"] as StandardMaterial3D).albedo_color = color
	(gate["bulbs"] as StandardMaterial3D).emission = color
	for label: Label3D in gate["names"]:
		label.text = text
		label.modulate = Tokens.INK if color.get_luminance() > 0.55 else Color.WHITE


## The clock shows the time left in the day: the big hand reaches twelve at payday.
func set_clock(part: float) -> void:
	for index: int in _hands.size():
		var turn: float = part * TAU if index % 2 == 1 else part * TAU / 4.0 + TAU * 0.5
		_hands[index].rotation.z = -turn


# --- ground ---

func _ground() -> void:
	var square: ShaderMaterial = _paving(0)
	var ring: ShaderMaterial = _paving(2)
	var grass: ShaderMaterial = _paving(3)
	grass.set_shader_parameter("stone", Color("2c3a3a"))
	grass.set_shader_parameter("stone_b", Color("24302f"))
	_annulus(0.0, TownLayout.SQUARE_R, 0.0, square)
	_annulus(TownLayout.MOAT_R, layout.gate_r + 3.0, 0.0, ring)
	_annulus(layout.gate_r + 3.0, layout.edge_r + 90.0, -0.02, grass)
	var kerb: StandardMaterial3D = _paint(STONE)
	kerb.cull_mode = BaseMaterial3D.CULL_DISABLED
	for radius: float in [TownLayout.SQUARE_R, TownLayout.MOAT_R]:
		var wall: MeshInstance3D = _tube_wall(radius, MOAT_FLOOR, 0.0, radius < 17.0, kerb)
		add_child(wall)
	# Raised stone lip along both banks.
	for pair: Array in [[TownLayout.SQUARE_R - 0.35, TownLayout.SQUARE_R + 0.06],
			[TownLayout.MOAT_R - 0.06, TownLayout.MOAT_R + 0.35]]:
		_annulus(pair[0], pair[1], 0.07, kerb)
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = load("res://assets/shaders/water.gdshader") as Shader
	water.set_shader_parameter("inner", TownLayout.SQUARE_R)
	water.set_shader_parameter("outer", TownLayout.MOAT_R)
	_annulus(TownLayout.SQUARE_R - 0.1, TownLayout.MOAT_R + 0.1, TownLayout.WATER_Y, water)


func _paving(kind: int) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = load("res://assets/shaders/ground.gdshader") as Shader
	made.set_shader_parameter("kind", kind)
	return made


func _paint(color: Color, rough: float = 0.8) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = color
	made.roughness = rough
	return made


func _annulus(inner: float, outer: float, height: float, material: Material) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var steps: int = 96
	for step: int in steps:
		var a: Vector3 = _round(TAU * step / steps)
		var b: Vector3 = _round(TAU * (step + 1) / steps)
		for point: Vector3 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			tool.add_vertex(point + Vector3.UP * height)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.mesh.surface_set_material(0, material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _tube_wall(radius: float, low: float, high: float, outward: bool, material: Material) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step: int in 96:
		var a: Vector3 = _round(TAU * step / 96.0)
		var b: Vector3 = _round(TAU * (step + 1) / 96.0)
		var corners: Array = [a, b, b, a] if outward else [b, a, a, b]
		var heights: Array = [low, low, high, high]
		for index: int in [0, 2, 1, 0, 3, 2]:
			tool.set_normal((a + b).normalized() * (1.0 if outward else -1.0))
			tool.add_vertex((corners[index] as Vector3) * radius + Vector3.UP * heights[index])
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.mesh.surface_set_material(0, material)
	return node


static func _round(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))


# --- things to bump into ---

func _walls() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	add_child(body)
	for box: Dictionary in layout.solids:
		_block(body, box["at"], (box["half"] as Vector3) * 2.0)
	# Dry land round the moat, and its floor.
	var faces: PackedVector3Array = PackedVector3Array()
	var far: float = layout.edge_r + 12.0
	for step: int in 72:
		var a: Vector3 = _round(TAU * step / 72.0)
		var b: Vector3 = _round(TAU * (step + 1) / 72.0)
		for pair: Array in [[0.0, TownLayout.SQUARE_R, 0.0], [TownLayout.MOAT_R, far, 0.0],
				[TownLayout.SQUARE_R - 0.5, TownLayout.MOAT_R + 0.5, MOAT_FLOOR]]:
			var up: Vector3 = Vector3.UP * pair[2]
			faces.append_array([a * pair[0] + up, a * pair[1] + up, b * pair[1] + up,
					a * pair[0] + up, b * pair[1] + up, b * pair[0] + up])
		for radius: float in [TownLayout.SQUARE_R, TownLayout.MOAT_R]:
			var low: Vector3 = Vector3.UP * MOAT_FLOOR
			faces.append_array([a * radius, a * radius + low, b * radius + low, a * radius, b * radius + low, b * radius])
	var land: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	land.backface_collision = true
	land.set_faces(faces)
	var holder: CollisionShape3D = CollisionShape3D.new()
	holder.shape = land
	body.add_child(holder)
	for slot: int in layout.count:
		var middle: Vector3 = layout.on_street(slot, 17.25, 0.0)
		_block(body, Transform3D(_facing(slot), middle + Vector3.DOWN * 0.3), Vector3(TownLayout.BRIDGE_HALF * 2.0, 0.6, 5.2))
	var low_arches: StaticBody3D = StaticBody3D.new()
	low_arches.collision_layer = LOW_ARCH_LAYER
	add_child(low_arches)
	for arch: Dictionary in layout.arches:
		_block(low_arches, Transform3D(Basis(Vector3.UP, arch["yaw"]), (arch["pos"] as Vector3) + Vector3.UP * 3.0),
				Vector3(3.4, 6.0, 4.0))


func _block(body: StaticBody3D, at: Transform3D, size: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var holder: CollisionShape3D = CollisionShape3D.new()
	holder.shape = shape
	holder.transform = at
	body.add_child(holder)


## Turns a model so that its front looks at the Square from a street.
func _facing(slot: int) -> Basis:
	var out: Vector3 = layout.streets[slot]["out"]
	return Basis(Vector3.UP, atan2(-out.x, -out.z))


# --- house rows ---

func _rows() -> void:
	var places: Array = []
	for index: int in 8:
		places.append([] as Array[Transform3D])
	var next: int = 0
	for row: Dictionary in layout.rows:
		var from: Vector3 = row["from"]
		var to: Vector3 = row["to"]
		var out: Vector3 = row["out"]
		var length: float = from.distance_to(to)
		var units: int = maxi(roundi(length / 5.0), 1)
		var wide: float = length / units
		for unit: int in units:
			var at: Vector3 = from.lerp(to, (unit + 0.5) / units)
			var basis: Basis = Basis(Vector3.UP, atan2(out.x, out.z)).scaled_local(
					Vector3(wide / 5.0, _rng.randf_range(0.94, 1.08), 1.0))
			places[next % 8].append(Transform3D(basis, at))
			next += 3 if _rng.randf() < 0.5 else 1
	for index: int in 8:
		var typed: Array[Transform3D] = places[index]
		ToyModels.scatter(self, "town_%d" % index, typed)
	for index: int in layout.arches.size():
		var arch: Node3D = ToyModels.make("arch_%d" % (index % 3))
		arch.position = layout.arches[index]["pos"]
		arch.rotation.y = layout.arches[index]["yaw"]
		add_child(arch)


# --- the Square ---

func _square() -> void:
	tower = ToyModels.make("clock_tower")
	add_child(tower)
	var hour: Node3D = tower.find_child("hour", true, false) as Node3D
	var minute: Node3D = tower.find_child("minute", true, false) as Node3D
	for side: int in 4:
		for source: Node3D in [hour, minute]:
			var arm: Node3D = Node3D.new()
			var basis: Basis = Basis(Vector3.UP, side * PI * 0.5)
			arm.transform = Transform3D(basis, basis * Vector3(0, 15.2, 4.08 if source == hour else 4.14))
			var hand: Node3D = source.duplicate() as Node3D
			arm.add_child(hand)
			tower.add_child(arm)
			_hands.append(hand)
	hour.visible = false
	minute.visible = false
	var bollards: Array[Transform3D] = []
	var planters: Array[Transform3D] = []
	var benches: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var half: float = PI / layout.count
	for slot: int in layout.count:
		var angle: float = layout.streets[slot]["angle"]
		for side: float in [-1.0, 1.0]:
			for radius: float in [TownLayout.SQUARE_R - 0.5, TownLayout.MOAT_R + 0.5]:
				bollards.append(_turned(layout.on_street(slot, sqrt(radius * radius - 8.4), side * 2.9), 0.0))
			for u: float in [15.6, 17.25, 18.9]:
				bollards.append(Transform3D(Basis.from_scale(Vector3(0.8, 0.8, 0.8)), layout.on_street(slot, u, side * 2.45)))
		# Between the bridges, back to the water.
		for part: float in [-0.55, -0.2, 0.2, 0.55]:
			var turn: float = angle + half + part * half
			var out: Vector3 = _round(turn)
			var inwards: float = atan2(-out.x, -out.z)
			if absf(part) > 0.3:
				planters.append(_turned(out * (TownLayout.SQUARE_R - 0.85), inwards))
			else:
				benches.append(_turned(out * (TownLayout.SQUARE_R - 0.9), inwards))
		lamps.append(_turned(_round(angle + half) * (TownLayout.SQUARE_R - 0.9), 0.0))
		_light(_round(angle + half) * (TownLayout.SQUARE_R - 1.4) + Vector3.UP * 3.6, LAMP, 2.6, 10.0)
		for part: float in [-0.38, 0.38]:
			trees.append(_turned(_round(angle + half + part * half) * (TownLayout.SQUARE_R - 1.0), _rng.randf() * TAU, 0.85))
	ToyModels.scatter(self, "bollard", bollards)
	ToyModels.scatter(self, "planter", planters)
	ToyModels.scatter(self, "bench", benches)
	ToyModels.scatter(self, "lamp", lamps)
	ToyModels.scatter(self, "tree_cone", trees)
	var deck: StandardMaterial3D = _paint(STONE)
	for slot: int in layout.count:
		var bridge: MeshInstance3D = MeshInstance3D.new()
		var board: BoxMesh = BoxMesh.new()
		board.size = Vector3(TownLayout.BRIDGE_HALF * 2.0 + 0.5, 0.5, 5.6)
		board.material = deck
		bridge.mesh = board
		bridge.transform = Transform3D(_facing(slot), layout.on_street(slot, 17.25, 0.0) + Vector3.DOWN * 0.23)
		add_child(bridge)
		_strip(slot, 14.8, 19.8, 0.04, TownLayout.BRIDGE_HALF - 0.1)
	var floating: Node3D = ToyModels.make("boat")
	floating.set_script(load("res://scripts/world/drifter.gd"))
	floating.set("angle", 0.5)
	add_child(floating)
	for at: Vector3 in layout.mailboxes:
		var box: Node3D = ToyModels.make("mailbox")
		box.position = at
		box.rotation.y = atan2(-at.x, -at.z)
		add_child(box)
		mailboxes.append(box)


func _turned(at: Vector3, yaw: float, size: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)


# --- the streets ---

## A paved strip along a street, from u to u, with UV in metres for the paving shader.
func _strip(slot: int, from: float, to: float, height: float, half: float) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for corner: Vector2 in [Vector2(from, -half), Vector2(to, -half), Vector2(to, half),
			Vector2(from, -half), Vector2(to, half), Vector2(from, half)]:
		tool.set_uv(corner)
		tool.add_vertex(layout.on_street(slot, corner.x, corner.y) + Vector3.UP * height)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.mesh.surface_set_material(0, _paving(1))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _street(slot: int) -> void:
	var r: float = layout.gate_r
	_strip(slot, r - 1.5, r + TownLayout.STREET_LENGTH + 0.3, 0.015, TownLayout.STREET_HALF + 0.2)
	for side: float in [-1.0, 1.0]:
		# The alley floor.
		var yaw: Basis = Basis(Vector3.UP, atan2((layout.streets[slot]["side"] as Vector3).x, (layout.streets[slot]["side"] as Vector3).z))
		var floor_plate: MeshInstance3D = MeshInstance3D.new()
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(3.6, 6.5)
		plane.material = _paint(Color("3c3650"))
		floor_plate.mesh = plane
		floor_plate.transform = Transform3D(yaw, layout.on_street(slot, r + TownLayout.ALLEY_U,
				side * (TownLayout.STREET_HALF + 2.8)) + Vector3.UP * 0.012)
		add_child(floor_plate)
	var plates: Array = []
	for index: int in 6:
		var place: Dictionary = layout.lot(slot, index)
		var plate: Node3D = ToyModels.make("lot")
		plate.position = (place["pos"] as Vector3) + Vector3.UP * 0.02
		plate.rotation.y = place["yaw"]
		add_child(plate)
		plates.append(plate)
	lots.append(plates)
	var lamps: Array[Transform3D] = []
	var pots: Array[Transform3D] = []
	var bins: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for u: float in [0.6, 7.4, 20.6]:
			lamps.append(_turned(layout.on_street(slot, r + u, side * 7.2), 0.0))
			_light(layout.on_street(slot, r + u, side * 6.6) + Vector3.UP * 3.6, LAMP, 3.0, 9.0)
		pots.append(_turned(layout.on_street(slot, r + 11.5, side * 7.3), 0.0, 0.8))
		bins.append(_turned(layout.on_street(slot, r + 16.1 - 0.2, side * 7.35), _facing(slot).get_euler().y + PI * 0.5, 0.85))
	ToyModels.scatter(self, "lamp", lamps)
	ToyModels.scatter(self, "tree_cone", pots)
	ToyModels.scatter(self, "bins", bins)
	_signs(slot)
	_gate(slot)


## The payday camera looks over the gate, which would hide the first houses.
func show_gate(slot: int, on: bool) -> void:
	if slot >= 0 and slot < gates.size():
		(gates[slot]["node"] as Node3D).visible = on


## Posts, a board with the owner's name, and lights across the street, all in the owner's colour.
func _gate(slot: int) -> void:
	var gate: Node3D = ToyModels.make("gate")
	gate.transform = Transform3D(_facing(slot), layout.on_street(slot, layout.gate_r + 0.4, 0.0))
	add_child(gate)
	var paint: StandardMaterial3D = _paint(Color.WHITE, 0.4)
	var board: MeshInstance3D = MeshInstance3D.new()
	var plank: BoxMesh = BoxMesh.new()
	plank.size = Vector3(14.6, 1.15, 0.3)
	plank.material = paint
	board.mesh = plank
	board.position.y = 5.2
	gate.add_child(board)
	var names: Array[Label3D] = []
	for side: float in [-1.0, 1.0]:
		var label: Label3D = Label3D.new()
		label.position = Vector3(0, 5.2, side * 0.17)
		label.rotation.y = 0.0 if side > 0.0 else PI
		label.font = UiKit.Style.sign_font()
		label.font_size = 96
		label.pixel_size = 0.0085
		label.outline_size = 0
		gate.add_child(label)
		names.append(label)
	var bulbs: StandardMaterial3D = _paint(Color.WHITE, 0.5)
	bulbs.emission_enabled = true
	bulbs.emission_energy_multiplier = 1.8
	for u: float in [6.6, 13.2, 19.4]:
		_string_lights(slot, layout.gate_r + u, bulbs)
	gates.append({"node": gate, "board": paint, "bulbs": bulbs, "names": names})


## A sagging cable of bulbs over the street.
func _string_lights(slot: int, u: float, glow: Material) -> void:
	var count: int = 15
	var cable: SurfaceTool = SurfaceTool.new()
	cable.begin(Mesh.PRIMITIVE_TRIANGLES)
	cable.set_normal(Vector3.UP)
	var line: Callable = func(step: float) -> Vector3:
		var part: float = step / count
		return layout.on_street(slot, u, lerpf(-7.8, 7.8, part)) + Vector3.UP * (7.7 - sin(part * PI) * 1.0)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var bulb: SphereMesh = SphereMesh.new()
	bulb.radius = 0.1
	bulb.height = 0.24
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = glow
	many.mesh = bulb
	many.instance_count = count
	for index: int in count:
		var a: Vector3 = line.call(index)
		var b: Vector3 = line.call(index + 1)
		for point: Vector3 in [a, b, b + Vector3.UP * 0.035, a, b + Vector3.UP * 0.035, a + Vector3.UP * 0.035]:
			cable.add_vertex(point)
		many.set_instance_transform(index, Transform3D(Basis.IDENTITY, (line.call(index + 0.5) as Vector3) + Vector3.DOWN * 0.13))
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = cable.commit()
	var black: StandardMaterial3D = _paint(Color("15131c"))
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.mesh.surface_set_material(0, black)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var lit: MultiMeshInstance3D = MultiMeshInstance3D.new()
	lit.multimesh = many
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lit)


## Neon on the house fronts: a dark board, a glowing word and its light on the wet street.
func _signs(slot: int) -> void:
	var spots: Array = [[-1.0, 4.0], [1.0, 9.3], [-1.0, 18.4], [1.0, 18.8]]
	for index: int in spots.size():
		var side: float = spots[index][0]
		var pick: int = (slot * 2 + index) % SIGNS.size()
		var color: Color = NEON[(slot + index * 2) % NEON.size()]
		var out: Vector3 = layout.streets[slot]["side"] * -side
		var holder: Node3D = Node3D.new()
		holder.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)),
				layout.on_street(slot, layout.gate_r + float(spots[index][1]), side * (TownLayout.STREET_HALF - 0.14)) + Vector3.UP * 5.1)
		add_child(holder)
		var board: MeshInstance3D = MeshInstance3D.new()
		var plank: BoxMesh = BoxMesh.new()
		plank.size = Vector3(0.62 * SIGNS[pick].length() + 0.5, 1.15, 0.12)
		plank.material = _paint(Color("14121c"), 0.5)
		board.mesh = plank
		holder.add_child(board)
		var word: Label3D = Label3D.new()
		word.text = SIGNS[pick]
		word.font = UiKit.Style.sign_font()
		word.font_size = 110
		word.pixel_size = 0.0085
		word.outline_size = 0
		word.modulate = Color(color.r * 2.2, color.g * 2.2, color.b * 2.2)
		word.position.z = 0.08
		holder.add_child(word)
		var shine: OmniLight3D = _light(holder.position + out * 1.3 + Vector3.DOWN * 0.8, color, 2.4, 7.0)
		if index == 1:
			_tired_tube(word, shine, slot)
	_steam(slot)


## One sign in every street has a tube that is about to go.
func _tired_tube(word: Label3D, shine: OmniLight3D, slot: int) -> void:
	var full: Color = word.modulate
	var dim: Color = Color(full.r * 0.3, full.g * 0.3, full.b * 0.3)
	# Flashing can be turned down; then the sign simply stays on.
	if Settings.flash_amount() < 0.5:
		return
	var flicker: Tween = create_tween().set_loops()
	flicker.tween_interval(4.0 + slot * 1.3)
	for off: float in [0.05, 0.12]:
		flicker.tween_property(word, ^"modulate", dim, 0.02)
		flicker.parallel().tween_property(shine, ^"light_energy", 0.6, 0.02)
		flicker.tween_interval(off)
		flicker.tween_property(word, ^"modulate", full, 0.03)
		flicker.parallel().tween_property(shine, ^"light_energy", 2.4, 0.03)
		flicker.tween_interval(0.09)


## Steam from the drains, so that an empty street still breathes.
func _steam(slot: int) -> void:
	for spot: Array in [[6.5, -3.3], [16.0, 3.3]]:
		var cloud: GPUParticles3D = GPUParticles3D.new()
		var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
		way.direction = Vector3.UP
		way.spread = 10.0
		way.initial_velocity_min = 0.35
		way.initial_velocity_max = 0.7
		way.gravity = Vector3(0.12, 0.05, 0.0)
		way.scale_min = 1.1
		way.scale_max = 1.9
		way.color = Color("b8adc6", 0.3)
		var grow: CurveTexture = CurveTexture.new()
		grow.curve = Curve.new()
		grow.curve.add_point(Vector2(0.0, 0.35))
		grow.curve.add_point(Vector2(1.0, 1.0))
		way.scale_curve = grow
		var fade: GradientTexture1D = GradientTexture1D.new()
		fade.gradient = Gradient.new()
		fade.gradient.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
		way.color_ramp = fade
		cloud.process_material = way
		var puff: QuadMesh = QuadMesh.new()
		puff.size = Vector2.ONE
		puff.material = Vfx.smoke()
		cloud.draw_pass_1 = puff
		cloud.amount = 9
		cloud.lifetime = 4.5
		cloud.preprocess = 4.0
		cloud.visibility_range_end = 45.0
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.position = layout.on_street(slot, layout.gate_r + float(spot[0]), spot[1]) + Vector3.UP * 0.1
		add_child(cloud)


## Street lights cast no shadows and go out with distance, so that many of them stay cheap.
func _light(at: Vector3, color: Color, power: float, reach: float) -> OmniLight3D:
	var made: OmniLight3D = OmniLight3D.new()
	made.light_color = color
	made.light_energy = power
	made.omni_range = reach
	made.omni_attenuation = 1.2
	# No white spot under every lamp on the wet ground.
	made.light_specular = 0.06
	made.light_volumetric_fog_energy = 2.5
	made.distance_fade_enabled = true
	made.distance_fade_begin = 48.0
	made.distance_fade_length = 14.0
	made.position = at
	add_child(made)
	return made


# --- behind the houses ---

func _gardens() -> void:
	_garden_paths()
	var hedges: Array[Transform3D] = []
	for hedge: Dictionary in layout.hedges:
		var from: Vector3 = hedge["from"]
		var to: Vector3 = hedge["to"]
		var way: Vector3 = (to - from).normalized()
		var length: float = from.distance_to(to) + 0.6
		var pieces: int = maxi(ceili(length / 1.9), 1)
		for piece: int in pieces:
			hedges.append(_turned(from.lerp(to, (piece + 0.5) / pieces), atan2(-way.z, way.x)))
	ToyModels.scatter(self, "hedge", hedges)
	var round_trees: Array[Transform3D] = []
	var vents: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var crates: Array[Transform3D] = []
	var half: float = PI / layout.count
	var taken: Array[Vector3] = []
	for wedge: Dictionary in layout.wedges:
		for attempt: int in 360 / layout.count:
			var turn: float = float(wedge["angle"]) + _rng.randf_range(-0.9, 0.9) * half
			var at: Vector3 = _round(turn) * _rng.randf_range(layout.gate_r + 5.5, layout.gate_r + 18.5)
			if not layout.is_open(at, 0.9) or layout.street_at(at) >= 0 or _blocks_way(at) or _crowded(taken, at):
				continue
			taken.append(at)
			match _rng.randi() % 5:
				0: round_trees.append(_turned(at, _rng.randf() * TAU, _rng.randf_range(0.8, 1.1)))
				1: vents.append(_turned(at, _rng.randf() * TAU, _rng.randf_range(0.8, 1.1)))
				2: crates.append(_turned(at, _rng.randf() * TAU))
				_: bushes.append(_turned(at, _rng.randf() * TAU, _rng.randf_range(0.8, 1.2)))
	ToyModels.scatter(self, "tree_round", round_trees)
	ToyModels.scatter(self, "vent", vents)
	ToyModels.scatter(self, "bush", bushes)
	ToyModels.scatter(self, "crates", crates)


## A sandy path from alley to alley and out to the ring road, so that the short cut is easy to see.
func _garden_paths() -> void:
	var sand: StandardMaterial3D = _paint(Color("453e57"))
	var half: float = PI / layout.count
	for wedge: Dictionary in layout.wedges:
		var middle: float = wedge["angle"]
		# Where the alleys come out, seen from the middle of the town.
		var reach: float = half - atan2(TownLayout.STREET_HALF + TownLayout.ROW_DEPTH, layout.gate_r + TownLayout.ALLEY_U)
		var bend: float = Vector2(TownLayout.STREET_HALF + TownLayout.ROW_DEPTH, layout.gate_r + TownLayout.ALLEY_U).length()
		var points: Array[Vector3] = []
		var steps: int = 24
		for step: int in steps + 1:
			var part: float = float(step) / steps * 2.0 - 1.0
			points.append(_round(middle + part * reach) * lerpf(layout.gate_r + 11.0, bend, pow(absf(part), 3.0)))
		_ribbon(points, 2.2, sand)
		var out: Vector3 = wedge["out"]
		_ribbon([out * (layout.gate_r - 0.5), out * (layout.gate_r + 5.0), out * (layout.gate_r + 11.0)], 2.4, sand)


func _ribbon(points: Array[Vector3], wide: float, material: Material) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for index: int in points.size() - 1:
		var a: Vector3 = points[index]
		var b: Vector3 = points[index + 1]
		var before: Vector3 = points[maxi(index - 1, 0)]
		var after: Vector3 = points[mini(index + 2, points.size() - 1)]
		var side_a: Vector3 = (b - before).normalized().cross(Vector3.UP) * wide * 0.5
		var side_b: Vector3 = (after - a).normalized().cross(Vector3.UP) * wide * 0.5
		for point: Vector3 in [a - side_a, b + side_b, a + side_a, a - side_a, b - side_b, b + side_b]:
			tool.add_vertex(point + Vector3.UP * 0.006)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.mesh.surface_set_material(0, material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _crowded(taken: Array[Vector3], at: Vector3) -> bool:
	for other: Vector3 in taken:
		if TownLayout.flat_distance(other, at) < 2.6:
			return true
	return false


## Keeps the footpath through a garden free: the arc between its two alleys and the way to the ring.
func _blocks_way(at: Vector3) -> bool:
	for arch: Dictionary in layout.arches:
		if TownLayout.flat_distance(arch["pos"], at) < 6.0:
			return true
	for wedge: Dictionary in layout.wedges:
		var out: Vector3 = wedge["out"]
		if at.dot(out) > 0.0 and absf(at.cross(out).y) < 2.2:
			return true
	return absf(at.length() - layout.gate_r - 11.0) < 2.2


## The rest of the city: two rings of dark blocks with lights on, so the world does not end at the wall.
func _far_away() -> void:
	var blocks: Array[Transform3D] = []
	for ring: int in 2:
		var count: int = 11 + ring * 3
		for index: int in count:
			var turn: float = TAU * (index + ring * 0.5) / count
			var out: Vector3 = _round(turn)
			blocks.append(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.2)),
					out * (layout.edge_r + 22.0 + ring * 20.0 + _rng.randf_range(0.0, 6.0))))
	ToyModels.scatter(self, "skyline", blocks, false)
