# The four characters in a photo studio: front, back and side. Pictures in build/look/crew_*.png.
# With --mugshots also makes the police photographs of the menus (assets/ui/mugshot_*.png).
extends SceneTree

const IDS: Array[String] = ["oinkers", "vaultie", "sackett", "ching"]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var stage: Node3D = (load("res://tools/look/crew_stage.gd") as GDScript).new()
	root.add_child(stage)
	await stage.call("run", OS.get_cmdline_user_args().has("--mugshots"))
	quit()
