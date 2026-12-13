# The four living objects, built in code on the shared rig (spec 10.3): Oinkers the piggy bank,
# Vaultie the walking safe, Sackett the money bag and Ching the cash register. Original designs.
# All face -Z with the feet at the origin. Cosmetic only. Preload by path.
extends RefCounted

const Kit := preload("res://scripts/art/character_kit.gd")
const Rig := preload("res://scripts/art/character_rig.gd")

const WHITE: Color = Color("fdf9f0")
const GOLD: Color = Color("f4bd45")
const CHROME: Color = Color("dfe6f0")
const PAPER_GREEN: Color = Color("a6dfa0")
const BILL_INK: Color = Color("2f7a4a")


static func make(character: String, color: Color) -> Rig:
	var rig: Rig = Rig.new()
	rig.name = "Rig"
	rig.character = character
	rig.accent = color
	match character:
		"vaultie":
			_vaultie(rig, color)
		"sackett":
			_sackett(rig, color)
		"ching":
			_ching(rig, color)
		_:
			rig.character = "oinkers"
			_oinkers(rig, color)
	return rig


# --- Shared pieces -----------------------------------------------------------

static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node: Node3D = Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


static func _legs(rig: Rig, hip: float, half_width: float, limb: Color, shoe: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var leg: Node3D = _pivot(rig, Vector3(side * half_width, hip, 0))
		rig.legs.append(leg)
		var kit: Kit = Kit.new()
		var floor_y: float = -hip
		kit.tube(Kit.GLOSS, Kit.curve(Vector3.ZERO, Vector3(side * 0.01, floor_y * 0.5, -0.05),
				Vector3(side * 0.01, floor_y + 0.13, 0.0), 5), 0.078, 0.062, limb, 8)
		kit.box(Kit.MATTE, Vector3(0, floor_y + 0.035, -0.05), Vector3(0.2, 0.07, 0.31), 0.035, WHITE)
		kit.ball(Kit.GLOSS, Vector3(0, floor_y + 0.095, -0.035), Vector3(0.095, 0.075, 0.135), shoe, 14, 8)
		kit.ball(Kit.MATTE_FLAT, Vector3(0, floor_y + 0.08, -0.152), Vector3(0.07, 0.042, 0.05), WHITE, 10, 6)
		kit.ring(Kit.MATTE, Vector3(0, floor_y + 0.155, 0.0), 0.06, 0.022, WHITE,
				Basis(Vector3.RIGHT, PI * 0.5), 14, 6)
		for lace: int in 2:
			kit.box(Kit.MATTE_FLAT, Vector3(0, floor_y + 0.163 - lace * 0.012, -0.075 - lace * 0.038),
					Vector3(0.085, 0.014, 0.022), 0.006, WHITE, Basis(Vector3.RIGHT, -0.4), 1)
		kit.commit(leg)


## Rubber-hose arms ending in white cartoon gloves.
static func _arms(rig: Rig, shoulder: Vector3, limb: Color, reach: float = 0.29) -> void:
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = _pivot(rig.body, Vector3(side * shoulder.x, shoulder.y, shoulder.z))
		rig.arms.append(arm)
		var kit: Kit = Kit.new()
		var hand: Vector3 = Vector3(side * 0.13, -reach, -0.04)
		kit.tube(Kit.GLOSS, Kit.curve(Vector3.ZERO, Vector3(side * 0.17, -0.02, 0.01), hand, 7), 0.064, 0.05, limb, 8)
		var aim: Basis = Basis(Vector3.BACK, side * 0.3)
		var down: Vector3 = aim * Vector3.DOWN
		var across: Vector3 = aim * Vector3.RIGHT
		kit.ring(Kit.MATTE, hand + down * 0.005, 0.058, 0.028, WHITE, aim * Basis(Vector3.RIGHT, PI * 0.5), 12, 6)
		kit.ball(Kit.MATTE, hand + down * 0.085, Vector3(0.09, 0.09, 0.07), WHITE, 12, 8, aim)
		for finger: int in 3:
			var spread: float = (finger - 1) * 0.052
			var root: Vector3 = hand + down * 0.12 + across * spread
			kit.tube(Kit.MATTE, PackedVector3Array([root, root + down * 0.075 + across * spread * 0.5]),
					0.034, 0.03, WHITE, 7)
		var thumb: Vector3 = hand + down * 0.07 - across * side * 0.065 + Vector3(0, 0, -0.025)
		kit.tube(Kit.MATTE, PackedVector3Array([thumb, thumb + down * 0.045 - across * side * 0.045
				+ Vector3(0, 0, -0.01)]), 0.034, 0.029, WHITE, 7)
		kit.commit(arm)


## A glossy ball eye with an iris that can look around and a lid that blinks.
static func _eye(rig: Rig, body: Kit, at: Vector3, yaw: float, radius: float, iris: Color, lid: Color, slant: float) -> void:
	var eye: Node3D = _pivot(rig.body, at)
	eye.rotation.y = yaw
	# The white never moves, so it is drawn as part of the body.
	body.ball(Kit.GLOSS_FLAT, at, Vector3.ONE * radius, Color("fffdf8"), 14, 10, Basis(Vector3.UP, yaw))
	var gaze: Node3D = _pivot(eye, Vector3.ZERO)
	var pupil: Kit = Kit.new()
	pupil.ball(Kit.GLOSS_FLAT, Vector3(0, 0, -radius * 0.86), Vector3(0.56, 0.56, 0.22) * radius, iris, 12, 7)
	pupil.ball(Kit.GLOSS_FLAT, Vector3(0, 0, -radius * 1.02), Vector3(0.3, 0.3, 0.12) * radius, Kit.INK, 10, 6)
	pupil.ball(Kit.GLINT, Vector3(radius * 0.22, radius * 0.1, -radius * 1.13), Vector3.ONE * radius * 0.13,
			Color.WHITE, 8, 5)
	pupil.commit(gaze).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tilt: Node3D = _pivot(eye, Vector3.ZERO)
	tilt.rotation.z = slant
	var lid_node: Node3D = _pivot(tilt, Vector3.ZERO)
	var shell: Kit = Kit.new()
	var r: float = radius * 1.17
	shell.sheet(Kit.GLOSS_FLAT, func(u: float, v: float) -> Vector3:
		var polar: float = v * PI * 0.52
		return Vector3(sin(polar) * cos(u * TAU), cos(polar), sin(polar) * sin(u * TAU)) * r,
			16, 6, lid, Vector3.ZERO)
	shell.ring(Kit.MATTE_FLAT, Vector3(0, r * cos(PI * 0.52), 0), r * sin(PI * 0.52), radius * 0.075,
			lid.darkened(0.42), Basis(Vector3.RIGHT, PI * 0.5), 16, 4)
	shell.commit(lid_node).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lid_node.rotation.x = rig.lid_open
	rig.eyes.append({"lid": lid_node, "gaze": gaze})


## The domino mask on any body: `surface.call(angle, y)` is a point on the body (angle 0 is the
## front) and `outward.call(angle)` the way it faces. Also places the eyes.
static func _mask(rig: Rig, kit: Kit, surface: Callable, outward: Callable, y: float, half: float,
		reach: float, eye_angle: float, eye_radius: float, iris: Color, lid: Color, slant: float) -> void:
	kit.sheet(Kit.CLOTH, func(u: float, v: float) -> Vector3:
		var t: float = u * 2.0 - 1.0
		var fade: float = sqrt(maxf(1.0 - pow(t, 6.0), 0.0))
		var swell: float = sin(PI * absf(t))
		var top: float = y + half * (0.82 + 0.42 * swell) * maxf(fade, 0.3)
		var bottom: float = y - half * (0.55 + 0.6 * swell) * maxf(fade, 0.3)
		var angle: float = t * reach
		var at: float = lerpf(top, bottom, v)
		return (surface.call(angle, at) as Vector3) + (outward.call(angle) as Vector3) * 0.014,
			26, 5, Kit.INK, Vector3.ZERO if outward.call(1.0) != outward.call(0.0) else outward.call(0.0))
	for side: float in [-1.0, 1.0]:
		var angle: float = side * eye_angle
		var out: Vector3 = outward.call(angle)
		var at: Vector3 = (surface.call(angle, y) as Vector3) + out * (0.02 - eye_radius * 0.3)
		_eye(rig, kit, at, atan2(-out.x, -out.z), eye_radius, iris, lid, side * slant)


## The strap round a rounded body, with the knot and two loose tails at the back.
static func _strap(kit: Kit, surface: Callable, outward: Callable, y: float, half: float) -> void:
	kit.sheet(Kit.CLOTH, func(u: float, v: float) -> Vector3:
		var angle: float = u * TAU
		var at: float = y + half * lerpf(0.5, -0.5, v)
		return (surface.call(angle, at) as Vector3) + (outward.call(angle) as Vector3) * 0.008,
			32, 2, Kit.INK, Vector3.ZERO)
	_knot(kit, (surface.call(PI, y) as Vector3) + Vector3(0, 0, 0.02))


static func _knot(kit: Kit, at: Vector3) -> void:
	kit.ball(Kit.MATTE, at, Vector3(0.07, 0.055, 0.045), Kit.INK, 10, 7)
	for side: float in [-1.0, 1.0]:
		kit.sheet(Kit.CLOTH, func(u: float, v: float) -> Vector3:
			return at + Vector3(side * (0.02 + v * 0.11) + (u - 0.5) * (0.05 + v * 0.05), -v * 0.19, 0.02 + v * 0.07),
				2, 6, Kit.INK, Vector3.BACK, func(_u: float, v: float) -> float: return v)


## The player's symbol on a disc of the player's colour, facing `facing` (usually the back).
static func _badge(kit: Kit, at: Vector3, basis: Basis, color: Color, radius: float) -> void:
	kit.slab(Kit.GLOSS_FLAT, at, Kit.disc(radius, 20), 0.028, WHITE, basis)
	kit.slab(Kit.GLOSS_FLAT, at + basis.z * 0.008, Kit.disc(radius * 0.84, 20), 0.028, color, basis)
	var mark: Color = Kit.INK if color.get_luminance() > 0.55 else WHITE
	var index: int = maxi(Tokens.PLAYER_COLORS.find(color), 0)
	kit.slab(Kit.MATTE_FLAT, at + basis.z * 0.022, Kit.symbol(index, radius * 0.46), 0.02, mark, basis)


static func _bill(kit: Kit, at: Vector3, basis: Basis, size: Vector2 = Vector2(0.14, 0.26)) -> void:
	kit.box(Kit.MATTE, at, Vector3(size.x, size.y, 0.012), 0.005, PAPER_GREEN, basis, 1)
	for face: float in [-1.0, 1.0]:
		kit.ring(Kit.MATTE_FLAT, at + basis * Vector3(0, size.y * 0.12, face * 0.008), size.x * 0.22, 0.007,
				BILL_INK, basis, 12, 4)
		for corner: float in [-1.0, 1.0]:
			kit.box(Kit.MATTE_FLAT, at + basis * Vector3(corner * size.x * 0.28, size.y * 0.38, face * 0.007),
					Vector3(size.x * 0.18, size.y * 0.07, 0.004), 0.002, BILL_INK, basis, 1)


# --- Oinkers -----------------------------------------------------------------

static func _oinkers(rig: Rig, color: Color) -> void:
	var pink: Color = Color("fb7fa9")
	var deep: Color = Color("e85a88")
	var mid: float = 0.88
	var radii: Vector3 = Vector3(0.49, 0.455, 0.47)
	rig.setup(0.48)
	rig.head_y = 1.5
	rig.lid_open = 0.28
	_legs(rig, 0.48, 0.2, deep, color)
	_arms(rig, Vector3(0.43, mid - 0.04, 0.0), deep)
	var surface: Callable = func(angle: float, y: float) -> Vector3:
		var k: float = sqrt(maxf(1.0 - pow((y - mid) / radii.y, 2.0), 0.0))
		return Vector3(radii.x * k * sin(angle), y, -radii.z * k * cos(angle))
	var outward: Callable = func(angle: float) -> Vector3: return Vector3(sin(angle), 0, -cos(angle))
	var kit: Kit = Kit.new()
	kit.ball(Kit.GLOSS, Vector3(0, mid, 0), radii, pink, 30, 20)
	_mask(rig, kit, surface, outward, mid + 0.13, 0.11, 1.05, 0.31, 0.098, Color("7a4424"), pink, 0.14)
	_strap(kit, surface, outward, mid + 0.13, 0.11)
	# Snout.
	var nose: Basis = Basis(Vector3.RIGHT, -PI * 0.5)
	kit.lathe(Kit.GLOSS, Vector3(0, mid - 0.09, -radii.z + 0.06), PackedVector2Array([Vector2(0.15, 0),
			Vector2(0.148, 0.09), Vector2(0.135, 0.13), Vector2(0.1, 0.148), Vector2(0.0, 0.152)]),
			Color("fd9cbc"), 20, nose)
	for side: float in [-1.0, 1.0]:
		kit.ball(Kit.MATTE_FLAT, Vector3(side * 0.052, mid - 0.09, -radii.z - 0.093), Vector3(0.027, 0.042, 0.012),
				Color("8a2d4c"), 10, 7)
		# Rosy cheeks.
		var cheek: float = side * 0.72
		kit.ball(Kit.GLOSS_FLAT, (surface.call(cheek, mid - 0.09) as Vector3) * Vector3(0.975, 1, 0.975),
				Vector3(0.075, 0.05, 0.022), deep, 12, 7, Basis(Vector3.UP, -cheek))
	# Smirk.
	kit.tube(Kit.MATTE_FLAT, Kit.curve((surface.call(-0.2, mid - 0.27) as Vector3) * Vector3(1.01, 1, 1.01),
			(surface.call(0.02, mid - 0.33) as Vector3) * Vector3(1.04, 1, 1.04),
			(surface.call(0.24, mid - 0.24) as Vector3) * Vector3(1.01, 1, 1.01), 8), 0.012, 0.012, Color("8a2d4c"), 6)
	# Belly band in the player's colour with a gold buckle, and the coin slot.
	kit.ring(Kit.GLOSS_FLAT, Vector3(0, mid - 0.31, 0), 0.35, 0.03, color, Basis(Vector3.RIGHT, PI * 0.5), 28, 6)
	kit.box(Kit.METAL, Vector3(0, mid - 0.31, -0.378), Vector3(0.12, 0.085, 0.035), 0.015, GOLD, Basis.IDENTITY, 2)
	kit.box(Kit.MATTE, Vector3(0, mid + radii.y - 0.01, 0.03), Vector3(0.3, 0.05, 0.09), 0.02, Color("3a1426"))
	# Scarf collar in the player's colour, holding the cape.
	var collar_y: float = mid + 0.3
	kit.ring(Kit.GLOSS, Vector3(0, collar_y, 0.02), 0.362, 0.034, color,
			Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, PI * 0.5), 18, 7, PI + 0.4)
	for side: float in [-1.0, 1.0]:
		kit.ball(Kit.METAL, Vector3(side * 0.358, collar_y, -0.055), Vector3.ONE * 0.048, GOLD, 10, 7)
	kit.commit(rig.body)

	var coin: Node3D = _pivot(rig.body, Vector3(0, mid + radii.y + 0.1, 0.03))
	coin.set_meta(&"rest", coin.position.y)
	var money: Kit = Kit.new()
	money.slab(Kit.METAL, Vector3.ZERO, Kit.disc(0.125, 24), 0.045, GOLD)
	for face: float in [-1.0, 1.0]:
		money.ring(Kit.METAL_FLAT, Vector3(0, 0, face * 0.024), 0.09, 0.012, Color("ffe08a"), Basis.IDENTITY, 24, 5)
		money.slab(Kit.METAL_FLAT, Vector3(0, 0, face * 0.026), Kit.star(5, 0.058, 0.027), 0.012, Color("fff0b0"))
	money.commit(coin)
	rig.parts["coin"] = coin

	var ears: Array = []
	for side: float in [-1.0, 1.0]:
		var ear: Node3D = _pivot(rig.body, Vector3(side * 0.29, mid + 0.34, 0.02))
		var flap: Kit = Kit.new()
		var lean: Basis = Basis(Vector3.BACK, -side * 0.55)
		var shape: PackedVector2Array = PackedVector2Array([Vector2(0.11, 0), Vector2(0.135, 0.07),
				Vector2(0.105, 0.16), Vector2(0.055, 0.235), Vector2(0.022, 0.268), Vector2(0.0, 0.275)])
		flap.lathe(Kit.GLOSS, Vector3.ZERO, shape, pink, 16, lean * Basis.from_scale(Vector3(1, 1, 0.5)))
		flap.lathe(Kit.GLOSS_FLAT, lean * Vector3(0, 0.035, -0.04), shape, deep, 12,
				lean * Basis.from_scale(Vector3(0.62, 0.7, 0.3)))
		flap.commit(ear)
		ears.append(ear)
	rig.parts["ears"] = ears

	var tail: Node3D = _pivot(rig.body, Vector3(0, mid - 0.27, radii.z * 0.82))
	var curl: Kit = Kit.new()
	var path: PackedVector3Array = PackedVector3Array()
	for i: int in 29:
		var turn: float = TAU * 1.7 * i / 28.0
		var wide: float = 0.075 * minf(i / 6.0, 1.0)
		path.append(Vector3(sin(turn) * wide, (1.0 - cos(turn)) * wide + i * 0.001, 0.04 + i * 0.0045))
	curl.tube(Kit.GLOSS, path, 0.034, 0.018, deep, 8)
	curl.commit(tail)
	rig.parts["tail"] = tail

	# Cape: hangs from the collar, streams out behind when running.
	var cape: Node3D = _pivot(rig.body, Vector3(0, collar_y, 0.33))
	var cloth: Kit = Kit.new()
	var drape: Callable = func(u: float, v: float) -> Vector3:
		var t: float = u * 2.0 - 1.0
		var wide: float = 0.27 + v * 0.25
		var wrap: float = -t * t * (0.19 - v * 0.08)
		return Vector3(t * wide, -v * 0.53 + absf(t) * 0.02,
				0.02 + sin(minf(v * 2.6, 1.0) * PI * 0.5) * 0.17 + wrap + sin(t * 11.0) * 0.022 * v)
	cloth.sheet(Kit.CLOTH, drape, 20, 14, color, Vector3.BACK,
			func(_u: float, v: float) -> float: return v * v)
	cloth.sheet(Kit.METAL_FLAT, func(u: float, v: float) -> Vector3:
		return (drape.call(u, 0.94 + v * 0.06) as Vector3) + Vector3(0, 0, 0.006),
			20, 1, GOLD, Vector3.BACK, func(_u: float, _v: float) -> float: return 0.9)
	rig.parts["cape_mesh"] = cloth.commit(cape)
	var crest: Kit = Kit.new()
	_badge(crest, (drape.call(0.5, 0.42) as Vector3) + Vector3(0, 0, 0.035), Basis.IDENTITY, color.darkened(0.2), 0.115)
	crest.commit(cape)
	rig.parts["cape"] = cape


