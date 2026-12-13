# One physics tick of intent. The real controls and test pilots fill the same object,
# so both exercise the same movement code. Owned by whoever controls the character.
class_name PlayerInput
extends RefCounted

## x = right, y = forward, relative to yaw. Length up to 1.
var move: Vector2 = Vector2.ZERO
## Direction the camera faces, in radians.
var yaw: float = 0.0
var sprint: bool = false
## Set true on the press; the player clears it once used.
var jump_pressed: bool = false


func direction() -> Vector3:
	var flat: Vector2 = move.limit_length(1.0)
	return Basis(Vector3.UP, yaw) * Vector3(flat.x, 0.0, -flat.y)


func clear() -> void:
	move = Vector2.ZERO
	sprint = false
	jump_pressed = false
