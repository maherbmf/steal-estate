# Takes pictures of the town with the real game renderer, without playing.
# godot --path . --resolution 1600x900 --script res://tools/look/shoot.gd -- --set=town [--players=4] [--look=morning]
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var stage: Node = (load("res://tools/look/stage.gd") as GDScript).new()
	root.add_child(stage)
	await stage.call("run")
	quit()
