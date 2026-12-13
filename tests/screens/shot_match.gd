# Plays a practice match with a real renderer, saves views to build/shots and reports speed.
# godot --path . --resolution 1920x1080 --script res://tests/screens/shot_match.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var game: Node = root.get_node("Game")
	await _frames(5)
	game.call("practice")
	await _frames(30)
	game.call("start_match")
	await _frames(420)
	await _shot("match_start")
	var view: Node3D = game.get("view")
	var player: CharacterBody3D = view.get("player")
	var camera: Node3D = view.get("camera")
	var layout: RefCounted = view.get("layout")
	var door: Vector3 = layout.get("buildings").values()[0]["door"]
	var face: Vector3 = layout.get("buildings").values()[0]["face"]
	# Practice only: the host is this process, so it can be told where the player stands.
	var sim: RefCounted = game.get("host").get("sim")
	for spot: Array in [["match_door", door + face * 4.0, atan2(face.x, face.z)],
			["match_plaza", Vector3(8, 0, 34), 0.3]]:
		sim.get("players").values()[0].set("pos", spot[1])
		player.call("teleport", (spot[1] as Vector3) + Vector3.UP * 0.1)
		camera.set("yaw", spot[2])
		await _frames(90)
		await _shot(spot[0])
	var feedback_frames: int = 240
	var started: int = Time.get_ticks_usec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _frames(feedback_frames)
	print("AVERAGE_FPS %.0f draws=%d tris=%d gpu=%s" % [feedback_frames * 1000000.0 / (Time.get_ticks_usec() - started),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_video_adapter_name()])
	quit()


func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/%s.png" % file)
