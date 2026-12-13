# Light, sky and post-processing shared by the match and the screenshot tool. Cosmetic only.
class_name Scenery
extends Node3D

var _sky: ShaderMaterial = ShaderMaterial.new()
var _environment: Environment = Environment.new()
var _sun: DirectionalLight3D = DirectionalLight3D.new()


func _ready() -> void:
	_sky.shader = load("res://assets/shaders/sky.gdshader") as Shader
	var sky: Sky = Sky.new()
	sky.sky_material = _sky
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.55
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_environment.tonemap_white = 6.0
	_environment.tonemap_exposure = 0.92
	_environment.ssao_enabled = true
	_environment.ssao_radius = 1.6
	_environment.ssao_intensity = 2.2
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.35
	_environment.glow_bloom = 0.0
	_environment.glow_hdr_threshold = 1.3
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.93, 0.88, 0.80)
	_environment.fog_density = 0.0007
	_environment.fog_sky_affect = 0.0
	_environment.adjustment_enabled = true
	_environment.adjustment_saturation = 1.18
	_environment.adjustment_contrast = 1.06
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	_sun.rotation_degrees = Vector3(-46, 38, 0)
	_sun.light_color = Color(1.0, 0.94, 0.84)
	_sun.light_energy = 1.05
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 110.0
	_sun.shadow_blur = 1.4
	add_child(_sun)


## Vault Rush turns the day to evening (spec 4.2).
func set_rush(on: bool) -> void:
	_sky.set_shader_parameter("rush", 1.0 if on else 0.0)
	_sun.light_color = Color(1.0, 0.68, 0.48) if on else Color(1.0, 0.94, 0.84)
	_environment.fog_light_color = Color(0.90, 0.60, 0.48) if on else Color(0.93, 0.88, 0.80)
