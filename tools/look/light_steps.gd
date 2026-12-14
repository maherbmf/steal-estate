# The steps of light_test.gd.
extends Node

const VARIANTS: Array[String] = ["now"]


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.practice()
	await get_tree().create_timer(2.0).timeout
	Game.start_match()
	await get_tree().create_timer(5.5).timeout
	var view: MatchView = Game.view
	var slot: int = view.session.me()["slot"]
	var screen: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)


	for variant: String in VARIANTS:
		for place: Array in [["street", view.layout.gate_r + 10.0, 0.0], ["gate", view.layout.gate_r - 3.0, PI]]:
			var at: Vector3 = view.layout.on_street(slot, place[1], 1.0)
			view.player.teleport(at + Vector3.UP * 0.1)
			view.camera.yaw = atan2(-at.x, -at.z) + PI + float(place[2])
			view.camera.pitch = -0.08
			await get_tree().create_timer(2.5).timeout
			var sum: float = 0.0
			for _frame: int in 60:
				await get_tree().process_frame
				sum += RenderingServer.viewport_get_measured_render_time_gpu(screen)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://build/look/light_%s_%s.jpg" % [place[0], variant], 0.9)
			print("LIGHT %s %s: %.1f ms" % [variant, place[0], sum / 60.0])
	get_tree().quit()
