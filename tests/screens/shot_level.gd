# Saves screenshots of the test level to build/shots (needs a real renderer, so not headless).
# godot --path . --script res://tests/screens/shot_level.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = (load("res://scenes/world/test_level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	await _shot("level.png")
	(level.get_node("Tuning/Panel") as Control).visible = true
	await _shot("tuning.png")
	quit()


func _shot(file: String) -> void:
	for frame: int in 40:
		await process_frame
	root.get_texture().get_image().save_png("res://build/shots/" + file)
