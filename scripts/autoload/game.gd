# App state machine: boot, menu, lobby, match, results, and the scene changes between them.
# Local to each machine; match state itself will be host-owned.
extends Node

enum State { BOOT, MENU, LOBBY, MATCH, RESULTS, TEST_LEVEL }

signal state_changed(state: State)

const TEST_LEVEL_SCENE: String = "res://scenes/world/test_level.tscn"

var state: State = State.BOOT


func _ready() -> void:
	get_window().title = tr("GAME_TITLE")


func open_test_level() -> void:
	_set_state(State.TEST_LEVEL)
	get_tree().change_scene_to_file.call_deferred(TEST_LEVEL_SCENE)


func _set_state(new_state: State) -> void:
	state = new_state
	Log.info("Game state: %s" % State.keys()[new_state])
	state_changed.emit(new_state)
