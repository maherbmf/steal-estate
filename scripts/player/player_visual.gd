# Cosmetic only: turns the body to face travel and tumbles it when knocked down. The run cycle,
# lean and squash live in the character's own rig (scripts/art/character_rig.gd), which other
# players' avatars share. Never touches collision (spec 4.11). Local.
extends Node3D

const TURN_RATE: float = 18.0
const RECOVER_RATE: float = 14.0

@export var player: Player

## Set while aiming or shooting: the body faces the camera instead of the way it runs.
var face_yaw: float = NAN


func _process(delta: float) -> void:
	var blend: float = 1.0 - exp(-RECOVER_RATE * delta)
	if player.state == Player.State.KNOCKED_DOWN:
		# A cosmetic tumble; collision stays upright (spec 4.11).
		rotation.x = lerp_angle(rotation.x, -PI * 0.5, blend)
		position.y = 0.3
		return
	var flat: Vector2 = Vector2(player.velocity.x, player.velocity.z)
	if not is_nan(face_yaw):
		rotation.y = lerp_angle(rotation.y, face_yaw, 1.0 - exp(-TURN_RATE * 2.0 * delta))
	elif flat.length() > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.y), 1.0 - exp(-TURN_RATE * delta))
	rotation.x = lerp_angle(rotation.x, 0.0, blend)
	position.y = 0.0
