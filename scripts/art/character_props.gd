# The loose items, built in code: banknote bundles and coins, the rolled Deed with its seal, the
# glue puddle, smoke, the parachute crate with its beacon, darts, drones and the carried cash bag.
# Cosmetic only. Preload by path.
extends RefCounted

const Kit := preload("res://scripts/art/character_kit.gd")
const Prop := preload("res://scripts/art/character_prop.gd")

const GOLD: Color = Color("f6bd3c")
const NOTE: Color = Color("8fd48a")
const NOTE_INK: Color = Color("2f7a4a")
const PARCHMENT: Color = Color("fbeac2")
const WOOD: Color = Color("b9793c")
const WOOD_DARK: Color = Color("7a4a24")

const SMOKE_SHADER: String = "
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_back;
varying vec3 world_normal;

void vertex() {
	float wobble = sin(VERTEX.x * 7.0 + TIME * 1.4) * sin(VERTEX.y * 6.0 - TIME * 1.1) * sin(VERTEX.z * 8.0 + TIME);
	VERTEX += NORMAL * wobble * 0.12;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float light = clamp(normalize(world_normal).y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(vec3(0.19, 0.19, 0.28), vec3(0.54, 0.53, 0.63), light);
	// Fades out close to the camera, so someone inside the cloud sees no more than before.
	ALPHA = smoothstep(0.0, 0.75, facing) * 0.9 * smoothstep(0.8, 3.0, length(VERTEX));
}
"

static var _smoke: ShaderMaterial
static var _smoke_core: StandardMaterial3D


static func _note(kit: Kit, at: Vector3, yaw: float, thick: float = 0.016) -> void:
	var basis: Basis = Basis(Vector3.UP, yaw)
	kit.box(Kit.MATTE, at, Vector3(0.42, thick, 0.22), 0.006, NOTE, basis, 1)
	var top: Vector3 = at + Vector3(0, thick * 0.5 + 0.002, 0)
	kit.ring(Kit.MATTE_FLAT, top, 0.055, 0.009, NOTE_INK, basis * Basis(Vector3.RIGHT, PI * 0.5), 12, 4)
	for side: float in [-1.0, 1.0]:
		kit.box(Kit.MATTE_FLAT, top + basis * Vector3(side * 0.15, 0, 0), Vector3(0.035, 0.004, 0.16), 0.002,
				NOTE_INK, basis, 1)


static func _coin(kit: Kit, at: Vector3, basis: Basis, radius: float = 0.1) -> void:
	kit.slab(Kit.METAL, at, Kit.disc(radius, 16), radius * 0.3, GOLD, basis)
	for face: float in [-1.0, 1.0]:
		kit.slab(Kit.METAL_FLAT, at + basis.z * face * radius * 0.16, Kit.star(5, radius * 0.55, radius * 0.25),
				0.01, Color("ffe58a"), basis)


## A banded bundle of notes with coins spilling round it; bigger amounts stack higher.
static func cash(amount: float) -> Prop:
	var prop: Prop = Prop.new()
	prop.spin = 1.4
	prop.bob = 0.05
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = int(amount * 100.0) + 3
	var kit: Kit = Kit.new()
	var layers: int = clampi(2 + int(amount / 1.5), 3, 8)
	for i: int in layers:
		_note(kit, Vector3(random.randf_range(-0.015, 0.015), -0.12 + i * 0.026,
				random.randf_range(-0.015, 0.015)), random.randf_range(-0.08, 0.08), 0.024)
	var top: float = -0.12 + (layers - 1) * 0.026
	kit.box(Kit.GLOSS_FLAT, Vector3(0, (top - 0.12) * 0.5, 0), Vector3(0.11, top + 0.12 + 0.05, 0.245), 0.012,
			Color("fff3c8"), Basis.IDENTITY, 1)
	_note(kit, Vector3(0.05, top + 0.055, 0.02), 0.6)
	_coin(kit, Vector3(0.28, -0.04, 0.05), Basis(Vector3.UP, 0.5), 0.095)
	_coin(kit, Vector3(-0.27, -0.1, -0.08), Basis(Vector3.RIGHT, -1.3), 0.085)
	_coin(kit, Vector3(-0.2, 0.06, 0.14), Basis(Vector3.UP, -0.7), 0.075)
	kit.commit(prop.body)
	return prop


## A rolled title deed tied with a ribbon and a wax seal. The ribbon can be recoloured.
static func deed_roll(parent: Node3D, ribbon: Color) -> StandardMaterial3D:
	var tilt: Basis = Basis(Vector3.BACK, 0.35)
	var kit: Kit = Kit.new()
	kit.lathe(Kit.MATTE, Vector3.ZERO, PackedVector2Array([Vector2(0.075, -0.31), Vector2(0.11, -0.3),
			Vector2(0.11, 0.3), Vector2(0.075, 0.31)]), PARCHMENT, 18, tilt)
	for end: float in [-1.0, 1.0]:
		var centre: Vector3 = tilt.y * end * 0.305
		kit.ball(Kit.MATTE_FLAT, centre, Vector3(0.076, 0.012, 0.076), Color("c9a56a"), 14, 5, tilt)
		kit.ring(Kit.MATTE_FLAT, centre + tilt.y * end * 0.012, 0.042, 0.007, Color("8d6a38"),
				tilt * Basis(Vector3.RIGHT, PI * 0.5), 14, 4)
	# The loose edge of the sheet hanging open.
	kit.sheet(Kit.CLOTH, func(u: float, v: float) -> Vector3:
		return tilt * Vector3(0.09 + v * 0.17, (u - 0.5) * 0.54, -0.07 - sin(v * 2.2) * 0.04),
			2, 5, PARCHMENT, Vector3.FORWARD)
	for i: int in 3:
		kit.box(Kit.MATTE_FLAT, tilt * Vector3(0.19, 0.12 - i * 0.1, -0.118), Vector3(0.09, 0.018, 0.006), 0.002,
				Color("8d6a38"), tilt, 1)
	var seal: Vector3 = Vector3(-0.015, -0.01, -0.13)
	kit.slab(Kit.GLOSS, seal, Kit.star(12, 0.085, 0.07), 0.03, Color("d5332c"), tilt)
	kit.slab(Kit.GLOSS_FLAT, seal + Vector3(0, 0, -0.018), Kit.star(5, 0.04, 0.018), 0.012, GOLD, tilt)
	kit.commit(parent)
	var band: Kit = Kit.new()
	band.ring(Kit.GLOSS_FLAT, Vector3.ZERO, 0.115, 0.024, Color.WHITE, tilt * Basis(Vector3.RIGHT, PI * 0.5), 22, 7)
	for side: float in [-1.0, 1.0]:
		band.tube(Kit.GLOSS_FLAT, Kit.curve(Vector3(0, -0.02, -0.13), Vector3(side * 0.07, -0.08, -0.17),
				Vector3(side * 0.08, -0.2, -0.13), 5), 0.022, 0.016, Color.WHITE, 6)
	var strip: MeshInstance3D = band.commit(parent)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.roughness = 0.35
	material.albedo_color = ribbon
	strip.material_override = material
	return material


static func deed() -> Prop:
	var prop: Prop = Prop.new()
	prop.spin = 1.1
	prop.bob = 0.09
	deed_roll(prop.body, Tokens.ALARM_RED)
	var glint: Kit = Kit.new()
	for i: int in 3:
		var angle: float = TAU * i / 3.0
		glint.slab(Kit.GLINT, Vector3(cos(angle) * 0.42, 0.12 * i - 0.1, sin(angle) * 0.42), Kit.star(4, 0.07, 0.018),
				0.012, Color("fff2a8"), Basis(Vector3.UP, -angle + PI * 0.5))
	glint.commit(prop.body)
	return prop


## A splat of violet glue, 1.4 m across like the trap it shows.
static func glue() -> Prop:
	var prop: Prop = Prop.new()
	var kit: Kit = Kit.new()
	var rim: Callable = func(angle: float) -> float:
		return 0.62 + sin(angle * 5.0) * 0.07 + sin(angle * 9.0 + 1.3) * 0.045
	kit.sheet(Kit.GLOSS, func(u: float, v: float) -> Vector3:
		var angle: float = u * TAU
		var r: float = v * (rim.call(angle) as float)
		return Vector3(cos(angle) * r, 0.055 * sqrt(maxf(1.0 - pow(v, 3.0), 0.0)) - 0.035, sin(angle) * r),
			40, 6, Tokens.GADGET_VIOLET, Vector3.UP)
	for blob: Vector3 in [Vector3(0.66, 0.11, 0.2), Vector3(-0.55, 0.09, 0.46), Vector3(-0.3, 0.07, -0.66),
			Vector3(0.45, 0.06, -0.54)]:
		kit.ball(Kit.GLOSS, Vector3(blob.x, -0.035, blob.z), Vector3(blob.y, blob.y * 0.45, blob.y),
				Tokens.GADGET_VIOLET, 12, 7)
	for bubble: Vector3 in [Vector3(0.18, 0.09, -0.1), Vector3(-0.25, 0.065, 0.14), Vector3(0.05, 0.045, 0.3),
			Vector3(-0.12, 0.035, -0.3)]:
		kit.ball(Kit.GLOSS_FLAT, Vector3(bubble.x, 0.0, bubble.z), Vector3(bubble.y, bubble.y * 0.7, bubble.y),
				Color("a48dff"), 12, 7)
		kit.ball(Kit.GLINT, Vector3(bubble.x - bubble.y * 0.3, bubble.y * 0.62, bubble.z - bubble.y * 0.3),
				Vector3.ONE * bubble.y * 0.2, Color.WHITE, 6, 4)
	kit.commit(prop.body)
	return prop


## A churning cloud filling the same space as the smoke's effect (a `radius` wide, 4 m tall).
static func smoke(radius: float) -> Prop:
	if _smoke == null:
		var shader: Shader = Shader.new()
		shader.code = SMOKE_SHADER
		_smoke = ShaderMaterial.new()
		_smoke.shader = shader
		_smoke_core = StandardMaterial3D.new()
		_smoke_core.albedo_color = Color(0.6, 0.59, 0.68, Tokens.SMOKE.a)
		_smoke_core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var prop: Prop = Prop.new()
	prop.spin = 0.22
	prop.bob = 0.06
	var core: SphereMesh = SphereMesh.new()
	core.radius = radius * 0.86
	core.height = 3.5
	core.material = _smoke_core
	_smoke_ball(prop.body, core, Vector3(0, -0.1, 0), 1.0)
	var puff: SphereMesh = SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 20
	puff.rings = 10
	puff.material = _smoke
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 11
	for i: int in 34:
		var angle: float = i * 2.4
		var out: float = radius * (0.83 if i < 20 else 0.45)
		var height: float = [-1.0, 0.05, 1.05][i % 3] if i < 20 else random.randf_range(0.8, 1.6)
		_smoke_ball(prop.body, puff, Vector3(cos(angle) * out, height, sin(angle) * out),
				random.randf_range(0.2, 0.3) * radius)
	return prop


static func _smoke_ball(parent: Node3D, mesh: Mesh, at: Vector3, size: float) -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.scale = Vector3.ONE * size
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


## The drop crate, its base 0.5 m below the origin. While still in the air it hangs under a
## parachute and comes down over `fall_s` seconds.
static func crate(landed: bool, fall_s: float) -> Prop:
	var prop: Prop = Prop.new()
	prop.appear = false
	if not landed:
		prop.fall_s = fall_s
		prop.fall_m = 14.0
		prop.sway = 0.07
	var kit: Kit = Kit.new()
	kit.box(Kit.MATTE, Vector3.ZERO, Vector3(0.92, 0.92, 0.92), 0.03, WOOD, Basis.IDENTITY, 1)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Kit.MATTE, Vector3(x * 0.45, 0, z * 0.45), Vector3(0.13, 1.0, 0.13), 0.02, WOOD_DARK, Basis.IDENTITY, 1)
			kit.box(Kit.METAL, Vector3(x * 0.46, 0.46, z * 0.46), Vector3(0.17, 0.12, 0.17), 0.03, GOLD)
	for y: float in [-0.44, 0.44]:
		for i: int in 4:
			var turn: Basis = Basis(Vector3.UP, PI * 0.5 * i)
			kit.box(Kit.MATTE, turn * Vector3(0, y, 0.45), Vector3(0.86, 0.11, 0.11), 0.02, WOOD_DARK, turn, 1)
	for i: int in 4:
		var turn: Basis = Basis(Vector3.UP, PI * 0.5 * i)
		kit.slab(Kit.GLOSS, turn * Vector3(0, 0, 0.475), Kit.disc(0.22, 20), 0.03, Tokens.ALARM_RED, turn)
		kit.slab(Kit.METAL_FLAT, turn * Vector3(0, 0, 0.5), Kit.star(5, 0.16, 0.07), 0.02, GOLD, turn)
	kit.commit(prop.body)
	if not landed:
		var chute: Kit = Kit.new()
		for gore: int in 10:
			var color: Color = Tokens.ALARM_RED if gore % 2 == 0 else Tokens.PAPER
			chute.sheet(Kit.CLOTH, func(u: float, v: float) -> Vector3:
				var angle: float = TAU * (gore + u) / 10.0
				var rise: float = v * PI * 0.5
				var r: float = cos(rise) * (1.15 - sin(u * PI) * 0.05)
				return Vector3(cos(angle) * r, 1.75 + sin(rise) * 0.7 - sin(u * PI) * (1.0 - v) * 0.1,
						sin(angle) * r), 4, 6, color, Vector3.ZERO)
			var edge: float = TAU * gore / 10.0
			chute.tube(Kit.MATTE_FLAT, PackedVector3Array([Vector3(cos(edge) * 1.14, 1.75, sin(edge) * 1.14),
					Vector3(cos(edge) * 0.4, 0.48, sin(edge) * 0.4)]), 0.012, 0.012, Kit.INK, 4, false)
		chute.commit(prop.body)
	return prop


