# Third-person orbit camera with shoulder offset and wall collision (spec 4.11). Local only.
class_name CameraRig
extends Node3D

@export var target: Player
@export var shoulder: Node3D
@export var arm: SpringArm3D
@export var camera: Camera3D

var yaw: float = 0.0
var pitch: float = -0.25
var look_enabled: bool = true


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


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm.add_excluded_object(target.get_rid())
	Rules.changed.connect(_apply_rules)
	_apply_rules()


func _unhandled_input(event: InputEvent) -> void:
	if not look_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion: Vector2 = (event as InputEventMouseMotion).screen_relative
		_turn(motion * deg_to_rad(Rules.f(&"camera.mouse_deg_per_px")))


func _process(delta: float) -> void:
	if look_enabled:
		var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		_turn(stick * deg_to_rad(Rules.f(&"camera.stick_deg_per_s")) * delta)
	global_position = target.get_global_transform_interpolated().origin \
			+ Vector3.UP * Rules.f(&"camera.height_m")
	rotation = Vector3(pitch, yaw, 0.0)


func _turn(amount: Vector2) -> void:
	yaw = wrapf(yaw - amount.x, -PI, PI)
	pitch = clampf(pitch - amount.y, deg_to_rad(Rules.f(&"camera.pitch_min_deg")),
			deg_to_rad(Rules.f(&"camera.pitch_max_deg")))


func _apply_rules() -> void:
	shoulder.position.x = Rules.f(&"camera.shoulder_m")
	arm.spring_length = Rules.f(&"camera.distance_m")
	camera.fov = Rules.f(&"move.camera_fov")
