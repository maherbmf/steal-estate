# Short code-made bursts for game events: coins, dirt, dust, stars, rings, light beams and splashes. Each one frees itself. Cosmetic only; no textures.
class_name Vfx
extends RefCounted

const Kit := preload("res://scripts/art/character_kit.gd")

## Event name (scripts/systems) to the bursts it is made of. "name_done" style events are here too.
const EVENTS: Dictionary = {
	"coins": [&"coins"], "coins_big": [&"coins", &"coins", &"stars"],
	"uproot_start": [&"dirt_small"], "uprooted": [&"dirt", &"impact"], "picked_up": [&"dust"],
	"settled": [&"dust", &"coins", &"stars"], "put_down": [&"dust"], "hopped": [&"dust", &"sparkle"],
	"house_dropped": [&"dust", &"dirt_small"], "thrown": [&"dust"], "house_landed": [&"dirt", &"dust"],
	"house_splash": [&"splash"], "fake_burst": [&"confetti", &"puff", &"stars"],
	"set_complete": [&"beam", &"confetti", &"stars", &"rings"], "set_broken": [&"dust_red"],
	"tackle_start": [&"dust"], "tackle_hit": [&"impact", &"stars"], "tackle_miss": [&"dust"],
	"knocked_down": [&"dust", &"impact"], "hit": [&"spark_hit"], "mailbox_open": [&"notes_small", &"sparkle"],
	"card_hook": [&"dust"], "card_skates": [&"sparkle", &"rings"], "card_glue": [&"glue"],
	"card_fake_house": [&"sparkle", &"dust"], "card_smoke": [&"puff"], "card_shutters": [&"rings"],
	"card_nope": [&"rings", &"sparkle"], "card_deal_breaker": [&"confetti"], "nope_bounce": [&"impact", &"rings", &"stars"],
	"hooked": [&"impact"], "stuck": [&"glue"], "tower_warning": [&"rings"], "tower_landed": [&"dirt", &"dust", &"rings"],
	"gift": [&"beam", &"confetti"], "bell": [&"rings", &"sparkle"],
}

## Events that jolt the camera, by strength.
const SHAKES: Dictionary = {"tackle_hit": 0.6, "knocked_down": 0.8, "uprooted": 0.6, "house_landed": 0.6,
		"tower_landed": 1.0, "fake_burst": 0.8, "settled": 0.35}

## Events bright enough to light up the street for a moment: colour and reach in metres.
const FLASHES: Dictionary = {"set_complete": [Color("ffc46a"), 11.0], "fake_burst": [Color("fff0d8"), 10.0],
		"nope_bounce": [Color("ffb84a"), 8.0], "card_deal_breaker": [Color("ffd08a"), 9.0], "tower_landed": [Color("ffb070"), 16.0]}

static var _meshes: Dictionary = {}
static var _smoke: ShaderMaterial


