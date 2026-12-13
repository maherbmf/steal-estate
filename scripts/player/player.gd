# Character movement and state machine (spec 4.11). Simulated by the machine that controls it;
# from task 1.2 the host sanity-checks it. Numbers come from Rules.
class_name Player
extends CharacterBody3D

enum State { IDLE, RUN, SPRINT, JUMP, MANTLE, LUNGE, RECOVERY, KNOCKED_DOWN, ROOTED,
		INTERACTING, CRACKING, SWIMMING, RIDING }

signal jumped
signal landed(fall_speed: float)

@export var collision: CollisionShape3D

var input: PlayerInput = PlayerInput.new()
var state: State = State.IDLE
var stamina: Stamina
## Limits set by the match (knockdown, traps, lunge, ride, water). Unused on the test floor.
var limits: PlayerLimits = PlayerLimits.new()

var _ground_y: float = 0.0
var _coyote_s: float = 0.0
var _jump_buffer_s: float = 0.0
var _mantle_from: Vector3
var _mantle_to: Vector3
var _mantle_t: float = 0.0


func _ready() -> void:
	stamina = Stamina.new(Rules.f(&"move.stamina_s"))
	floor_snap_length = 0.3
	floor_constant_speed = true
	_ground_y = global_position.y


func _physics_process(delta: float) -> void:
	if limits.apply_override(self, delta):
		return
	if state == State.MANTLE:
		_tick_mantle(delta)
		return
	if limits.swim(self, delta):
		return
	var on_floor: bool = is_on_floor()
	if on_floor:
		_ground_y = global_position.y
		_coyote_s = Rules.f(&"move.coyote_s")
	else:
		_coyote_s -= delta
	if input.jump_pressed:
		_jump_buffer_s = Rules.f(&"move.jump_buffer_s")
		input.jump_pressed = false
	if limits.rooted:
		input.move = Vector2.ZERO
		_jump_buffer_s = 0.0
	var direction: Vector3 = input.direction()
	var sprinting: bool = stamina.tick(delta, input.sprint and direction.length() > 0.1,
			Rules.f(&"move.stamina_s"), Rules.f(&"move.stamina_regen_s"),
			Rules.f(&"move.regen_delay_s"), Rules.f(&"move.stamina_restart_s"))
	_steer(delta, direction, sprinting, on_floor)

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
	limits.keep_out(self)
	_try_mantle(direction)
	_update_state(sprinting)


## A scripted climb to a standing spot (ledges and canal ladders).
func climb_to(to: Vector3) -> void:
	state = State.MANTLE
	_mantle_from = global_position
	_mantle_to = to
	_mantle_t = 0.0
	velocity = Vector3.ZERO


## Sets the floor height that climbing is measured from.
func set_ground(height: float) -> void:
	_ground_y = height


## Puts the player somewhere without carrying over speed or interpolation.
func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	_ground_y = to.y
	state = State.IDLE
	reset_physics_interpolation()


func _steer(delta: float, direction: Vector3, sprinting: bool, on_floor: bool) -> void:
	var top: float = Rules.f(&"move.sprint_mps") if sprinting else Rules.f(&"move.run_mps")
	top *= limits.speed_scale * (limits.sprint_scale if sprinting else 1.0)
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var moving: bool = direction.length() > 0.01
	var time_s: float = Rules.f(&"move.accel_s") if moving else Rules.f(&"move.stop_s")
	var rate: float = maxf(top, flat.length()) / maxf(time_s, 0.001)
	if not on_floor:
		rate *= Rules.f(&"move.air_control")
	flat = flat.move_toward(direction * top, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _try_mantle(direction: Vector3) -> void:
	if direction.length() < 0.5:
		return
	var target: Variant = Mantle.find_target(self, direction.normalized(), _ground_y,
			collision.shape as CapsuleShape3D)
	if target == null:
		return
	climb_to(target)


## Climbs up first, then moves forward, so the body never passes through the ledge corner.
func _tick_mantle(delta: float) -> void:
	input.jump_pressed = false
	_mantle_t = minf(_mantle_t + delta / maxf(Rules.f(&"move.mantle_time_s"), 0.01), 1.0)
	var rise: float = clampf(_mantle_t / 0.6, 0.0, 1.0)
	var forward: float = clampf((_mantle_t - 0.6) / 0.4, 0.0, 1.0)
	global_position = Vector3(
			lerpf(_mantle_from.x, _mantle_to.x, forward),
			lerpf(_mantle_from.y, _mantle_to.y, rise),
			lerpf(_mantle_from.z, _mantle_to.z, forward))
	if _mantle_t >= 1.0:
		_ground_y = _mantle_to.y
		state = State.IDLE
		velocity = input.direction() * Rules.f(&"move.run_mps") * 0.5


func _update_state(sprinting: bool) -> void:
	if state == State.MANTLE:
		return
	if not is_on_floor():
		state = State.JUMP
	elif Vector2(velocity.x, velocity.z).length() < 0.2:
		state = State.IDLE
	else:
		state = State.SPRINT if sprinting else State.RUN