## A tall pulsing column of light over the drop spot; its origin is 30 m up.
static func beacon() -> Prop:
	var prop: Prop = Prop.new()
	prop.appear = false
	for layer: int in 2:
		var column: CylinderMesh = CylinderMesh.new()
		column.top_radius = 0.12 + layer * 0.28
		column.bottom_radius = column.top_radius
		column.height = 58.0
		column.cap_top = false
		column.cap_bottom = false
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(Tokens.LOOT_GOLD, 0.6 if layer == 0 else 0.18)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		column.material = material
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.mesh = column
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prop.body.add_child(instance)
	for i: int in 2:
		var ring: Node3D = Node3D.new()
		ring.position.y = -29.9
		var kit: Kit = Kit.new()
		kit.ring(Kit.GLINT, Vector3.ZERO, 1.2, 0.035, Tokens.LOOT_GOLD, Basis(Vector3.RIGHT, PI * 0.5), 36, 5)
		kit.commit(ring)
		prop.body.add_child(ring)
		prop.pulses.append(ring)
	return prop


## A stun dart pointing along -Z.
static func dart() -> Prop:
	var prop: Prop = Prop.new()
	prop.appear = false
	var along: Basis = Basis(Vector3.RIGHT, -PI * 0.5)
	var kit: Kit = Kit.new()
	kit.lathe(Kit.GLOSS, Vector3.ZERO, PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.055, -0.18),
			Vector2(0.065, 0.1), Vector2(0.04, 0.16), Vector2(0.0, 0.17)]), Tokens.ALARM_RED, 12, along)
	kit.tube(Kit.METAL, PackedVector3Array([Vector3(0, 0, -0.16), Vector3(0, 0, -0.34)]), 0.022, 0.005,
			Color("dfe6f0"), 8)
	kit.ring(Kit.GLOSS_FLAT, Vector3(0, 0, -0.03), 0.066, 0.016, GOLD, Basis.IDENTITY, 14, 6)
	for i: int in 4:
		var turn: Basis = Basis(Vector3.BACK, PI * 0.5 * i)
		kit.slab(Kit.GLOSS_FLAT, turn * Vector3(0, 0.085, 0.14), PackedVector2Array([Vector2(-0.1, -0.05),
				Vector2(0.09, -0.05), Vector2(0.1, 0.07), Vector2(0.01, 0.07)]), 0.014, Tokens.GADGET_VIOLET,
				turn * Basis(Vector3.UP, -PI * 0.5))
	for i: int in 3:
		kit.ball(Kit.GLINT, Vector3(0, 0, 0.3 + i * 0.14), Vector3.ONE * (0.04 - i * 0.011), Color("ffd7a0"), 8, 5)
	kit.commit(prop.body)
	return prop