static func play(parent: Node3D, event: String, at: Vector3, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	if not EVENTS.has(event):
		return
	var names: Array = EVENTS[event]
	var root: Node3D = Node3D.new()
	root.name = "Vfx"
	root.top_level = true
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(root)
	root.global_position = at
	if SHAKES.has(event):
		CameraRig.kick(SHAKES[event], at)
	if FLASHES.has(event):
		var flash: OmniLight3D = OmniLight3D.new()
		flash.light_color = FLASHES[event][0]
		flash.omni_range = FLASHES[event][1]
		flash.light_energy = 5.0 * Settings.flash_amount()
		flash.light_specular = 0.1
		flash.position.y = 2.0
		root.add_child(flash)
		root.create_tween().tween_property(flash, ^"light_energy", 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	for burst: StringName in names:
		_burst(root, burst, color)
	var life: Tween = root.create_tween()
	life.tween_interval(2.6)
	life.tween_callback(root.queue_free)


static func _burst(root: Node3D, burst: StringName, color: Color) -> void:
	match burst:
		&"coins":
			_spray(root, _mesh(&"coin"), 18, 0.9, 1.0, Vector2(2.5, 4.5), 40.0, -11.0, [Color("ffd04a")], 0.9)
		&"notes":
			_spray(root, _mesh(&"note"), 22, 1.6, 0.9, Vector2(2.0, 4.2), 45.0, -4.0, [Color("a6e29c")], 1.1, 2.2)
		&"notes_small":
			_spray(root, _mesh(&"note"), 7, 1.2, 0.9, Vector2(1.5, 3.0), 55.0, -4.0, [Color("a6e29c")], 0.8, 2.2)
		&"confetti":
			_spray(root, _mesh(&"flake"), 60, 2.0, 1.8, Vector2(3.0, 6.0), 40.0, -5.0,
					[color, Tokens.LOOT_GOLD, Tokens.CASH_MINT, Tokens.PINK, Tokens.PAPER], 1.0, 2.0)
		&"dust":
			_spray(root, _mesh(&"puff"), 14, 0.7, 0.15, Vector2(1.0, 2.6), 88.0, 0.6, [Color("a99a94", 0.5)], 1.0, 2.5)
		&"dirt":
			_spray(root, _mesh(&"puff"), 26, 0.9, 0.2, Vector2(3.0, 6.0), 60.0, -13.0, [Color("5b463a", 0.9), Color("463631", 0.9)], 1.0)
			_spray(root, _mesh(&"puff"), 12, 0.8, 0.15, Vector2(1.5, 3.0), 88.0, 0.6, [Color("a99a94", 0.5)], 1.4, 2.5)
		&"dirt_small":
			_spray(root, _mesh(&"puff"), 9, 0.6, 0.1, Vector2(1.5, 3.2), 70.0, -11.0, [Color("5b463a", 0.9)], 0.7)
		&"spark_hit":
			_spray(root, _mesh(&"star"), 5, 0.35, 1.1, Vector2(2.0, 4.0), 90.0, -4.0, [Color.WHITE, Color("ffe25a")], 0.8)
		&"dust_red":
			_spray(root, _mesh(&"puff"), 12, 0.8, 0.6, Vector2(0.8, 2.2), 80.0, 0.4, [Color("c86a5c", 0.7)], 0.9, 2.5)
		&"puff":
			_spray(root, _mesh(&"puff"), 30, 1.1, 0.6, Vector2(2.0, 4.5), 90.0, 0.3, [Color("b9b2c4", 0.8)], 2.4, 3.0)
		&"stars":
			_spray(root, _mesh(&"star"), 12, 0.9, 1.3, Vector2(2.0, 3.6), 70.0, -6.0,
					[Color("ffe25a"), Color.WHITE], 1.0)
		&"sparkle":
			_spray(root, _mesh(&"star"), 9, 0.7, 1.0, Vector2(0.8, 1.8), 90.0, 0.8, [color.lightened(0.35)], 0.6)
		&"glue":
			_spray(root, _mesh(&"drop"), 20, 0.7, 0.1, Vector2(2.0, 3.6), 65.0, -12.0, [Color("6fa544")], 1.0)
		&"splash":
			_spray(root, _mesh(&"drop"), 44, 0.9, 0.0, Vector2(3.0, 6.0), 35.0, -13.0,
					[Color("bfe6ff"), Color.WHITE, Color("6fbcea")], 1.1)
			_ring(root, Color("cdeeff"), 0.05, 2.4, 0.7, 0.0)
		&"rings":
			for i: int in 3:
				_ring(root, color.lightened(0.15), 0.1, 2.2, 0.8, i * 0.18)
		&"alarm":
			for i: int in 3:
				_ring(root, Tokens.ALARM_RED, 0.3, 4.0, 0.9, i * 0.28)
			_spray(root, _mesh(&"star"), 8, 0.6, 1.8, Vector2(2.0, 3.0), 90.0, -3.0, [Tokens.ALARM_RED], 0.8)
		&"impact":
			_ring(root, Color.WHITE, 0.15, 1.6, 0.28, 0.0, 0.8)
			_spray(root, _mesh(&"star"), 7, 0.45, 1.0, Vector2(4.0, 6.0), 90.0, -4.0, [Color.WHITE, Color("ffe25a")], 1.2)
		&"beam":
			_beam(root, color)
			_ring(root, color.lightened(0.2), 0.2, 2.6, 0.8, 0.0)


static func _spray(root: Node3D, mesh: Mesh, amount: int, life: float, height: float, speed: Vector2,
		spread: float, gravity: float, colors: Array, size: float, damping: float = 0.0) -> void:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.position.y = height
	particles.direction = Vector3.UP
	particles.spread = spread
	particles.initial_velocity_min = speed.x
	particles.initial_velocity_max = speed.y
	particles.gravity = Vector3(0, gravity, 0)
	particles.damping_min = damping * 0.6
	particles.damping_max = damping
	particles.particle_flag_rotate_y = false
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.angular_velocity_min = -420.0
	particles.angular_velocity_max = 420.0
	particles.particle_flag_disable_z = false
	particles.particle_flag_align_y = false
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size * 1.2
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0, 0.6))
	shrink.add_point(Vector2(0.15, 1.0))
	shrink.add_point(Vector2(0.7, 0.9))
	shrink.add_point(Vector2(1, 0.0))
	particles.scale_amount_curve = shrink
	var picks: Gradient = Gradient.new()
	picks.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets: PackedFloat32Array = PackedFloat32Array()
	var list: PackedColorArray = PackedColorArray()
	for i: int in colors.size():
		offsets.append(float(i) / colors.size())
		list.append(colors[i])
	picks.offsets = offsets
	picks.colors = list
	particles.color_initial_ramp = picks
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(particles)
	particles.emitting = true


