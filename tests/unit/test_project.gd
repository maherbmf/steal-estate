# Project-wide checks: scripts compile, strings and rules load.
extends TestCase


func test_every_script_compiles() -> void:
	for path: String in _scripts("res://scripts") + _scripts("res://tests"):
		var script: GDScript = load(path) as GDScript
		check(script != null and script.can_instantiate(), "does not compile: " + path)


func test_title_comes_from_strings() -> void:
	equal(TranslationServer.translate("GAME_TITLE"), &"Steal Estate", "title")
	equal(ProjectSettings.get_setting("application/config/name"), "Steal Estate", "app name")


func test_every_input_action_has_keyboard_and_gamepad() -> void:
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_") or String(action).begins_with("debug_"):
			continue
		var keyboard: bool = false
		var gamepad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			keyboard = keyboard or event is InputEventKey or event is InputEventMouse
			gamepad = gamepad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		# Card slots 1-7 are picked with bumpers on a gamepad (card_next / card_prev).
		if not String(action).begins_with("card_slot_"):
			check(gamepad, "no gamepad binding: " + action)
		# Looking with the mouse is read from mouse motion, not from an action.
		if not String(action).begins_with("look_"):
			check(keyboard, "no keyboard or mouse binding: " + action)


func _scripts(dir: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_scripts(dir.path_join(sub)))
	return found
