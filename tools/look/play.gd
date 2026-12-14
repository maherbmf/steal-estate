# Plays the real game by itself and saves pictures of each moment to build/look/play_*.png.
# --record also saves what was heard to build/look/play.wav.
# godot --path . --script res://tools/look/play.gd -- --test-players=3 [--only=menu,lobby,match]
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded late: the real script needs the autoloads.
	root.add_child((load("res://scenes/main/boot.tscn") as PackedScene).instantiate())
	await process_frame
	var guide: Node = (load("res://tools/look/play_steps.gd") as GDScript).new()
	root.add_child(guide)
	if OS.get_cmdline_user_args().has("--record"):
		var tape: AudioEffectRecord = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, tape)
		tape.set_recording_active(true)
		await guide.finished
		tape.get_recording().save_to_wav("res://build/look/play.wav")