# --- Vaultie -----------------------------------------------------------------

static func _vaultie(rig: Rig, color: Color) -> void:
	var steel: Color = Color("7d98c8")
	var trim: Color = Color("48608f")
	var mid: float = 0.93
	var size: Vector3 = Vector3(0.82, 0.92, 0.64)
	var front: float = -size.z * 0.5
	rig.setup(0.47)
	rig.head_y = 1.5
	rig.lid_open = 0.3
	_legs(rig, 0.47, 0.22, trim, color)
	_arms(rig, Vector3(size.x * 0.5 - 0.01, mid + 0.02, 0.0), trim, 0.3)
	var kit: Kit = Kit.new()
	kit.box(Kit.GLOSS, Vector3(0, mid, 0), size, 0.09, steel)
	for end: float in [-1.0, 1.0]:
		kit.box(Kit.GLOSS, Vector3(0, mid + end * (size.y * 0.5 - 0.025), 0), Vector3(0.88, 0.085, 0.7), 0.038, trim)
	var eye_y: float = mid + 0.23
	# The mask: flat on the front, the strap wrapping the box.
	kit.box(Kit.MATTE_FLAT, Vector3(0, eye_y, 0), Vector3(size.x + 0.012, 0.085, size.z + 0.012), 0.012, Kit.INK)
	var surface: Callable = func(angle: float, y: float) -> Vector3: return Vector3(angle * 0.5, y, front - 0.006)
	var outward: Callable = func(_angle: float) -> Vector3: return Vector3.FORWARD
	_mask(rig, kit, surface, outward, eye_y, 0.11, 0.66, 0.3, 0.105, Color("2f6fb0"), steel.darkened(0.08), 0.2)
	_knot(kit, Vector3(size.x * 0.39, eye_y, size.z * 0.5 + 0.035))
	# Door with its gold line, hinges and rivets.
	var door_y: float = mid - 0.17
	kit.box(Kit.GLOSS, Vector3(0, door_y, front - 0.012), Vector3(0.64, 0.44, 0.05), 0.022, Color("6d88ba"))
	for edge: float in [-1.0, 1.0]:
		kit.box(Kit.METAL_FLAT, Vector3(0, door_y + edge * 0.19, front - 0.04), Vector3(0.56, 0.01, 0.006), 0.003, GOLD, Basis.IDENTITY, 1)
		kit.box(Kit.METAL_FLAT, Vector3(edge * 0.28, door_y, front - 0.04), Vector3(0.01, 0.39, 0.006), 0.003, GOLD, Basis.IDENTITY, 1)
		kit.tube(Kit.METAL, PackedVector3Array([Vector3(-0.335, door_y + edge * 0.13 - 0.045, front - 0.03),
				Vector3(-0.335, door_y + edge * 0.13 + 0.045, front - 0.03)]), 0.028, 0.028, CHROME, 8)
	for i: int in 7:
		for edge: float in [-1.0, 1.0]:
			kit.ball(Kit.METAL_FLAT, Vector3(-0.33 + i * 0.11, mid + edge * 0.365, front - 0.002),
					Vector3.ONE * 0.017, CHROME, 6, 3)
	for i: int in 4:
		for edge: float in [-1.0, 1.0]:
			kit.ball(Kit.METAL_FLAT, Vector3(edge * 0.362, mid - 0.27 + i * 0.13, front - 0.002),
					Vector3.ONE * 0.017, CHROME, 6, 3)
	# Carry handle, side plates.
	kit.ring(Kit.METAL, Vector3(0, mid + size.y * 0.5, 0.02), 0.14, 0.03, CHROME, Basis.IDENTITY, 18, 8, PI)
	for side: float in [-1.0, 1.0]:
		kit.box(Kit.GLOSS_FLAT, Vector3(side * (size.x * 0.5 + 0.004), mid - 0.14, 0), Vector3(0.012, 0.36, 0.4), 0.005, trim, Basis.IDENTITY, 1)
	# Player colour: a belt and a badge on the back.
	kit.box(Kit.GLOSS, Vector3(0, mid - 0.375, 0), Vector3(size.x + 0.02, 0.085, size.z + 0.02), 0.03, color)
	kit.box(Kit.GLOSS, Vector3(0, mid - 0.04, size.z * 0.5 + 0.008), Vector3(0.6, 0.5, 0.04), 0.018, trim)
	_badge(kit, Vector3(0, mid - 0.04, size.z * 0.5 + 0.04), Basis.IDENTITY, color, 0.19)
	kit.commit(rig.body)

	var dial: Node3D = _pivot(rig.body, Vector3(-0.07, door_y + 0.0, front - 0.055))
	var turner: Kit = Kit.new()
	var face: Basis = Basis(Vector3.RIGHT, -PI * 0.5)
	turner.lathe(Kit.METAL, Vector3.ZERO, PackedVector2Array([Vector2(0.155, -0.02), Vector2(0.158, 0.025),
			Vector2(0.14, 0.038), Vector2(0.12, 0.04), Vector2(0.0, 0.04)]), CHROME, 28, face)
	turner.slab(Kit.MATTE_FLAT, Vector3(0, 0, -0.04), Kit.disc(0.122, 28), 0.006, WHITE)
	for i: int in 16:
		var angle: float = TAU * i / 16.0
		var long: float = 0.034 if i % 4 == 0 else 0.018
		turner.box(Kit.MATTE_FLAT, Vector3(cos(angle), sin(angle), 0) * (0.112 - long * 0.5) + Vector3(0, 0, -0.045),
				Vector3(long, 0.009, 0.004), 0.002, Kit.INK, Basis(Vector3.BACK, angle), 1)
	turner.lathe(Kit.METAL, Vector3(0, 0, -0.04), PackedVector2Array([Vector2(0.054, 0), Vector2(0.048, 0.05),
			Vector2(0.03, 0.062), Vector2(0.0, 0.064)]), GOLD, 16, face)
	turner.commit(dial)
	rig.parts["dial"] = dial
	var marker: Kit = Kit.new()
	marker.slab(Kit.GLOSS_FLAT, Vector3(-0.07, door_y + 0.185, front - 0.042), PackedVector2Array([
			Vector2(-0.028, 0.028), Vector2(0.028, 0.028), Vector2(0, -0.025)]), 0.015, Tokens.ALARM_RED)
	marker.commit(rig.body)

	var wheel: Node3D = _pivot(rig.body, Vector3(0.18, door_y - 0.07, front - 0.075))
	var spokes: Kit = Kit.new()
	spokes.ball(Kit.METAL, Vector3.ZERO, Vector3(0.042, 0.042, 0.042), GOLD, 12, 8)
	for i: int in 3:
		var angle: float = TAU * i / 3.0 + 0.5
		var tip: Vector3 = Vector3(cos(angle), sin(angle), 0) * 0.125
		spokes.tube(Kit.METAL, PackedVector3Array([Vector3.ZERO, tip]), 0.018, 0.018, GOLD, 7, false)
		spokes.ball(Kit.METAL, tip, Vector3.ONE * 0.034, GOLD, 10, 7)
	spokes.commit(wheel)
	rig.parts["wheel"] = wheel

	var flag: Node3D = _pivot(rig.body, Vector3(0.27, mid + size.y * 0.5, 0.16))
	var pole: Kit = Kit.new()
	pole.tube(Kit.METAL, PackedVector3Array([Vector3.ZERO, Vector3(0, 0.48, 0)]), 0.017, 0.014, CHROME, 7)
	pole.ball(Kit.METAL, Vector3(0, 0.5, 0), Vector3.ONE * 0.033, GOLD, 10, 7)
	pole.commit(flag)
	var cloth: Kit = Kit.new()
	cloth.sheet(Kit.CLOTH, func(u: float, v: float) -> Vector3:
		return Vector3(0.015 + u * 0.34 * 0.4, 0.46 - v * 0.21 * (1.0 - u) - u * 0.105, u * 0.34),
			8, 4, color, Vector3.RIGHT, func(u: float, _v: float) -> float: return u)
	rig.parts["flag_mesh"] = cloth.commit(flag)
	rig.parts["flag"] = flag


