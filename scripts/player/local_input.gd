# Reads keyboard, mouse and gamepad into the player's PlayerInput. Local only.
class_name LocalInput
extends Node

@export var player: Player
@export var camera: CameraRig

## False while a menu is open.
var enabled: bool = true

## Hold-to-toggle: a press latches the button, so it need not be kept down.
var _sprint_on: bool = false
var _interact_on: bool = false
var _interact_s: float = 0.0
var _interact_started: bool = false
var _discard_left_s: float = 0.0


func _input(event: InputEvent) -> void:
	if not enabled or event is InputEventAction:
		return
	if _toggles("toggle_interact"):
		if event.is_action_pressed(&"interact") and _interact_on:
			get_viewport().set_input_as_handled()
			_release_interact()
		elif event.is_action_pressed(&"interact") and not _in_safe():
			_interact_on = true
			_interact_started = false
			_interact_s = 0.0
		elif event.is_action_released(&"interact") and _interact_on:
			get_viewport().set_input_as_handled()
	if _toggles("toggle_discard") and not _in_safe():
		if event.is_action_pressed(&"discard"):
			if _discard_left_s > 0.0:
				_release_discard()
			else:
				# Long enough for the half-second hold the discard asks for.
				_discard_left_s = 0.7
				Input.action_press(&"discard")


func _exit_tree() -> void:
	if _discard_left_s > 0.0:
		_release_discard()


func _physics_process(delta: float) -> void:
	_tick_latches(delta)
	if not enabled:
		_sprint_on = false
		player.input.clear()
		return
	player.input.move = Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward")
	player.input.yaw = camera.yaw
	if _toggles("toggle_sprint"):
		if Input.is_action_just_pressed(&"sprint"):
			_sprint_on = not _sprint_on
		elif player.input.move == Vector2.ZERO:
			_sprint_on = false
		player.input.sprint = _sprint_on
	else:
		player.input.sprint = Input.is_action_pressed(&"sprint")
	if Input.is_action_just_pressed(&"jump"):
		player.input.jump_pressed = true


func _tick_latches(delta: float) -> void:
	if _discard_left_s > 0.0:
		_discard_left_s -= delta
		if _discard_left_s <= 0.0 or not enabled:
			_release_discard()
		else:
			Input.action_press(&"discard")
	if not _interact_on:
		return
	_interact_s += delta
	var actions: ActionController = _actions()
	if actions == null or not enabled or _in_safe():
		_interact_on = false
		return
	# Let go once the held action is over, or if none ever started.
	var busy: bool = not actions.session.me().get("action", {}).is_empty()
	_interact_started = _interact_started or busy
	if not busy and (_interact_started or _interact_s > 0.6 + Net.rtt):
		_release_interact()


func _release_interact() -> void:
	_interact_on = false
	var release: InputEventAction = InputEventAction.new()
	release.action = &"interact"
	release.pressed = false
	Input.parse_input_event(release)


func _release_discard() -> void:
	_discard_left_s = 0.0
	Input.action_release(&"discard")


func _toggles(key: String) -> bool:
	return bool(Settings.get_value("accessibility", key, false))


## The match's card controls, or null on the test floor.
func _actions() -> ActionController:
	var parent: Node = get_parent()
	return parent.get("actions") as ActionController if parent != null else null


func _in_safe() -> bool:
	var actions: ActionController = _actions()
	return actions != null and not actions.session.mine.get("safe", {}).is_empty()
