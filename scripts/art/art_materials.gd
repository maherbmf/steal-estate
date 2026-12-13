# One material per surface kind: photographed (CC0) textures mapped in world space and tinted by
# each shape's vertex colour, so a whole district still draws as a handful of surfaces.
class_name ArtMaterials
extends RefCounted

const SURFACE := preload("res://assets/shaders/surface.gdshader")
const GLASS_SHADER := preload("res://assets/shaders/glass.gdshader")
const TEXTURES: String = "res://assets/textures/%s/%s.jpg"
## Mean linear brightness of each colour texture, so tints come out as asked.
const MEAN: Dictionary = {"asphalt012": 0.05, "bricks075a": 0.22, "concrete034": 0.55,
		"fabric030": 0.13, "metal032": 0.24, "paintedplaster017": 0.60, "pavingstones138": 0.24,
		"roofingtiles013a": 0.032, "wood049": 0.135}

static var _cache: Dictionary = {}


static func of(kind: StringName) -> Material:
	if not _cache.has(kind):
		_cache[kind] = _make(kind)
	return _cache[kind]


static func _make(kind: StringName) -> Material:
	match kind:
		MeshKit.PLASTER:
			return _surface("paintedplaster017", 0.45, {"contrast": 0.8, "bump": 0.8, "rough_low": 0.6})
		MeshKit.SMOOTH:
			return _surface("paintedplaster017", 0.7, {"contrast": 0.35, "bump": 0.25, "rough_low": 0.35,
					"rough_high": 0.7, "grime": 0.5})
		MeshKit.BRICK:
			return _surface("concrete034", 0.8, {"pattern": 1, "bump": 0.7, "rough_low": 0.55})
		MeshKit.STONE:
			return _surface("bricks075a", 0.55, {"hue_keep": 0.5, "bump": 1.2})
		MeshKit.CONCRETE:
			return _surface("concrete034", 0.4, {"rough_low": 0.5})
		MeshKit.PAVING:
			return _surface("concrete034", 0.45, {"pattern": 2, "bump": 0.8, "rough_low": 0.55})
		MeshKit.COBBLE:
			return _surface("pavingstones138", 0.55, {"hue_keep": 0.2, "bump": 1.2, "rough_low": 0.25,
					"contrast": 0.85})
		MeshKit.ASPHALT:
			return _surface("asphalt012", 0.4, {"contrast": 0.7, "bump": 0.9, "rough_low": 0.35, "grime": 1.4})
		MeshKit.ROOF:
			return _surface("roofingtiles013a", 0.45, {"contrast": 0.9, "bump": 1.4, "rough_low": 0.3})
		MeshKit.WOOD:
			return _surface("wood049", 0.7, {"contrast": 0.8, "rough_low": 0.3, "rough_high": 0.8})
		MeshKit.FABRIC:
			return _surface("fabric030", 2.0, {"contrast": 0.6, "rough_low": 0.75, "grime": 0.4})
		MeshKit.METAL:
			return _surface("metal032", 0.8, {"contrast": 0.5, "rough_low": 0.2, "rough_high": 0.55,
					"metallic_value": 0.85, "grime": 0.3})
		MeshKit.GLASS:
			var glass: ShaderMaterial = ShaderMaterial.new()
			glass.shader = GLASS_SHADER
			return glass
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.6
	if kind == MeshKit.GLOW:
		material.emission_enabled = true
		material.emission = Color(1.0, 0.78, 0.45)
		material.emission_energy_multiplier = 0.45
	elif kind == MeshKit.PANE:
		material.vertex_color_use_as_albedo = false
		material.albedo_color = Color(0.55, 0.68, 0.75, 0.16)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.metallic = 0.6
		material.roughness = 0.03
	elif kind == MeshKit.LEAF:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 0.75
		material.backlight_enabled = true
		material.backlight = Color(0.18, 0.24, 0.06)
	return material


static func _surface(folder: String, tiling: float, values: Dictionary) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("albedo_tex", load(TEXTURES % [folder, "color"]))
	material.set_shader_parameter("normal_tex", load(TEXTURES % [folder, "normal"]))
	material.set_shader_parameter("rough_tex", load(TEXTURES % [folder, "rough"]))
	material.set_shader_parameter("tiling", tiling)
	material.set_shader_parameter("gain", 1.0 / float(MEAN[folder]))
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material
