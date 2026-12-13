# Cosmetic only: turns the body to face travel, leans while running, squashes on landing.
# Never touches collision (spec 4.11). Local.
extends Node3D

const TURN_RATE: float = 18.0
const LEAN_MAX_RAD: float = 0.18
const SQUASH_PER_MPS: float = 0.025
const RECOVER_RATE: float = 14.0
const BOB_M: float = 0.05
const BOB_PER_M: float = 3.2

@export var player: Player

var _squash: float = 0.0
var _travelled: float = 0.0


func _ready() -> void:
	player.landed.connect(func(fall_speed: float) -> void:
		_squash = clampf(fall_speed * SQUASH_PER_MPS, 0.0, 0.35))
	player.jumped.connect(func() -> void: _squash = -0.18)


func _process(delta: float) -> void:
	var flat: Vector2 = Vector2(player.velocity.x, player.velocity.z)
	var speed: float = flat.length()
	if speed > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.y), 1.0 - exp(-TURN_RATE * delta))
	var lean: float = -LEAN_MAX_RAD * clampf(speed / Rules.f(&"move.sprint_mps"), 0.0, 1.0)
	rotation.x = lerpf(rotation.x, lean, 1.0 - exp(-RECOVER_RATE * delta))
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-RECOVER_RATE * delta))
	scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)
	if player.is_on_floor() and speed > 0.5:
		_travelled += speed * delta
		position.y = absf(sin(_travelled * BOB_PER_M)) * BOB_M
	else:
		position.y = 0.0
