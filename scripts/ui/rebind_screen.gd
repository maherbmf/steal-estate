# Change keys and gamepad buttons: one row per action, a slot for each device. Press a slot,
# then the new button. Taking a button that another action uses swaps the two. Local only.
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const Bindings := preload("res://scripts/ui/bindings.gd")
const WAIT_S: float = 5.0
const NAME_WIDE: float = 420.0
const SLOT_WIDE: float = 380.0
const PAD_NAMES: Array[String] = ["A", "B", "X", "Y", "Back", "Guide", "Start", "L3", "R3",
		"LB", "RB", "D-Up", "D-Down", "D-Left", "D-Right"]
const AXIS_NAMES: Dictionary = {"0:-1": "L stick ←", "0:1": "L stick →", "1:-1": "L stick ↑",
		"1:1": "L stick ↓", "2:-1": "R stick ←", "2:1": "R stick →",
		"3:-1": "R stick ↑", "3:1": "R stick ↓", "4:1": "LT", "5:1": "RT"}

signal closed

## [action, pad, button] for every slot.
var _slots: Array = []
var _waiting: Array = []
var _left_s: float = 0.0
var _prompt: VBoxContainer


func _ready() -> void:
	var column: VBoxContainer = UiKit.centered(self, 11)
	column.add_theme_constant_override(&"separation", 16)
	UiKit.dim(column)
	var head: HBoxContainer = _row(column)
	_cell(head, "", NAME_WIDE)
	_cell(head, tr("BIND_KEYS"), SLOT_WIDE)
	_cell(head, tr("BIND_PAD"), SLOT_WIDE)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(NAME_WIDE + SLOT_WIDE * 2.0 + 100.0, 640)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 14)
	scroll.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 18)
	margin.add_child(list)
	for action: StringName in Bindings.ACTIONS:
		var row: HBoxContainer = _row(list)
		var word: String = tr(Bindings.ACTIONS[action])
		if String(action).begins_with("card_slot_"):
			word += " " + String(action).get_slice("_", 2)
		_cell(row, word, NAME_WIDE)
		_slot(row, action, false)
		_slot(row, action, true)
	var bottom: HBoxContainer = _row(column)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	var reset: Button = UiKit.button(bottom, tr("BIND_RESET"), _reset, UiKit.SMALL)
	reset.custom_minimum_size.x = 300
	var back: Button = UiKit.button(bottom, tr("MENU_BACK"), close, UiKit.SMALL)
	Picto.on_button(back, "back")
	back.custom_minimum_size.x = 300
	_prompt = UiKit.centered(self, 12)
	UiKit.dim(_prompt)
	UiKit.label(_prompt, tr("BIND_PRESS"), UiKit.TITLE, Tokens.INK)
	_show_prompt(false)
	_refresh()
	(_slots[0][2] as Button).grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	Picto.watch(event)
	if not _waiting.is_empty():
		get_viewport().set_input_as_handled()
		_capture(event)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if not _waiting.is_empty():
		_left_s -= delta
		if _left_s <= 0.0:
			_finish()


func close() -> void:
	closed.emit()
	queue_free()


## Escape, or the gamepad's Back button, gives up.
func _capture(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) \
			or (button != null and button.button_index == JOY_BUTTON_BACK):
		_finish()
		return
	var pad: bool = _waiting[1]
	if Bindings.is_pad(event) != pad:
		return
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null and absf(motion.axis_value) < 0.6:
		return
	if not (key != null or button != null or motion != null or event is InputEventMouseButton):
		return
	# Pause on a button that menus use to choose things would shut every menu.
	if _waiting[0] == &"pause" and Bindings.encode(event) in ["j:0", "m:1",
			"k:%d" % KEY_ENTER, "k:%d" % KEY_SPACE]:
		return
	Bindings.assign(_waiting[0], event)
	_finish()


func _start(action: StringName, pad: bool, button: Button) -> void:
	_waiting = [action, pad, button]
	_left_s = WAIT_S
	button.release_focus()
	_show_prompt(true)


func _finish() -> void:
	var button: Button = _waiting[2]
	_waiting = []
	_show_prompt(false)
	_refresh()
	button.grab_focus()


func _reset() -> void:
	Bindings.reset_all()
	_refresh()


func _show_prompt(on: bool) -> void:
	(_prompt.get_parent().get_parent().get_parent() as CanvasLayer).visible = on


func _refresh() -> void:
	for slot: Array in _slots:
		var names: Array[String] = []
		for event: InputEvent in Bindings.events(slot[0], slot[1]):
			var word: String = _name_of(event)
			if not names.has(word):
				names.append(word)
		(slot[2] as Button).text = tr("BIND_NONE") if names.is_empty() else " / ".join(names)


func _name_of(event: InputEvent) -> String:
	if event is InputEventKey:
		var code: int = (event as InputEventKey).physical_keycode
		return "Esc" if code == KEY_ESCAPE else OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		var index: int = (event as InputEventMouseButton).button_index
		var keys: Dictionary = {1: "BIND_MOUSE_L", 2: "BIND_MOUSE_R", 3: "BIND_MOUSE_M",
				4: "BIND_WHEEL_UP", 5: "BIND_WHEEL_DOWN"}
		return tr(keys[index]) if keys.has(index) else tr("BIND_MOUSE_N") % index
	if event is InputEventJoypadButton:
		var pressed: int = (event as InputEventJoypadButton).button_index
		return PAD_NAMES[pressed] if pressed < PAD_NAMES.size() else "B%d" % pressed
	var code_text: String = Bindings.encode(event).trim_prefix("a:")
	return AXIS_NAMES.get(code_text, code_text)


func _row(parent: Node) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	parent.add_child(row)
	return row


func _cell(row: HBoxContainer, text: String, wide: float) -> void:
	var label: Label = UiKit.label(row, text, UiKit.SMALL, Tokens.INK)
	label.custom_minimum_size.x = wide


## Cards are keyboard only by default and looking is stick only, but any slot can be filled.
func _slot(row: HBoxContainer, action: StringName, pad: bool) -> void:
	var button: Button = UiKit.button(row, "", func() -> void: pass, UiKit.SMALL)
	button.custom_minimum_size.x = SLOT_WIDE
	button.clip_text = true
	button.pressed.connect(_start.bind(action, pad, button))
	_slots.append([action, pad, button])
