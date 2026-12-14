# The studio of crew.gd.
extends Node3D

const Models := preload("res://scripts/art/character_models.gd")
const IDS: Array[String] = ["oinkers", "vaultie", "sackett", "ching"]
const SIZE: int = 512

var _camera: Camera3D = Camera3D.new()
var _sky: Environment = Environment.new()


func run(mugshots: bool) -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	_sky.background_mode = Environment.BG_COLOR
	_sky.background_color = Color("6b5a72")
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_sky.ambient_light_color = Color("c8b4d8")
	_sky.ambient_light_energy = 0.7
	_sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = _sky
	add_child(world)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 215, 0)
	key.light_color = Color("ffd9a8")
	key.light_energy = 1.6
	key.shadow_enabled = true
	add_child(key)
	add_child(_camera)
	get_window().size = Vector2i(1920, 1080)
	if mugshots:
		await _mugshots()
		return
	for index: int in 12:
		var made: Node3D = Models.make(IDS[index % 4], Tokens.PLAYER_COLORS[(index + index / 4) % 6])
		add_child(made)
		made.position = Vector3(4.2 - (index % 4) * 2.8, -2.15 * (index / 4), 0)
		made.rotation.y = [0.35, PI + 0.35, -PI * 0.5][index / 4]
	_camera.fov = 30.0
	_camera.look_at_from_position(Vector3(0, -1.3, -12.4), Vector3(0, -1.3, 0))
	await _shoot("res://build/look/crew.png")


## Height lines behind, hard light from the side, two inks on paper.
func _mugshots() -> void:
	_sky.background_color = Color("8d8983")
	for line: int in 12:
		var bar: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(6.0, 0.012 if line % 2 == 1 else 0.024, 0.01)
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("5a5754")
		mesh.material = paint
		bar.mesh = mesh
		bar.position = Vector3(0, 0.15 + line * 0.2, 1.4)
		add_child(bar)
	for id: String in IDS:
		var made: Node3D = Models.make(id, Tokens.PLAYER_COLORS[1])
		add_child(made)
		made.rotation.y = 0.16
		_camera.fov = 24.0
		var tall: bool = id in ["sackett", "ching"]
		var y: float = 1.16 if tall else 1.02
		_camera.look_at_from_position(Vector3(0, y, -3.7 if tall else -3.1), Vector3(0, y, 0))
		await _shoot("")
		var image: Image = get_viewport().get_texture().get_image()
		var side: int = image.get_height()
		image = image.get_region(Rect2i((image.get_width() - side) / 2, 0, side, side))
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		for py: int in SIZE:
			for px: int in SIZE:
				var light: float = image.get_pixel(px, py).get_luminance()
				light = smoothstep(0.06, 0.86, light)
				image.set_pixel(px, py, Tokens.INK.lerp(Tokens.PAPER, light))
		image.generate_mipmaps()
		image.save_png("res://assets/ui/mugshot_%s.png" % id)
		made.queue_free()
		await get_tree().process_frame


func _shoot(path: String) -> void:
	for frame: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not path.is_empty():
		get_viewport().get_texture().get_image().save_png(path)
