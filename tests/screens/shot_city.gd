# Saves views of the city to build/shots and reports the drawing cost (needs a real renderer).
# godot --path . --script res://tests/screens/shot_city.gd -- [players] [city_id]
extends SceneTree

const VIEWS: Dictionary = {
	"street": [Vector3(29, 2.6, 66), Vector3(36, 3.5, 30)],
	"block": [Vector3(-20, 9, -22), Vector3(-52, 4, -50)],
	"plaza": [Vector3(13, 6, 33), Vector3(0, 9, 0)],
	"canal": [Vector3(-13, 3.2, 20), Vector3(10, 0, 20)],
	"vault": [Vector3(-52, 6, 12), Vector3(-72, 2, -2)],
	"above": [Vector3(0, 110, 105), Vector3(0, 0, 4)],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var players: int = int(args[0]) if args.size() > 0 else 6
	var city_id: String = args[1] if args.size() > 1 else "cartoon_downtown"
	var scenery: Node3D = (load("res://scripts/art/scenery.gd") as GDScript).new()
	root.add_child(scenery)
	var layout: RefCounted = (load("res://scripts/systems/city_layout.gd") as GDScript).call("create", players, city_id)
	var city: Node3D = Node3D.new()
	root.add_child(city)
	var owners: Dictionary = {0: {"color": Color("ff4d3d"), "label": "A"}, 1: {"color": Color("2f6fed"), "label": "B"}}
	var started: int = Time.get_ticks_msec()
	(load("res://scripts/world/city_builder.gd") as GDScript).call("build", city, layout, owners)
	print("BUILD_MS %d" % (Time.get_ticks_msec() - started))
	var camera: Camera3D = Camera3D.new()
	camera.fov = 70
	root.add_child(camera)
	camera.current = true
	var prefix: String = "city" if city_id == "cartoon_downtown" else city_id
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	for view: String in VIEWS:
		camera.look_at_from_position(VIEWS[view][0], VIEWS[view][1])
		for frame: int in 30:
			await process_frame
		print("%s draws=%d tris=%d fps=%d" % [view,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.TIME_FPS)])
		root.get_texture().get_image().save_png("res://build/shots/%s_%s.png" % [prefix, view])
	quit()
