# The real bindings: injected key events must reach the player, the F1 panel and the pause menu.
extends TestCase

var level: Node


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	if is_instance_valid(level):
		level.queue_free()
		await tree.physics_frame


func test_w_shift_and_space_move_the_player() -> void:
	var player: Player = await _open_level()
	var start: Vector3 = player.global_position
	await _key(KEY_W, true)
	await _key(KEY_SHIFT, true)
	await _ticks(30)
	equal(player.state, Player.State.SPRINT, "W + Shift sprints")
	check(player.global_position.z < start.z - 3.0, "W moves away from the camera")
	await _key(KEY_W, false)
	await _key(KEY_SHIFT, false)
	await _ticks(20)
	await _key(KEY_SPACE, true)
	await _ticks(10)
	equal(player.state, Player.State.JUMP, "Space jumps")
	await _key(KEY_SPACE, false)


func test_f1_opens_the_panel_and_escape_pauses() -> void:
	var player: Player = await _open_level()
	var panel: Control = level.get_node("Tuning/Panel")
	await _key(KEY_F1, true)
	await _key(KEY_F1, false)
	check(panel.visible, "F1 opens the tuning panel")
	await _key(KEY_ESCAPE, true)
	await _key(KEY_ESCAPE, false)
	check((level.get_node("Pause/Center") as Control).visible, "Esc opens the pause menu")
	await _key(KEY_W, true)
	await _ticks(10)
	check(player.velocity.length() < 0.1, "no movement while paused")
	await _key(KEY_W, false)


func _open_level() -> Player:
	level = (load("res://scenes/world/test_level.tscn") as PackedScene).instantiate()
	tree.root.add_child(level)
	await _ticks(20)
	return level.get_node("Player") as Player


func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame


func _ticks(count: int) -> void:
	for tick: int in count:
		await tree.physics_frame


func test_lag_simulator_keeps_reliable_messages_in_order() -> void:
	var queue: LagQueue = LagQueue.new()
	queue.latency_ms = 250.0
	queue.jitter_ms = 80.0
	queue.loss = 0.2
	var got: Array[int] = []
	for number: int in 400:
		queue.push(number * 2.0, "out2", true, got.append.bind(number))
		queue.poll(number * 2.0)
	queue.poll(1000000.0)
	equal(got.size(), 400, "a reliable message was lost")
	var sorted: Array[int] = got.duplicate()
	sorted.sort()
	equal(got, sorted, "reliable messages arrived out of order")
