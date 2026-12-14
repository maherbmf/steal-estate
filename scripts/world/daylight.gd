# Sun, sky and picture settings. The light tells the time: early evening, dusk, night, and red for
# the last stretch of a day. Cosmetic only.
class_name Daylight
extends Node3D

## Each look: sun angle and colour, strength, sky, clouds, shade colour, window light.
const LOOKS: Dictionary = {
	"early": {"pitch": -15.0, "yaw": 205.0, "sun": Color("ffab66"), "power": 1.25, "top": Color("34417f"),
			"low": Color("f0a06a"), "glow": Color("ffb765"), "lit": Color("f2a37c"), "dark": Color("6a5590"),
			"shade": Color("7d78bd"), "fill": 0.62, "night": 0.0},
	"dusk": {"pitch": -8.0, "yaw": 205.0, "sun": Color("ff8a4a"), "power": 0.95, "top": Color("17163f"),
			"low": Color("d8643f"), "glow": Color("ff8a3c"), "lit": Color("c25a63"), "dark": Color("2e2350"),
			"shade": Color("7a72c4"), "fill": 0.98, "night": 0.7},
	"night": {"pitch": -24.0, "yaw": 205.0, "sun": Color("8fa4ff"), "power": 0.62, "top": Color("080b24"),
			"low": Color("3a3a78"), "glow": Color("7f8cff"), "lit": Color("474a86"), "dark": Color("15173a"),
			"shade": Color("6470c4"), "fill": 0.86, "night": 1.0},
	"alarm": {"pitch": -9.0, "yaw": 205.0, "sun": Color("ff4a3a"), "power": 0.95, "top": Color("1c0c26"),
			"low": Color("a8293a"), "glow": Color("ff3f34"), "lit": Color("a83245"), "dark": Color("2c1030"),
			"shade": Color("8058a4"), "fill": 0.88, "night": 1.0},
}

var sun: DirectionalLight3D = DirectionalLight3D.new()
var _environment: Environment = Environment.new()
var _sky: ShaderMaterial = ShaderMaterial.new()
var _look: String = ""
var _now: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	_sky.shader = load("res://assets/shaders/sky.gdshader") as Shader
	var sky: Sky = Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	# The clouds drift: refresh the reflections bit by bit, not all at once.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.tonemap_white = 4.0
	_environment.ssao_radius = 1.1
	_environment.ssao_intensity = 2.2
	_environment.ssao_light_affect = 0.15
	_environment.glow_intensity = 0.7
	_environment.glow_bloom = 0.05
	_environment.glow_hdr_threshold = 1.15
	_environment.fog_enabled = true
	_environment.fog_density = 0.0009
	_environment.fog_sky_affect = 0.0
	_environment.adjustment_enabled = true
	_environment.adjustment_saturation = 1.06
	_environment.adjustment_contrast = 1.1
	# Lit windows and neon throw a little of their colour on what stands near them.
	_environment.ssil_radius = 4.0
	_environment.ssil_intensity = 1.4
	# Evening haze: far houses step back and every lamp gets a halo.
	_environment.volumetric_fog_density = 0.009
	_environment.volumetric_fog_albedo = Color("8a7fb0")
	_environment.volumetric_fog_length = 70.0
	_environment.volumetric_fog_ambient_inject = 0.12
	_environment.volumetric_fog_sky_affect = 0.0
	_environment.ssr_max_steps = 40
	_environment.ssr_fade_in = 0.1
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.9
	# The low sun must not burn a white patch into the wet ground.
	sun.light_specular = 0.08
	add_child(sun)
	set_look("dusk", 0.0)
	apply_quality()
	Settings.changed.connect(_on_setting_changed)


## "high", "medium" or "low".
static func quality() -> String:
	var chosen: String = str(Settings.get_value("video", "quality", "high"))
	return chosen if chosen in ["medium", "low"] else "high"


## Day 1, 2, 3 and the last call of a day.
static func look_for(day: int, last_call: bool) -> String:
	if last_call:
		return "alarm"
	return ["early", "dusk", "night"][clampi(day, 1, 3) - 1]


func set_look(look: String, seconds: float = 4.0) -> void:
	if look == _look:
		return
	_look = look
	var goal: Dictionary = LOOKS[look]
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0 or _now.is_empty():
		_apply(goal)
		return
	var from: Dictionary = _now.duplicate()
	_tween = create_tween()
	_tween.tween_method(func(part: float) -> void:
		var mixed: Dictionary = {}
		for key: String in goal:
			mixed[key] = lerp(from[key], goal[key], part)
		_apply(mixed), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


func _apply(look: Dictionary) -> void:
	_now = look
	sun.rotation_degrees = Vector3(look["pitch"], look["yaw"], 0)
	sun.light_color = look["sun"]
	sun.light_energy = look["power"]
	_sky.set_shader_parameter("top", look["top"])
	_sky.set_shader_parameter("low", look["low"])
	_sky.set_shader_parameter("glow", look["glow"])
	_sky.set_shader_parameter("cloud_lit", look["lit"])
	_sky.set_shader_parameter("cloud_dark", look["dark"])
	_environment.ambient_light_color = look["shade"]
	_environment.ambient_light_energy = look["fill"]
	_environment.fog_light_color = look["low"]
	ToyModels.set_night(look["night"])


func apply_quality() -> void:
	var low: bool = quality() == "low"
	var high: bool = quality() == "high"
	_environment.ssao_enabled = not low
	_environment.glow_enabled = not low
	_environment.ssr_enabled = not low
	_environment.ssil_enabled = high
	_environment.volumetric_fog_enabled = high
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else (Viewport.MSAA_4X if high else Viewport.MSAA_2X)
	# Low draws the world a little smaller and sharpens it up; the writing stays full size.
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if low else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 0.77 if low else 1.0
	# Smooths what lies inside surfaces (brick joints, glints), which multisampling does not see.
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if low else Viewport.SCREEN_SPACE_AA_SMAA
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if low \
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.22
	# No visible line where the fine shadow ends, and shadows that soften with distance.
	sun.directional_shadow_blend_splits = not low
	sun.light_angular_distance = 0.0 if low else 0.7
	sun.directional_shadow_max_distance = 50.0 if low else 95.0
	sun.shadow_blur = 0.7 if low else 1.3


func _on_setting_changed(section: String, key: String) -> void:
	if section == "video" and key == "quality":
		apply_quality()
