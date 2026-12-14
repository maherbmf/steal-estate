# Measures how fast the game draws in a real match: average, slowest 1 %, and the graphics card's share.
# godot --path . --resolution 1920x1080 --disable-vsync --script res://tools/look/speed.gd -- --rehearsal --test-players=5 [--low]
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child((load("res://scenes/main/boot.tscn") as PackedScene).instantiate())
	await process_frame
	root.add_child((load("res://tools/look/speed_run.gd") as GDScript).new())
