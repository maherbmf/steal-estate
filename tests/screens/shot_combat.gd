# A practice match with three stand-in rivals, saving views of the guns and the combat HUD to
# build/shots. godot --path . --resolution 1920x1080 --script res://tests/screens/shot_combat.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var game: Node = root.get_node("Game")
	await _frames(5)
	game.call("practice")
	await _frames(30)
	var host: Node = game.get("host")
	var roster: Dictionary = host.get("roster")
	var mine: int = roster.keys()[0]
	roster[mine]["character"] = "ching"
	var others: Array = ["oinkers", "vaultie", "sackett"]
	for index: int in 3:
		roster[91 + index] = {"name": "Rival %d" % (index + 1), "token": "r%d" % index,
				"character": others[index], "pocket": "crowbar", "look": {}, "sid": 0}
	game.call("start_match")
	await _frames(420)
	while game.get("session").call("phase") < 2:
		await _frames(30)
	await _frames(300)
	var view: Node3D = game.get("view")
	var player: CharacterBody3D = view.get("player")
	var camera: Node3D = view.get("camera")
	var sim: RefCounted = host.get("sim")
	var players: Dictionary = sim.get("players")
	var here: Vector3 = Vector3(3, 0, 34)
	players[mine].set("pos", here)
	player.call("teleport", here + Vector3.UP * 0.1)
	camera.set("yaw", 0.0)
	camera.set("pitch", -0.12)
	for index: int in 3:
		players[91 + index].set("pos", here + Vector3(-2.6 + index * 2.6, 0, -6.0))
		players[91 + index].set("yaw", PI + 0.5 - index * 0.5)
	await _frames(90)
	await _shot("combat_guns")
	Input.action_press(&"aim")
	await _frames(40)
	var gunplay: Node = view.get("gunplay")
	for shot: int in 3:
		gunplay.call("shoot")
		await _frames(3 if shot == 2 else 45)
	await _shot("combat_aim_fire")
	Input.action_release(&"aim")
	players[92].set("health", 1.0)
	players[91].set("health", 40.0)
	for tick: int in 4:
		camera.set("yaw", 0.0)
		gunplay.call("shoot")
		await _frames(45)
	await _shot("combat_kill_feed")
	load("res://scripts/systems/combat.gd").call("damage", sim, players[mine], 500.0, 91, "oinkers")
	await _frames(60)
	await _shot("combat_dead")
	load("res://scripts/systems/flow.gd").call("_finish", sim, mine, "time")
	await _frames(400)
	await _shot("combat_results")
	quit()


func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % file)