# --- Sackett -----------------------------------------------------------------

const SACK: Array[Vector2] = [Vector2(0.0, 0.385), Vector2(0.27, 0.4), Vector2(0.43, 0.48),
		Vector2(0.485, 0.62), Vector2(0.46, 0.78), Vector2(0.39, 0.93), Vector2(0.29, 1.07),
		Vector2(0.19, 1.19), Vector2(0.125, 1.28), Vector2(0.12, 1.32)]


static func _sack_radius(y: float) -> float:
	for i: int in range(1, SACK.size() - 1):
		if y <= SACK[i + 1].y:
			var t: float = clampf((y - SACK[i].y) / (SACK[i + 1].y - SACK[i].y), 0.0, 1.0)
			return cubic_interpolate(SACK[i].x, SACK[i + 1].x, SACK[i - 1].x, SACK[mini(i + 2, SACK.size() - 1)].x, t)
	return SACK[-1].x


static func _sackett(rig: Rig, color: Color) -> void:
	var burlap: Color = Color("c58c42")
	var limb: Color = Color("a06f30")
	rig.setup(0.47)
	rig.head_y = 1.55
	rig.lid_open = 0.22
	_legs(rig, 0.47, 0.19, limb, color)
	_arms(rig, Vector3(0.4, 0.82, 0.0), limb)
	var surface: Callable = func(angle: float, y: float) -> Vector3:
		var r: float = _sack_radius(y)
		return Vector3(r * sin(angle), y, -r * cos(angle))
	var outward: Callable = func(angle: float) -> Vector3: return Vector3(sin(angle), 0, -cos(angle))
	var kit: Kit = Kit.new()
	var profile: PackedVector2Array = PackedVector2Array([SACK[0], Vector2(0.16, 0.388)])
	for i: int in 19:
		var y: float = lerpf(0.4, 1.32, i / 18.0)
		profile.append(Vector2(_sack_radius(y), y))
	kit.lathe(Kit.WEAVE, Vector3.ZERO, profile, burlap, 30)
	_mask(rig, kit, surface, outward, 0.92, 0.105, 1.2, 0.33, 0.092, Color("2f8a4c"), burlap.lightened(0.08), 0.1)
	_strap(kit, surface, outward, 0.92, 0.1)
	# A dollar sign painted on the belly.
	var mark: PackedVector3Array = PackedVector3Array()
	for i: int in 25:
		var t: float = i / 24.0
		var bend: float = PI * 0.3 + t * PI * 1.4 if t <= 0.5 else PI * 0.5 - (t - 0.5) * 2.0 * PI * 1.2
		var centre: float = 0.667 if t <= 0.5 else 0.553
		var y: float = centre + sin(bend) * 0.057
		var across: float = -cos(bend) * 0.078
		var r: float = _sack_radius(y) + 0.008
		mark.append(Vector3(r * sin(across / r), y, -r * cos(across / r)))
	kit.tube(Kit.MATTE_FLAT, mark, 0.022, 0.022, Kit.INK, 7)
	var stem: PackedVector3Array = PackedVector3Array()
	for i: int in 9:
		var y: float = lerpf(0.46, 0.76, i / 8.0)
		stem.append(Vector3(0, y, -_sack_radius(y) - 0.012))
	kit.tube(Kit.MATTE_FLAT, stem, 0.016, 0.016, Kit.INK, 6)
	# A sewn patch on one side and the player's badge on the back.
	var patch: Callable = func(u: float, v: float) -> Vector3:
		var y: float = 0.66 - v * 0.15
		var angle: float = 1.05 + u * 0.36
		return (surface.call(angle, y) as Vector3) + (outward.call(angle) as Vector3) * 0.008
	kit.sheet(Kit.CLOTH, patch, 4, 4, Color("7a5a94"), Vector3.ZERO)
	for i: int in 4:
		for v: float in [0.08, 0.92]:
			kit.ball(Kit.MATTE_FLAT, (patch.call(0.12 + i * 0.25, v) as Vector3) * Vector3(1.012, 1, 1.012),
					Vector3.ONE * 0.012, WHITE, 6, 4)
	_badge(kit, Vector3(0, 0.6, _sack_radius(0.6) + 0.004), Basis.IDENTITY, color, 0.17)
	# Tie in the player's colour, with a bow and tasselled ends.
	kit.ring(Kit.GLOSS, Vector3(0, 1.27, 0), 0.15, 0.047, color, Basis(Vector3.RIGHT, PI * 0.5), 28, 8)
	for side: float in [-1.0, 1.0]:
		kit.ring(Kit.GLOSS, Vector3(side * 0.085, 1.285, -0.18), 0.062, 0.026, color,
				Basis(Vector3.UP, -side * 0.35) * Basis.from_scale(Vector3(1.25, 0.75, 1)), 16, 7)
		var end: PackedVector3Array = Kit.curve(Vector3(side * 0.03, 1.26, -0.18), Vector3(side * 0.11, 1.23, -0.25),
				Vector3(side * 0.13, 1.14, -_sack_radius(1.14) - 0.055), 6)
		kit.tube(Kit.GLOSS, end, 0.028, 0.024, color, 8)
		kit.ball(Kit.GLOSS, end[-1], Vector3(0.036, 0.048, 0.036), color, 10, 7)
	kit.ball(Kit.GLOSS, Vector3(0, 1.275, -0.19), Vector3(0.048, 0.044, 0.04), color, 10, 7)
	kit.commit(rig.body)

	var top: Node3D = _pivot(rig.body, Vector3(0, 1.3, 0))
	var frill: Kit = Kit.new()
	frill.lathe(Kit.WEAVE, Vector3.ZERO, PackedVector2Array([Vector2(0.11, -0.02), Vector2(0.13, 0.06),
			Vector2(0.19, 0.14), Vector2(0.245, 0.2), Vector2(0.235, 0.22), Vector2(0.19, 0.19),
			Vector2(0.1, 0.11), Vector2(0.0, 0.08)]), burlap, 44, Basis.IDENTITY, 11, 0.16)
	for i: int in 4:
		var lean: float = (i - 1.5) * 0.28
		_bill(frill, Vector3(lean * 0.3, 0.24 + 0.02 * (i % 2), 0.02 * (i % 3) - 0.02),
				Basis(Vector3.BACK, -lean) * Basis(Vector3.UP, (i - 1.5) * 0.35))
	frill.commit(top)
	rig.parts["top"] = top