## The collector drone: a round pod with one eye, four rotors and a money claw, facing -Z.
static func drone() -> Prop:
	var prop: Prop = Prop.new()
	prop.bob = 0.07
	prop.bob_rate = 5.0
	prop.sway = 0.05
	var shell: Color = Tokens.GADGET_VIOLET
	var kit: Kit = Kit.new()
	kit.ball(Kit.GLOSS, Vector3.ZERO, Vector3(0.25, 0.17, 0.25), shell, 22, 14)
	kit.ring(Kit.METAL, Vector3.ZERO, 0.245, 0.022, GOLD, Basis(Vector3.RIGHT, PI * 0.5), 26, 6)
	kit.ball(Kit.GLOSS_FLAT, Vector3(0, 0.02, -0.215), Vector3(0.1, 0.1, 0.06), Color("fffdf8"), 14, 9)
	kit.ball(Kit.GLINT, Vector3(0, 0.015, -0.272), Vector3(0.042, 0.042, 0.015), Tokens.ALARM_RED, 10, 6)
	kit.box(Kit.MATTE_FLAT, Vector3(0, 0.11, -0.22), Vector3(0.24, 0.045, 0.07), 0.02, Kit.INK,
			Basis(Vector3.RIGHT, 0.4))
	kit.ball(Kit.GLINT, Vector3(0, 0.2, 0), Vector3.ONE * 0.04, Color("ff6a5c"), 8, 5)
	for i: int in 4:
		var angle: float = PI * 0.25 + PI * 0.5 * i
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var hub: Vector3 = out * 0.43 + Vector3(0, 0.07, 0)
		kit.tube(Kit.GLOSS, PackedVector3Array([out * 0.18, hub]), 0.032, 0.026, shell.darkened(0.3), 8)
		kit.ball(Kit.GLOSS, hub, Vector3(0.05, 0.055, 0.05), Tokens.PAPER, 10, 7)
		kit.ring(Kit.GLOSS, hub + Vector3(0, 0.05, 0), 0.17, 0.014, Tokens.PAPER, Basis(Vector3.RIGHT, PI * 0.5), 22, 5)
		var rotor: Node3D = Node3D.new()
		rotor.position = hub + Vector3(0, 0.065, 0)
		rotor.rotation.y = i * 0.7
		var blades: Kit = Kit.new()
		for side: float in [-1.0, 1.0]:
			blades.ball(Kit.MATTE_FLAT, Vector3(side * 0.075, 0, 0), Vector3(0.078, 0.007, 0.022), Kit.INK, 10, 5)
		blades.commit(rotor)
		prop.body.add_child(rotor)
		prop.rotors.append(rotor)
	for side: float in [-1.0, 1.0]:
		kit.tube(Kit.METAL, Kit.curve(Vector3(side * 0.08, -0.13, 0), Vector3(side * 0.17, -0.27, 0),
				Vector3(side * 0.05, -0.34, 0), 6), 0.02, 0.012, Color("dfe6f0"), 6)
	_coin(kit, Vector3(0, -0.33, 0), Basis.IDENTITY, 0.085)
	kit.commit(prop.body)
	return prop


