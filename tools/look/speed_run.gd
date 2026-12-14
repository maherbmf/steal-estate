# The measuring itself, see speed.gd.
extends Node

const SECONDS: float = 12.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_measure.call_deferred()


func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	if OS.get_cmdline_user_args().has("--low") or OS.get_cmdline_user_args().has("--medium"):
		Settings.set_value("video", "quality", "low" if OS.get_cmdline_user_args().has("--low") else "medium")
	Game.practice()
	await get_tree().create_timer(2.0).timeout
	Game.start_match()
	await get_tree().create_timer(6.0).timeout
	var screen: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	var view: MatchView = Game.view
	var slot: int = view.session.me()["slot"]
	for place: Array in [["square", 0.0], ["gate", view.layout.gate_r], ["street", view.layout.gate_r + 12.0]]:
		var at: Vector3 = view.layout.on_street(slot, maxf(place[1], 9.0), 0.0)
		view.player.teleport(at + Vector3.UP * 0.1)
		await get_tree().create_timer(0.6).timeout
		var times: PackedFloat32Array = []
		var card: float = 0.0
		var draw: float = 0.0
		var logic: float = 0.0
		var spent: float = 0.0
		while spent < SECONDS:
			await get_tree().process_frame
			var frame: float = get_process_delta_time()
			spent += frame
			view.camera.yaw += frame * TAU / SECONDS
			times.append(frame * 1000.0)
			card += RenderingServer.viewport_get_measured_render_time_gpu(screen)
			draw += RenderingServer.viewport_get_measured_render_time_cpu(screen) + RenderingServer.get_frame_setup_time_cpu()
			logic += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		times.sort()
		var slow: float = times[int(times.size() * 0.99)]
		print("SPEED %s: %.0f fps, slowest 1%% %.0f fps | card %.1f ms, drawing calls %.1f ms, code %.1f ms" % [place[0],
				times.size() / spent, 1000.0 / slow, card / times.size(), draw / times.size(), logic / times.size()])
	get_tree().quit()
