# Light, sky and post-processing shared by the match and the screenshot tool. Cosmetic only.
class_name Scenery
extends Node3D

## Small decorations that the low graphics quality hides.
const DECOR_GROUP: StringName = &"decor"
const GROUP: StringName = &"scenery"
const DAY_SUN: Color = Color(1.0, 0.92, 0.80)
const DAY_FOG: Color = Color(0.62, 0.68, 0.76)

var _sky: ShaderMaterial = ShaderMaterial.new()
var _environment: Environment = Environment.new()
var _sun: DirectionalLight3D = DirectionalLight3D.new()


func _ready() -> void:
	add_to_group(GROUP)
	_sky.shader = load("res://assets/shaders/sky.gdshader") as Shader
	_sky.set_shader_parameter("panorama", load("res://assets/textures/sky/sky.hdr"))
	var sky: Sky = Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.9
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_environment.tonemap_exposure = 1.05
	_environment.ssao_radius = 1.2
	_environment.ssao_intensity = 2.6
	_environment.ssil_radius = 4.0
	_environment.ssil_intensity = 0.8
	_environment.ssr_max_steps = 32
	_environment.glow_intensity = 0.4
	_environment.glow_bloom = 0.02
	_environment.glow_hdr_threshold = 1.4
	_environment.fog_enabled = true
	_environment.fog_light_color = DAY_FOG
	_environment.fog_density = 0.0022
	_environment.fog_aerial_perspective = 0.6
	_environment.fog_sky_affect = 0.0
	_environment.adjustment_enabled = true
	_environment.adjustment_saturation = 1.08
	_environment.adjustment_contrast = 1.12
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	_sun.rotation_degrees = Vector3(-46, 38, 0)
	_sun.light_color = DAY_SUN
	_sun.light_energy = 2.4
	_sun.light_angular_distance = 0.0
	_sun.shadow_enabled = true
	add_child(_sun)
	apply_quality()
	var settings: Node = _settings()
	if settings != null and settings.has_signal(&"changed"):
		settings.connect(&"changed", _on_setting_changed)


## True when the player chose the low graphics preset, for weak PCs.
static func is_low() -> bool:
	var settings: Node = _settings()
	return settings != null and str(settings.call(&"get_value", "video", "quality", "high")) == "low"


static func _settings() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Settings")


func apply_quality() -> void:
	var low: bool = is_low()
	_environment.ssao_enabled = not low
	_environment.ssil_enabled = not low
	_environment.ssr_enabled = not low
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	_environment.glow_enabled = not low
	# Two splits draw the city into the shadow map half as often as the default four.
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if low \
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_split_1 = 0.16
	_sun.directional_shadow_max_distance = 55.0 if low else 90.0
	_sun.shadow_blur = 0.6 if low else 1.2
	_sun.shadow_bias = 0.04
	for node: Node in get_tree().get_nodes_in_group(DECOR_GROUP):
		(node as Node3D).visible = not low


func _on_setting_changed(section: String, key: String) -> void:
	if section == "video" and key == "quality":
		apply_quality()


## Indoor cities (a desk in a room) swap the hills and clouds for walls and a window.
func set_room(on: bool) -> void:
	_sky.set_shader_parameter("room", 1.0 if on else 0.0)


## Vault Rush turns the day to evening (spec 4.2).
func set_rush(on: bool) -> void:
	_sky.set_shader_parameter("rush", 1.0 if on else 0.0)
	_sun.light_color = Color(1.0, 0.62, 0.40) if on else DAY_SUN
	_environment.fog_light_color = Color(0.70, 0.42, 0.34) if on else DAY_FOG
