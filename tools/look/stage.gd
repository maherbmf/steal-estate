# A town with a few houses and people standing about, and a list of camera positions to photograph.
extends Node3D

var options: Dictionary = {"set": "town", "players": "4", "look": "dusk"}
var town: TownBuilder
var layout: TownLayout
var camera: Camera3D = Camera3D.new()


func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.trim_prefix("--").split("=")
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	layout = TownLayout.create(int(options["players"]))
	var started: int = Time.get_ticks_msec()
	town = TownBuilder.create(layout)
	add_child(town)
	print("town built in %d ms" % (Time.get_ticks_msec() - started))
	var light: Daylight = Daylight.new()
	add_child(light)
	light.set_look(options["look"], 0.0)
	camera.fov = 68.0
	camera.far = 400.0
	add_child(camera)
	for slot: int in layout.count:
		town.set_owner_of(slot, Tokens.PLAYER_COLORS[slot], "%s  Player %d" % [Tokens.PLAYER_SYMBOLS[slot], slot + 1])
	var kinds: Array = ["donut", "pizza", "fish", "cactus"]
	for slot: int in layout.count:
		for index: int in 6:
			if (index + slot) % 5 == 4:
				continue
			var house: Node3D = ToyModels.make("%s_%d" % [kinds[(index + slot * 2) % 4], 1 + (index + slot) % 3])
			for mood: String in ["sleep", "smug", "scream", "dizzy", "happy"]:
				(house.find_child(mood, true, false) as Node3D).visible = mood == ["sleep", "smug", "scream", "dizzy", "happy"][(index * 3 + slot) % 5]
			var place: Dictionary = layout.lot(slot, index)
			house.position = place["pos"] + Vector3.UP * 0.1
			house.rotation.y = place["yaw"]
			house.scale = Vector3.ONE * 1.3
			add_child(house)
	var r: float = layout.gate_r
	var shots: Dictionary = {
		"street": [layout.on_street(0, r + 20.0, 0.0) + Vector3.UP * 3.4, layout.on_street(0, 0.0, 0.0) + Vector3.UP * 4.0],
		"gate": [layout.on_street(0, r - 8.0, 1.0) + Vector3.UP * 2.4, layout.on_street(0, r + 14.0, 0.0) + Vector3.UP * 2.6],
		"square": [layout.on_street(0, r - 5.0, 6.0) + Vector3.UP * 3.0, Vector3(0, 4.5, 0)],
		"lots": [layout.on_street(0, r + 3.0, -3.0) + Vector3.UP * 2.6, layout.on_street(0, r + 12.0, 7.0) + Vector3.UP * 1.6],
		"garden": [(layout.wedges[0]["out"] as Vector3) * (r + 15.0) + Vector3.UP * 3.0, (layout.wedges[0]["out"] as Vector3) * r + Vector3.UP * 2.0],
		"alley": [layout.on_street(0, r + 13.8, 0.0) + Vector3.UP * 2.5, layout.on_street(0, r + 13.8, 10.0) + Vector3.UP * 2.8],
		"above": [Vector3(5, 92, 62), Vector3(0, 0, 8)],
		"top": [Vector3(0, 130, 0.1), Vector3.ZERO],
	}
	var wanted: String = options.get("shots", "")
	for id: String in shots:
		if not wanted.is_empty() and not wanted.split(",").has(id):
			continue
		camera.look_at_from_position(shots[id][0], shots[id][1])
		for frame: int in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path: String = "res://build/look/%s_%s.png" % [id, options["look"]]
		get_viewport().get_texture().get_image().save_png(path)
		print("%s  %d draws  %d k triangles" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
