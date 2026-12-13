# Writes the input map into project.godot. Run again after changing bindings:
# godot --headless --path . --script res://tools/setup/make_project_settings.gd
extends SceneTree


func _initialize() -> void:
	var stick: float = 0.2
	_action("move_forward", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)], stick)
	_action("move_back", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)], stick)
	_action("move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)], stick)
	_action("move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)], stick)
	_action("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)], stick)
	_action("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)], stick)
	_action("look_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)], stick)
	_action("look_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)], stick)
	_action("jump", [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_action("sprint", [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_action("tackle", [_key(KEY_F), _mouse(MOUSE_BUTTON_RIGHT), _button(JOY_BUTTON_X)])
	_action("interact", [_key(KEY_E), _button(JOY_BUTTON_Y)])
	_action("play_card", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_action("discard", [_key(KEY_Q), _button(JOY_BUTTON_B)])
	_action("ping", [_key(KEY_G), _mouse(MOUSE_BUTTON_MIDDLE), _button(JOY_BUTTON_DPAD_UP)])
	_action("card_next", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_action("card_prev", [_mouse(MOUSE_BUTTON_WHEEL_UP), _button(JOY_BUTTON_LEFT_SHOULDER)])
	for slot: int in 7:
		_action("card_slot_%d" % (slot + 1), [_key(KEY_1 + slot)])
	_action("pause", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_action("debug_tuning", [_key(KEY_F1)])
	_action("debug_lag", [_key(KEY_F3)])
	_action("debug_net", [_key(KEY_F4)])
	ProjectSettings.save()
	quit()


func _action(action: String, events: Array, deadzone: float = 0.5) -> void:
	ProjectSettings.set_setting("input/" + action, {"deadzone": deadzone, "events": events})


func _key(code: int) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code as Key
	return event


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.device = -1
	return event


func _button(button: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1
	return event


func _axis(axis: JoyAxis, direction: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = direction
	event.device = -1
	return event
