# A short list to choose a rival or one of your buildings; click or press its number.
class_name Picker
extends Node

signal closed

var _options: Array = []
var _chosen: Callable


func open(title: String, options: Array, chosen: Callable) -> void:
	_options = options
	_chosen = chosen
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var column: VBoxContainer = UiKit.centered(self, 4)
	column.custom_minimum_size.x = 640
	UiKit.dim(column)
	UiKit.ribbon(column, title, Tokens.LOOT_GOLD, 44)
	for index: int in options.size():
		var option: Button = UiKit.button(column, "%d   %s" % [index + 1, options[index][0]], _pick.bind(index))
		UiKit.Style.paint_button(option, Color.WHITE)
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if index == 0:
			option.grab_focus.call_deferred()
	UiKit.Style.paint_button(UiKit.button(column, tr("MENU_CANCEL"), _close), Tokens.ALARM_RED)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed():
		var index: int = (event as InputEventKey).physical_keycode - KEY_1
		if index >= 0 and index < mini(_options.size(), 9):
			get_viewport().set_input_as_handled()
			_pick(index)
	elif event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close()


func _pick(index: int) -> void:
	_chosen.call(_options[index][1])
	_close()


func _close() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	queue_free()
