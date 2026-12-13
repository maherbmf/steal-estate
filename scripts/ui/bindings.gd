# Key and gamepad button remapping on top of InputMap: stored in Settings, applied at start.
# Each action has two slots, keyboard/mouse and gamepad. Local only.
extends RefCounted

const SECTION: String = "bindings"
## Action -> its name in the strings file. Debug keys are left out.
const ACTIONS: Dictionary = {
	&"move_forward": "BIND_FORWARD", &"move_back": "BIND_BACK", &"move_left": "BIND_LEFT",
	&"move_right": "BIND_RIGHT", &"jump": "BIND_JUMP", &"sprint": "BIND_SPRINT",
	&"interact": "BIND_INTERACT", &"tackle": "BIND_TACKLE", &"play_card": "BIND_PLAY",
	&"shoot": "BIND_SHOOT", &"aim": "BIND_AIM", &"reload": "BIND_RELOAD",
	&"discard": "BIND_DISCARD", &"ping": "BIND_PING", &"card_prev": "BIND_PREV",
	&"card_next": "BIND_NEXT", &"pick_left": "BIND_PICK_LEFT", &"pick_right": "BIND_PICK_RIGHT",
	&"card_slot_1": "BIND_CARD", &"card_slot_2": "BIND_CARD", &"card_slot_3": "BIND_CARD",
	&"card_slot_4": "BIND_CARD", &"card_slot_5": "BIND_CARD", &"card_slot_6": "BIND_CARD",
	&"card_slot_7": "BIND_CARD", &"look_up": "BIND_LOOK_UP", &"look_down": "BIND_LOOK_DOWN",
	&"look_left": "BIND_LOOK_LEFT", &"look_right": "BIND_LOOK_RIGHT", &"pause": "BIND_PAUSE",
}

## The project's own events, taken before anything saved is applied.
static var _defaults: Dictionary = {}


static func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## A short text form for the settings file.
static func encode(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event
		return "k:%d" % (key.physical_keycode if key.physical_keycode != 0 else key.keycode)
	if event is InputEventMouseButton:
		return "m:%d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		return "j:%d" % (event as InputEventJoypadButton).button_index
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		return "a:%d:%d" % [motion.axis, 1 if motion.axis_value > 0.0 else -1]
	return ""


static func decode(text: String) -> InputEvent:
	var parts: PackedStringArray = text.split(":")
	if parts.size() < 2:
		return null
	var code: int = parts[1].to_int()
	match parts[0]:
		"k":
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = code as Key
			return key
		"m":
			var mouse: InputEventMouseButton = InputEventMouseButton.new()
			mouse.button_index = code as MouseButton
			mouse.device = -1
			return mouse
		"j":
			var button: InputEventJoypadButton = InputEventJoypadButton.new()
			button.button_index = code as JoyButton
			button.device = -1
			return button
		"a":
			var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
			motion.axis = code as JoyAxis
			motion.axis_value = 1.0 if parts.size() < 3 or parts[2].to_int() > 0 else -1.0
			motion.device = -1
			return motion
	return null


## The events of one action that belong to the keyboard/mouse or to the gamepad.
static func events(action: StringName, pad: bool) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if is_pad(event) == pad:
			found.append(event)
	return found


## Called once at start with the saved file.
static func load_saved(config: ConfigFile) -> void:
	# Godot's own accept and cancel have no gamepad button, so no menu could be used with one.
	for pair: Array in [[&"ui_accept", "j:%d" % JOY_BUTTON_A], [&"ui_cancel", "j:%d" % JOY_BUTTON_B]]:
		if events(pair[0], true).is_empty():
			InputMap.action_add_event(pair[0], decode(pair[1]))
	for action: StringName in ACTIONS:
		if not _defaults.has(action):
			_defaults[action] = InputMap.action_get_events(action).duplicate()
		if not config.has_section_key(SECTION, action):
			continue
		var saved: Variant = config.get_value(SECTION, action)
		if not saved is Array:
			continue
		InputMap.action_erase_events(action)
		for text: Variant in saved as Array:
			var event: InputEvent = decode(str(text))
			if event != null:
				InputMap.action_add_event(action, event)


## Puts one event in an action's slot. An action that already had it takes the old one instead,
## so nothing ends up doubled or lost.
static func assign(action: StringName, event: InputEvent) -> void:
	var pad: bool = is_pad(event)
	var code: String = encode(event)
	var old: Array[InputEvent] = events(action, pad)
	if old.any(func(e: InputEvent) -> bool: return encode(e) == code):
		old = [event]
	for other: StringName in ACTIONS:
		if other == action:
			continue
		var theirs: Array[InputEvent] = events(other, pad)
		if not theirs.any(func(e: InputEvent) -> bool: return encode(e) == code):
			continue
		var kept: Array[InputEvent] = []
		for e: InputEvent in theirs:
			if encode(e) != code:
				kept.append(e)
		if kept.is_empty():
			kept = old.duplicate()
		_replace(other, pad, kept)
	_replace(action, pad, [decode(code)])


static func reset_all() -> void:
	for action: StringName in _defaults:
		InputMap.action_erase_events(action)
		for event: InputEvent in _defaults[action] as Array:
			InputMap.action_add_event(action, event)
	Settings.clear_section(SECTION)


static func _replace(action: StringName, pad: bool, with: Array[InputEvent]) -> void:
	for event: InputEvent in events(action, pad):
		InputMap.action_erase_event(action, event)
	for event: InputEvent in with:
		InputMap.action_add_event(action, event)
	var saved: Array[String] = []
	for event: InputEvent in InputMap.action_get_events(action):
		saved.append(encode(event))
	Settings.set_value(SECTION, action, saved)
