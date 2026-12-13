# Reads keyboard, mouse and gamepad into the player's PlayerInput. Local only.
class_name LocalInput
extends Node

@export var player: Player
@export var camera: CameraRig

## False while a menu is open.
var enabled: bool = true


func _physics_process(_delta: float) -> void:
	if not enabled:
		player.input.clear()
		return
	player.input.move = Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward")
	player.input.yaw = camera.yaw
	player.input.sprint = Input.is_action_pressed(&"sprint")
	if Input.is_action_just_pressed(&"jump"):
		player.input.jump_pressed = true
