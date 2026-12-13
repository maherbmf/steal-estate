# One material per surface kind, with painted-looking textures made from noise in code.
class_name ArtMaterials
extends RefCounted

static var _cache: Dictionary = {}


static func of(kind: StringName) -> Material:
	if not _cache.has(kind):
		_cache[kind] = _make(kind)
	return _cache[kind]


static func _make(kind: StringName) -> Material:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.85
	match kind:
		MeshKit.PLASTER:
			_pattern(material, _speckle(0.82, 0.05, 3), 0.22)
		MeshKit.ROOF:
			_pattern(material, _tiles(16, 8, 0.55, true), 0.45)
			material.roughness = 0.7
		MeshKit.COBBLE:
			_pattern(material, _cells(0.09, 0.68), 0.2)
		MeshKit.PAVING:
			_pattern(material, _tiles(4, 4, 0.7, false), 0.25)
		MeshKit.BRICK:
			_pattern(material, _tiles(6, 12, 0.6, true), 0.4)
		MeshKit.WOOD:
			_pattern(material, _tiles(12, 1, 0.65, false), 0.6)
		MeshKit.GLASS:
			material.roughness = 0.08
			material.metallic = 0.6
		MeshKit.METAL:
			material.roughness = 0.35
			material.metallic = 0.7
		MeshKit.GLOW:
			material.emission_enabled = true
			material.emission = Color(1.0, 0.82, 0.45)
			material.emission_energy_multiplier = 0.7
		MeshKit.LEAF:
			_pattern(material, _speckle(0.65, 0.35, 1), 0.7)
			material.roughness = 1.0
	return material


## Textures are projected in world space, so no shape needs texture coordinates.
static func _pattern(material: StandardMaterial3D, image: Image, scale: float) -> void:
	image.generate_mipmaps()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale


static func _speckle(base: float, spread: float, grain: int) -> Image:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.05 / grain
	noise.fractal_octaves = 4
	var source: PackedByteArray = _noise_bytes(noise, 128)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(128 * 128)
	for i: int in bytes.size():
		bytes[i] = clampi(int((base + (source[i] / 255.0 - 0.5) * spread * 4.0 + 0.08) * 255.0), 0, 255)
	return _grey(128, bytes)


static func _noise_bytes(noise: FastNoiseLite, size: int) -> PackedByteArray:
	var source: Image = noise.get_seamless_image(size, size)
	source.convert(Image.FORMAT_L8)
	return source.get_data()


static func _grey(size: int, bytes: PackedByteArray) -> Image:
	var image: Image = Image.create_from_data(size, size, false, Image.FORMAT_L8, bytes)
	image.convert(Image.FORMAT_RGB8)
	return image


## Rows of blocks with darker gaps. `offset` staggers every other row like bricks.
static func _tiles(across: int, down: int, gap: float, offset: bool) -> Image:
	var size: int = 192
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(size * size)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = across * 31 + down
	var shades: Dictionary = {}
	var wide: float = float(size) / across
	var tall: float = float(size) / down
	for y: int in size:
		var row: int = int(y / tall)
		var shift: float = wide * 0.5 if offset and row % 2 == 1 else 0.0
		var level: bool = fposmod(float(y), tall) < 2.0
		for x: int in size:
			var key: int = row * 100 + int(fposmod(x + shift, size) / wide)
			if not shades.has(key):
				shades[key] = random.randf_range(0.82, 1.0)
			var edge: bool = level or fposmod(x + shift, wide) < 2.0
			var value: float = shades[key] * (gap if edge else 1.0)
			bytes[y * size + x] = int(value * 255.0)
	return _grey(size, bytes)


## Rounded stones for the streets.
static func _cells(frequency: float, gap: float) -> Image:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var source: PackedByteArray = _noise_bytes(noise, 192)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(192 * 192)
	for i: int in bytes.size():
		bytes[i] = int(lerpf(gap, 1.0, smoothstep(0.02, 0.35, source[i] / 255.0)) * 255.0)
	return _grey(192, bytes)