## A flat ring that grows and fades on the ground.
static func _ring(root: Node3D, color: Color, from: float, to: float, life: float, wait: float,
		height: float = 0.08) -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.955
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 6
	var material: StandardMaterial3D = _glow(color)
	torus.material = material
	instance.mesh = torus
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position.y = height
	instance.scale = Vector3(from, from * 0.4, from)
	instance.visible = false
	root.add_child(instance)
	var tween: Tween = instance.create_tween()
	tween.tween_interval(wait)
	tween.tween_callback(instance.show)
	tween.tween_property(instance, "scale", Vector3(to, to * 0.12, to), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	tween.tween_callback(instance.hide)


## A column of light in the player's colour that shoots up and thins away.
static func _beam(root: Node3D, color: Color) -> void:
	for layer: int in 2:
		var instance: MeshInstance3D = MeshInstance3D.new()
		var tube: CylinderMesh = CylinderMesh.new()
		tube.top_radius = 0.35 + layer * 0.45
		tube.bottom_radius = tube.top_radius
		tube.height = 9.0
		tube.cap_top = false
		tube.cap_bottom = false
		var material: StandardMaterial3D = _glow(Color(color.lightened(0.3 - layer * 0.3), 0.55 - layer * 0.3))
		tube.material = material
		instance.mesh = tube
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.scale = Vector3(1, 0.05, 1)
		root.add_child(instance)
		var tween: Tween = instance.create_tween()
		tween.tween_property(instance, "scale", Vector3.ONE, 0.22).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(instance, "position:y", 4.5, 0.22).from(0.2)
		tween.tween_interval(0.35)
		tween.tween_property(instance, "scale", Vector3(0.05, 1, 0.05), 0.7)
		tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.7)
		tween.tween_callback(instance.hide)


## The material of every puff of smoke and dust.
static func smoke() -> ShaderMaterial:
	if _smoke == null:
		_smoke = ShaderMaterial.new()
		_smoke.shader = load("res://assets/shaders/smoke.gdshader") as Shader
	return _smoke


static func _glow(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	# The flash slider dims every glow; rings stay faintly visible because they carry news.
	material.albedo_color = Color(color, color.a * lerpf(0.25, 1.0, Settings.flash_amount()))
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if color.get_luminance() < 0.5 else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _mesh(name: StringName) -> Mesh:
	if _meshes.has(name):
		return _meshes[name]
	var mesh: PrimitiveMesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if name == &"puff":
		var puff: QuadMesh = QuadMesh.new()
		puff.size = Vector2(0.62, 0.62)
		puff.material = smoke()
		_meshes[name] = puff
		return puff
	match name:
		&"coin":
			var coin: CylinderMesh = CylinderMesh.new()
			coin.top_radius = 0.11
			coin.bottom_radius = 0.11
			coin.height = 0.025
			coin.radial_segments = 14
			coin.rings = 0
			mesh = coin
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			material.metallic = 0.8
			material.roughness = 0.3
			material.emission_enabled = true
			material.emission = Color(0.45, 0.3, 0.02)
		&"note":
			var note: BoxMesh = BoxMesh.new()
			note.size = Vector3(0.3, 0.16, 0.006)
			mesh = note
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			material.emission_enabled = true
			material.emission = Color(0.1, 0.2, 0.1)
		&"flake":
			var flake: BoxMesh = BoxMesh.new()
			flake.size = Vector3(0.1, 0.06, 0.008)
			mesh = flake
		&"drop":
			var ball: SphereMesh = SphereMesh.new()
			ball.radius = 0.06
			ball.height = ball.radius * 2.0
			ball.radial_segments = 10
			ball.rings = 5
			mesh = ball
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			material.roughness = 0.15
			material.emission_enabled = true
			material.emission = Color(0.12, 0.12, 0.12)
		_:
			mesh = null
	if mesh == null:
		var kit: Kit = Kit.new()
		kit.slab(Kit.GLINT, Vector3.ZERO, Kit.star(5, 0.13, 0.058), 0.03, Color.WHITE)
		var holder: Node3D = Node3D.new()
		var built: MeshInstance3D = kit.commit(holder)
		var star: Mesh = built.mesh
		holder.free()
		_meshes[name] = star
		return star
	mesh.material = material
	_meshes[name] = mesh
	return mesh
