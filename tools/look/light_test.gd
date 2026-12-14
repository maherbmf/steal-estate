# Same views with different light settings, and what each costs on the graphics card.
# godot --path . --resolution 1920x1080 --script res://tools/look/light_test.gd -- --rehearsal --test-players=3
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child((load("res://scenes/main/boot.tscn") as PackedScene).instantiate())
	await process_frame
	root.add_child((load("res://tools/look/light_steps.gd") as GDScript).new())
