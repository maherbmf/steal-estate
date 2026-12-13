# Short code-made bursts for game events (spec 10.4): banknotes, coins, dust, stars, alarm rings,
# claim beams and splashes. Each one frees itself. Cosmetic only; no textures.
class_name Vfx
extends RefCounted

const Kit := preload("res://scripts/art/character_kit.gd")

## Event name (scripts/systems) to the bursts it is made of. "name_done" style events are here too.
const EVENTS: Dictionary = {
	"cash_pickup": [&"coins", &"notes_small"], "deposit": [&"coins", &"notes"], "toll_paid": [&"notes", &"coins"],
	"debt": [&"dust_red"], "collector": [&"coins"], "collector_failed": [&"dust"], "tax_day": [&"notes", &"rings"],
	"claim_done": [&"beam", &"stars"], "street_complete": [&"beam", &"confetti", &"stars", &"rings"],
	"swapped": [&"beam", &"stars"], "deed_taken": [&"stars"], "deed_banked": [&"beam", &"confetti", &"coins"],
	"deed_returned": [&"beam"], "action_start": [&"sparkle"], "card_play": [&"sparkle"], "card_draw": [&"sparkle"],
	"alarm_trip": [&"alarm"], "owner_alert": [&"alarm"], "big_job": [&"alarm"], "rush_start": [&"alarm"],
	"sudden_death": [&"alarm"], "crack_success": [&"stars", &"coins"], "crack_hit": [&"sparkle"], "crack_miss": [&"dust_red"],
	"tackle_start": [&"dust"], "tackle_hit": [&"impact", &"stars"],
	"knocked_down": [&"dust", &"impact", &"notes_small"], "dart_fire": [&"dust"], "dart_hit": [&"impact"],
	"trap_set": [&"glue"], "trap_triggered": [&"glue", &"stars"], "smoke": [&"puff"], "grapple": [&"dust"],
	"zip": [&"sparkle"], "splash": [&"splash"], "drop_incoming": [&"rings"], "drop_landed": [&"dust", &"rings"],
	"drop_taken": [&"stars", &"confetti"], "match_start": [&"confetti"], "match_over": [&"confetti", &"notes", &"coins"],
	"player_left": [&"dust"], "bell": [&"rings", &"sparkle"],
}

## Events that jolt the camera, by strength.
const SHAKES: Dictionary = {"tackle_hit": 0.7, "knocked_down": 0.8, "dart_hit": 0.5,
		"trap_triggered": 0.4, "drop_landed": 0.6, "alarm_trip": 0.3}

static var _meshes: Dictionary = {}


static func play(parent: Node3D, event: String, at: Vector3, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var names: Array = EVENTS.get(event, [&"sparkle"])
	var root: Node3D = Node3D.new()
	root.name = "Vfx"
	root.top_level = true
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(root)
	root.global_position = at
	if SHAKES.has(event):
		CameraRig.kick(SHAKES[event], at)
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
			_spray(root, _mesh(&"puff"), 14, 0.7, 0.15, Vector2(1.0, 2.6), 88.0, 0.6, [Color("e6d8c0")], 1.0, 2.5)
		&"dust_red":
			_spray(root, _mesh(&"puff"), 12, 0.8, 0.6, Vector2(0.8, 2.2), 80.0, 0.4, [Color("ee8a7c")], 0.9, 2.5)
		&"puff":
			_spray(root, _mesh(&"puff"), 30, 1.1, 0.6, Vector2(2.0, 4.5), 90.0, 0.3, [Color("cfcfdd")], 2.4, 3.0)
		&"stars":
			_spray(root, _mesh(&"star"), 12, 0.9, 1.3, Vector2(2.0, 3.6), 70.0, -6.0,
					[Color("ffe25a"), Color.WHITE], 1.0)
		&"sparkle":
			_spray(root, _mesh(&"star"), 9, 0.7, 1.0, Vector2(0.8, 1.8), 90.0, 0.8, [color.lightened(0.35)], 0.6)
		&"glue":
			_spray(root, _mesh(&"drop"), 20, 0.7, 0.1, Vector2(2.0, 3.6), 65.0, -12.0, [Tokens.GADGET_VIOLET], 1.0)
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
	torus.inner_radius = 0.86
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
		&"puff", &"drop":
			var ball: SphereMesh = SphereMesh.new()
			ball.radius = 0.13 if name == &"puff" else 0.06
			ball.height = ball.radius * 2.0
			ball.radial_segments = 10
			ball.rings = 5
			mesh = ball
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			material.roughness = 1.0 if name == &"puff" else 0.15
			if name == &"puff":
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.albedo_color = Color(1, 1, 1, 0.72)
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