## The cash a player is seen carrying: a little tied sack with notes poking out.
static func cash_bag(parent: Node3D) -> void:
	var kit: Kit = Kit.new()
	kit.lathe(Kit.WEAVE, Vector3.ZERO, PackedVector2Array([Vector2(0.0, -0.27), Vector2(0.2, -0.25),
			Vector2(0.29, -0.14), Vector2(0.3, -0.01), Vector2(0.23, 0.11), Vector2(0.11, 0.19),
			Vector2(0.075, 0.23), Vector2(0.13, 0.31), Vector2(0.1, 0.31), Vector2(0.0, 0.27)]), Color("e8b23a"), 22)
	kit.ring(Kit.GLOSS, Vector3(0, 0.215, 0), 0.085, 0.03, WOOD_DARK, Basis(Vector3.RIGHT, PI * 0.5), 18, 6)
	for side: float in [-1.0, 1.0]:
		kit.box(Kit.MATTE, Vector3(side * 0.045, 0.34, 0), Vector3(0.09, 0.14, 0.012), 0.005, NOTE,
				Basis(Vector3.BACK, -side * 0.35), 1)
		# A dollar mark on the front and back.
		var mark: PackedVector3Array = PackedVector3Array()
		for i: int in 17:
			var t: float = i / 16.0
			var bend: float = PI * 0.3 + t * PI * 1.4 if t <= 0.5 else PI * 0.5 - (t - 0.5) * 2.0 * PI * 1.2
			mark.append(Vector3(cos(bend) * 0.062 * side, (0.008 if t <= 0.5 else -0.082) + sin(bend) * 0.045,
					side * 0.303))
		kit.tube(Kit.MATTE_FLAT, mark, 0.016, 0.016, Kit.INK, 6)
		kit.tube(Kit.MATTE_FLAT, PackedVector3Array([Vector3(0, -0.15, side * 0.305), Vector3(0, 0.08, side * 0.285)]),
				0.012, 0.012, Kit.INK, 5)
	kit.commit(parent)
