# Character movement. Simulated by the machine that controls it; the host sanity-checks it.
# Numbers come from Rules.
class_name Player
extends CharacterBody3D

enum State { IDLE, RUN, JUMP, LUNGE, FLOP, KNOCKED_DOWN, STUCK, UPROOTING, SWIMMING, CLIMBING, RIDING }

signal jumped
signal landed(fall_speed: float)

@export var collision: CollisionShape3D

var input: PlayerInput = PlayerInput.new()
var state: State = State.IDLE
## What the match allows right now (knocked over, carrying, lunge, ride, water).
var limits: PlayerLimits = PlayerLimits.new()

var _coyote_s: float = 0.0
var _jump_buffer_s: float = 0.0


func _ready() -> void:
	floor_snap_length = 0.3
	floor_constant_speed = true


func _physics_process(delta: float) -> void:
	if limits.apply_override(self, delta) or limits.swim(self, delta):
		return
	var on_floor: bool = is_on_floor()
	if on_floor:
		_coyote_s = Rules.f(&"move.coyote_s")
	else:
		_coyote_s -= delta
	if input.jump_pressed:
		_jump_buffer_s = Rules.f(&"move.jump_buffer_s")
		input.jump_pressed = false
	var direction: Vector3 = input.direction()
	if limits.rooted or limits.uprooting:
		direction = Vector3.ZERO
		_jump_buffer_s = 0.0
	_steer(delta, direction, on_floor)

	var gravity: float = Rules.f(&"move.gravity_mps2")
	if _jump_buffer_s > 0.0 and _coyote_s > 0.0:
		velocity.y = sqrt(2.0 * gravity * Rules.f(&"move.jump_m"))
		_jump_buffer_s = 0.0
		_coyote_s = 0.0
		on_floor = false
		jumped.emit()
	_jump_buffer_s -= delta

	# Half the gravity before the move and half after keeps the jump height exact.
	var half_fall: float = 0.0 if on_floor else gravity * delta * 0.5
	velocity.y -= half_fall
	var fall_speed: float = -velocity.y
	move_and_slide()
	if not is_on_floor():
		velocity.y -= half_fall
	elif not on_floor:
		landed.emit(fall_speed)
	if limits.uprooting:
		state = State.UPROOTING
	elif limits.rooted:
		state = State.STUCK
	elif not is_on_floor():
		state = State.JUMP
	else:
		state = State.RUN if Vector2(velocity.x, velocity.z).length() > 0.2 else State.IDLE


## Puts the player somewhere without carrying over speed or interpolation.
func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	limits.climb = {}
	state = State.IDLE
	reset_physics_interpolation()


func _steer(delta: float, direction: Vector3, on_floor: bool) -> void:
	var top: float = Rules.f(&"move.run_mps") * limits.speed_scale
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var moving: bool = direction.length() > 0.01
	var time_s: float = Rules.f(&"move.accel_s") if moving else Rules.f(&"move.stop_s")
	var rate: float = maxf(top, flat.length()) / maxf(time_s, 0.001)
	if not on_floor:
		rate *= Rules.f(&"move.air_control")
	flat = flat.move_toward(direction * top, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