# --- Ching -------------------------------------------------------------------

static func _ching(rig: Rig, color: Color) -> void:
	var red: Color = Color("d62a24")
	var dark: Color = Color("9c1d1d")
	rig.setup(0.45)
	rig.head_y = 1.6
	rig.lid_open = 0.25
	_legs(rig, 0.45, 0.24, dark, color)
	_arms(rig, Vector3(0.42, 0.72, 0.02), dark, 0.27)
	var kit: Kit = Kit.new()
	# Base with its drawer opening and gold trim.
	kit.box(Kit.GLOSS, Vector3(0, 0.6, 0.02), Vector3(0.84, 0.36, 0.62), 0.07, red)
	for y: float in [0.45, 0.755]:
		kit.box(Kit.METAL, Vector3(0, y, 0.02), Vector3(0.87, 0.035, 0.65), 0.016, GOLD)
	kit.box(Kit.MATTE_FLAT, Vector3(0, 0.6, -0.291), Vector3(0.7, 0.2, 0.012), 0.005, Color("4a0f14"))
	# Belt in the player's colour round the back and sides, with the badge behind.
	kit.box(Kit.GLOSS, Vector3(0, 0.68, 0.09), Vector3(0.875, 0.085, 0.5), 0.028, color)
	_badge(kit, Vector3(0, 0.6, 0.345), Basis.IDENTITY, color, 0.135)
	# Sloped key deck.
	var slope: Basis = Basis(Vector3.RIGHT, -0.36)
	var deck: Vector3 = Vector3(0, 0.83, -0.12)
	kit.box(Kit.GLOSS, deck, Vector3(0.78, 0.12, 0.36), 0.04, dark, slope)
	# The tower with the amount window, and the head with its screen.
	kit.box(Kit.GLOSS, Vector3(0, 1.01, 0.13), Vector3(0.6, 0.42, 0.32), 0.06, red)
	kit.box(Kit.METAL, Vector3(0, 1.055, -0.035), Vector3(0.44, 0.19, 0.02), 0.008, GOLD)
	kit.box(Kit.GLOSS_FLAT, Vector3(0, 1.055, -0.045), Vector3(0.39, 0.14, 0.012), 0.005, Color("fff3d6"))
	for side: float in [-1.0, 1.0]:
		kit.box(Kit.METAL_FLAT, Vector3(side * 0.305, 1.01, 0.13), Vector3(0.012, 0.26, 0.2), 0.005, GOLD, Basis.IDENTITY, 1)
	kit.box(Kit.GLOSS, Vector3(0, 1.38, 0.08), Vector3(0.7, 0.34, 0.34), 0.085, red)
	kit.box(Kit.METAL, Vector3(0, 1.38, -0.088), Vector3(0.6, 0.27, 0.024), 0.01, GOLD)
	kit.box(Kit.GLOSS_FLAT, Vector3(0, 1.38, -0.098), Vector3(0.545, 0.22, 0.016), 0.007, Color("cfe8ea"))
	var surface: Callable = func(angle: float, y: float) -> Vector3: return Vector3(angle * 0.5, y, -0.108)
	var outward: Callable = func(_angle: float) -> Vector3: return Vector3.FORWARD
	_mask(rig, kit, surface, outward, 1.375, 0.074, 0.52, 0.24, 0.09, Color("2a86c4"), red, 0.2)
	# Back panels, so the side players chase is dressed too.
	for panel: Array in [[1.38, 0.254, Vector2(0.46, 0.2)], [1.05, 0.292, Vector2(0.4, 0.22)]]:
		var size: Vector2 = panel[2]
		var y: float = panel[0]
		var z: float = panel[1]
		kit.box(Kit.METAL, Vector3(0, y, z), Vector3(size.x, size.y, 0.02), 0.008, GOLD, Basis.IDENTITY, 1)
		kit.box(Kit.GLOSS_FLAT, Vector3(0, y, z + 0.008), Vector3(size.x - 0.05, size.y - 0.05, 0.012), 0.005, dark, Basis.IDENTITY, 1)
		for slot: int in 4:
			kit.box(Kit.METAL_FLAT, Vector3(-0.09 + slot * 0.06, y, z + 0.016),
					Vector3(0.022, size.y - 0.1, 0.006), 0.003, GOLD, Basis.IDENTITY, 1)
	# Crest.
	var crest: PackedVector2Array = PackedVector2Array([Vector2(-0.26, 0)])
	for i: int in 13:
		var t: float = i / 12.0
		crest.append(Vector2(lerpf(-0.22, 0.22, t), 0.075 + sin(t * PI) * 0.075))
	crest.append(Vector2(0.26, 0))
	kit.slab(Kit.METAL, Vector3(0, 1.54, 0.0), crest, 0.05, GOLD)
	kit.ball(Kit.METAL, Vector3(0, 1.715, 0.0), Vector3.ONE * 0.042, GOLD, 12, 8)
	kit.commit(rig.body)
	_label(rig.body, "CHING", Vector3(0, 1.6, -0.033), 0.0011, Color("7a1414"))
	_label(rig.body, "$ 1.00", Vector3(0, 1.055, -0.054), 0.0012, Kit.INK)

	var keys: Node3D = _pivot(rig.body, Vector3.ZERO)
	var caps: Kit = Kit.new()
	for row: int in 3:
		for column: int in 5:
			var at: Vector3 = deck + slope * Vector3(-0.28 + column * 0.14 + (row - 1) * 0.012, 0.09 + row * 0.006,
					-0.11 + row * 0.11)
			var cap: Color = color.lightened(0.15) if row == 0 and column == 4 else Color("fff8e8")
			caps.lathe(Kit.METAL_FLAT, at, PackedVector2Array([Vector2(0.056, -0.012), Vector2(0.052, 0.002)]),
					GOLD, 9, slope)
			caps.tube(Kit.METAL_FLAT, PackedVector3Array([at - slope.y * 0.05, at]), 0.012, 0.012, CHROME, 4, false)
			caps.lathe(Kit.GLOSS, at, PackedVector2Array([Vector2(0.038, -0.006), Vector2(0.042, 0.014),
					Vector2(0.03, 0.024), Vector2(0.0, 0.026)]), cap, 9, slope)
	caps.commit(keys)
	rig.parts["keys"] = keys

	var drawer: Node3D = _pivot(rig.body, Vector3(0, 0.6, -0.3))
	drawer.set_meta(&"rest", drawer.position.z)
	var tray: Kit = Kit.new()
	tray.box(Kit.GLOSS, Vector3(0, 0, -0.012), Vector3(0.66, 0.175, 0.05), 0.022, red)
	tray.box(Kit.MATTE_FLAT, Vector3(0, -0.05, 0.13), Vector3(0.6, 0.04, 0.24), 0.01, Color("6b1a1c"))
	for i: int in 5:
		tray.slab(Kit.METAL, Vector3(-0.2 + i * 0.1, -0.015 + 0.012 * (i % 2), 0.06 + 0.04 * (i % 3)),
				Kit.disc(0.045, 9), 0.016, GOLD, Basis(Vector3.RIGHT, -1.35))
	tray.ring(Kit.METAL, Vector3(0, 0.012, -0.045), 0.085, 0.017, GOLD, Basis(Vector3.BACK, PI), 14, 7, PI)
	tray.ball(Kit.MATTE_FLAT, Vector3(0.25, 0.0, -0.037), Vector3(0.018, 0.024, 0.008), Kit.INK, 8, 5)
	tray.commit(drawer)
	rig.parts["drawer"] = drawer

	var crank: Node3D = _pivot(rig.body, Vector3(0.33, 1.05, 0.14))
	var handle: Kit = Kit.new()
	handle.tube(Kit.METAL, PackedVector3Array([Vector3(-0.03, 0, 0), Vector3(0.07, 0, 0)]), 0.045, 0.045, GOLD, 9)
	handle.tube(Kit.METAL, PackedVector3Array([Vector3(0.075, 0, 0), Vector3(0.075, -0.16, 0.05)]), 0.022, 0.022, GOLD, 7)
	handle.tube(Kit.GLOSS, PackedVector3Array([Vector3(0.07, -0.16, 0.05), Vector3(0.17, -0.16, 0.05)]),
			0.034, 0.034, Color("6b4024"), 9)
	handle.commit(crank)
	rig.parts["crank"] = crank

	var receipt: Node3D = _pivot(rig.body, Vector3(-0.305, 1.13, 0.14))
	var paper: Kit = Kit.new()
	var roll: Callable = func(u: float, v: float) -> Vector3:
		var turn: float = v * 4.2
		var r: float = 0.13 * (1.0 - v * 0.45)
		return Vector3(-sin(turn) * r - v * 0.13, cos(turn) * r - r - v * 0.2, (u - 0.5) * 0.14)
	paper.sheet(Kit.CLOTH, roll, 2, 16, WHITE, Vector3.LEFT)
	for i: int in 6:
		paper.tube(Kit.MATTE_FLAT, PackedVector3Array([(roll.call(0.2, 0.08 + i * 0.07) as Vector3) + Vector3(-0.004, 0.002, 0),
				(roll.call(0.55 + 0.08 * (i % 3), 0.08 + i * 0.07) as Vector3) + Vector3(-0.004, 0.002, 0)]),
				0.005, 0.005, Color("8a8a9c"), 4, false)
	paper.commit(receipt)
	rig.parts["receipt"] = receipt


static func _label(parent: Node3D, text: String, at: Vector3, pixel: float, color: Color) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.position = at
	label.rotation.y = PI
	label.double_sided = false
	label.visibility_range_end = 25.0
	parent.add_child(label)
