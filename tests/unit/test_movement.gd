# Drives a real Player with scripted input (the same PlayerInput the controls fill) and measures it.
extends TestCase

const DT: float = 1.0 / 60.0

var world: Node3D
var player: Player


func after_each() -> void:
	if is_instance_valid(world):
		world.queue_free()
		await tree.physics_frame


func test_run_and_sprint_speed() -> void:
	await _setup()
	for sprint: bool in [false, true]:
		player.teleport(Vector3(0, 0.02, 40))
		await _ticks(10)
		player.input.move = Vector2(0, 1)
		player.input.sprint = sprint
		await _ticks(60)
		var start: Vector3 = player.global_position
		await _ticks(120)
		var speed: float = start.distance_to(player.global_position) / (120 * DT)
		var wanted: float = 8.5 if sprint else 6.0
		near(speed, wanted, wanted * 0.03, "sprint speed" if sprint else "run speed")
		player.input.clear()


func test_reaches_speed_and_stops_quickly() -> void:
	await _setup()
	player.input.move = Vector2(0, 1)
	await _ticks(10) # 0.15 s is 9 ticks, plus one of scheduling
	near(_flat_speed(), 6.0, 0.1, "full speed after 0.15 s")
	player.input.move = Vector2.ZERO
	await _ticks(7) # 0.1 s
	near(_flat_speed(), 0.0, 0.1, "stopped after 0.1 s")


func test_jump_height() -> void:
	await _setup()
	var floor_y: float = player.global_position.y
	var peak: float = floor_y
	player.input.jump_pressed = true
	for tick: int in 60:
		await tree.physics_frame
		peak = maxf(peak, player.global_position.y)
	near(peak - floor_y, 1.4, 0.05, "jump apex")
	near(player.global_position.y, floor_y, 0.05, "lands again")


func test_cannot_jump_again_in_the_air() -> void:
	await _setup()
	player.input.jump_pressed = true
	await _ticks(20)
	player.input.jump_pressed = true
	var peak: float = 0.0
	for tick: int in 60:
		await tree.physics_frame
		peak = maxf(peak, player.global_position.y)
	check(peak < 1.5, "a second jump added height: %.2f" % peak)


func test_climbs_low_ledges_only() -> void:
	for height: float in [0.5, 1.0, 1.6, 2.0]:
		for jumping: bool in [false, true]:
			await _setup()
			GreyBox.box(world, Vector3(0, height * 0.5, -5), Vector3(6, height, 6), Color.WHITE)
			await _ticks(2)
			player.input.move = Vector2(0, 1)
			var highest: float = 0.0
			for tick: int in 50:
				if jumping and tick == 12:
					player.input.jump_pressed = true
				await tree.physics_frame
				if player.is_on_floor():
					highest = maxf(highest, player.global_position.y)
			var how: String = "%.1f m ledge, %s" % [height, "jumping" if jumping else "walking"]
			if height <= 1.6:
				near(highest, height, 0.1, "should end up on the " + how)
			else:
				check(highest < 0.5, "should not climb the " + how)
			await after_each()


func test_no_climb_without_head_room() -> void:
	await _setup()
	GreyBox.box(world, Vector3(0, 0.5, -4), Vector3(6, 1, 4), Color.WHITE)
	GreyBox.box(world, Vector3(0, 2.4, -4), Vector3(6, 0.4, 4), Color.WHITE)
	player.input.move = Vector2(0, 1)
	await _ticks(90)
	check(player.global_position.y < 0.5, "climbed into a gap too small to stand in")


func test_walks_up_a_ramp() -> void:
	await _setup()
	# 30 degree slab whose top face starts at floor level.
	var angle: float = deg_to_rad(30.0)
	var center: Vector3 = Vector3(0, sin(angle) * 4.0 - cos(angle) * 0.2,
			-3.0 - cos(angle) * 4.0 - sin(angle) * 0.2)
	GreyBox.box(world, center, Vector3(4, 0.4, 8), Color.WHITE, Vector3(angle, 0, 0))
	player.input.move = Vector2(0, 1)
	await _ticks(90)
	check(player.global_position.y > 2.0, "did not climb the ramp: y = %.2f" % player.global_position.y)
	equal(player.state, Player.State.RUN, "still running on the ramp")


func test_stamina_runs_out_and_returns() -> void:
	var stamina: Stamina = Stamina.new(5.0)
	var sprinted_s: float = 0.0
	for tick: int in 360:
		if stamina.tick(DT, true, 5.0, 3.0, 1.0, 0.5):
			sprinted_s += DT
		if stamina.left_s <= 0.0:
			break
	near(sprinted_s, 5.0, 0.05, "sprint lasts 5 s")
	for tick: int in 58:
		stamina.tick(DT, false, 5.0, 3.0, 1.0, 0.5)
	near(stamina.left_s, 0.0, 0.001, "nothing returns during the 1 s delay")
	for tick: int in 184:
		stamina.tick(DT, false, 5.0, 3.0, 1.0, 0.5)
	near(stamina.left_s, 5.0, 0.001, "full 3 s after the delay")


func test_test_level_loads() -> void:
	var level: Node = (load(Game.TEST_LEVEL_SCENE) as PackedScene).instantiate()
	tree.root.add_child(level)
	world = level as Node3D
	await _ticks(30)
	var standing: Player = level.get_node("Player") as Player
	check(standing.is_on_floor(), "player stands on the floor")
	near((level.get_node("CameraRig/Shoulder/Arm/Camera") as Camera3D).fov, 75.0, 0.1, "camera FOV")


func _setup() -> void:
	world = Node3D.new()
	tree.root.add_child(world)
	GreyBox.box(world, Vector3(0, -0.5, 0), Vector3(100, 1, 100), Color.WHITE)
	player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	player.position = Vector3(0, 0.02, 0)
	world.add_child(player)
	await _ticks(10)


func _ticks(count: int) -> void:
	for tick: int in count:
		await tree.physics_frame


func _flat_speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()
