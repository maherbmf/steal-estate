# Cosmetic only: turns the body to face travel, dives on a tackle and tumbles when knocked over.
# The run cycle and squash live in the character's own rig (scripts/art/character_rig.gd), which
# other players' avatars share. Never touches collision. Local.
extends Node3D

const TURN_RATE: float = 18.0
const RECOVER_RATE: float = 14.0

@export var player: Player

## Set while aiming or shooting: the body faces the camera instead of the way it runs.
var face_yaw: float = NAN


func _process(delta: float) -> void:
	var lying: bool = player.state in [Player.State.KNOCKED_DOWN, Player.State.LUNGE, Player.State.FLOP]
	var blend: float = 1.0 - exp(-RECOVER_RATE * delta)
	rotation.x = lerp_angle(rotation.x, -PI * 0.5 if lying else 0.0, blend)
	position.y = lerpf(position.y, 0.3 if lying else 0.0, blend)
	if player.state == Player.State.KNOCKED_DOWN:
		return
	var flat: Vector2 = Vector2(player.velocity.x, player.velocity.z)
	if not is_nan(face_yaw):
		rotation.y = lerp_angle(rotation.y, face_yaw, 1.0 - exp(-TURN_RATE * 2.0 * delta))
	elif flat.length() > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.y), 1.0 - exp(-TURN_RATE * delta))
