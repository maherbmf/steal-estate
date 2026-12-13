# Third-person orbit camera with shoulder offset and wall collision (spec 4.11). Local only.
class_name CameraRig
extends Node3D

@export var target: Player
@export var shoulder: Node3D
@export var arm: SpringArm3D
@export var camera: Camera3D

## Events farther away than this do not shake the camera.
const SHAKE_REACH_M: float = 12.0
const SHAKE_MAX_M: float = 0.14
const SHAKE_FADE_PER_S: float = 2.5

static var _current: CameraRig

var yaw: float = 0.0
var pitch: float = -0.25
var look_enabled: bool = true
## Held aim: closer over the shoulder, narrower view, slower look.
var aiming: bool = false
var _aim: float = 0.0

var _mouse_scale: float = 1.0
var _stick_scale: float = 1.0
var _pitch_sign: float = 1.0
var _shake: float = 0.0


## Builds the rig in code (the test level has it in the scene instead).
static func create(follow: Player) -> CameraRig:
	var rig: CameraRig = CameraRig.new()
	rig.target = follow
	rig.shoulder = Node3D.new()
	rig.add_child(rig.shoulder)
	rig.arm = SpringArm3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.2
	rig.arm.shape = sphere
	rig.arm.margin = 0.05
	rig.shoulder.add_child(rig.arm)
	rig.camera = Camera3D.new()
	rig.camera.current = true
	rig.arm.add_child(rig.camera)
	return rig


## Jolts the local camera for something that happened at a point; weaker the farther off.
static func kick(strength: float, at: Vector3) -> void:
	if not is_instance_valid(_current) or not _current.is_inside_tree():
		return
	var near: float = 1.0 - clampf(_current.target.global_position.distance_to(at) / SHAKE_REACH_M, 0.0, 1.0)
	_current._shake = maxf(_current._shake, strength * near)


func _ready() -> void:
	_current = self
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm.add_excluded_object(target.get_rid())
	Rules.changed.connect(_apply_rules)
	_apply_rules()
	Settings.changed.connect(_on_setting_changed)
	_apply_controls()


func _unhandled_input(event: InputEvent) -> void:
	if not look_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion: Vector2 = (event as InputEventMouseMotion).screen_relative
		_turn(motion * deg_to_rad(Rules.f(&"camera.mouse_deg_per_px")) * _mouse_scale * _look_factor())


func _process(delta: float) -> void:
	if look_enabled:
		var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		_turn(stick * deg_to_rad(Rules.f(&"camera.stick_deg_per_s")) * _stick_scale * _look_factor() * delta)
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * 7.0)
	arm.spring_length = lerpf(Rules.f(&"camera.distance_m"), Rules.f(&"combat.aim_distance_m"), _aim)
	shoulder.position.x = lerpf(Rules.f(&"combat.hip_shoulder_m"), Rules.f(&"combat.aim_shoulder_m"), _aim)
	camera.fov = lerpf(Rules.f(&"move.camera_fov"), Rules.f(&"combat.aim_fov"), _aim)
	global_position = target.get_global_transform_interpolated().origin \
			+ Vector3.UP * Rules.f(&"camera.height_m")
	rotation = Vector3(pitch, yaw, 0.0)
	_shake = move_toward(_shake, 0.0, SHAKE_FADE_PER_S * delta)
	# Frame offsets move the picture without moving where the player aims.
	var reach: float = _shake * _shake * SHAKE_MAX_M * Settings.shake_amount()
	camera.h_offset = randf_range(-reach, reach)
	camera.v_offset = randf_range(-reach, reach)


func _turn(amount: Vector2) -> void:
	yaw = wrapf(yaw - amount.x, -PI, PI)
	pitch = clampf(pitch - amount.y * _pitch_sign, deg_to_rad(Rules.f(&"camera.pitch_min_deg")),
			deg_to_rad(Rules.f(&"camera.pitch_max_deg")))


func _look_factor() -> float:
	return lerpf(1.0, Rules.f(&"combat.aim_look_factor"), _aim)


func _on_setting_changed(section: String, _key: String) -> void:
	if section == "controls":
		_apply_controls()


func _apply_controls() -> void:
	_mouse_scale = clampf(float(Settings.get_value("controls", "mouse_sensitivity", 1.0)), 0.3, 2.5)
	_stick_scale = clampf(float(Settings.get_value("controls", "stick_sensitivity", 1.0)), 0.3, 2.5)
	_pitch_sign = -1.0 if bool(Settings.get_value("controls", "invert_y", false)) else 1.0


func _apply_rules() -> void:
	shoulder.position.x = Rules.f(&"camera.shoulder_m")
	arm.spring_length = Rules.f(&"camera.distance_m")
	camera.fov = Rules.f(&"move.camera_fov")
