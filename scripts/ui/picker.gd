# A short list to choose a rival or one of your buildings; click or press its number.
class_name Picker
extends Node

const Picto := preload("res://scripts/ui/picto.gd")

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
	# The question in pictures where it is one we know.
	var asked: Array = []
	if title == tr("PICK_RIVAL"):
		asked = ["collector", ">", "rival", "=?"]
	elif title == tr("PICK_BUILDING"):
		asked = ["deed", "swap_meet", "rival", "=?"]
	if asked.is_empty():
		UiKit.ribbon(column, title, Tokens.LOOT_GOLD, 44)
	else:
		var heading: HBoxContainer = Picto.strip(column, asked, 96.0)
		heading.tooltip_text = title
		heading.mouse_filter = Control.MOUSE_FILTER_PASS
	var mark: String = "rival" if title == tr("PICK_RIVAL") else "deed"
	for index: int in options.size():
		var option: Button = UiKit.button(column, "%d   %s" % [index + 1, options[index][0]], _pick.bind(index))
		UiKit.Style.paint_button(option, Color.WHITE)
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Picto.on_button(option, mark)
		if index == 0:
			option.grab_focus.call_deferred()
	var cancel: Button = UiKit.button(column, tr("MENU_CANCEL"), _close)
	UiKit.Style.paint_button(Picto.on_button(cancel, "back"), Tokens.ALARM_RED)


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
