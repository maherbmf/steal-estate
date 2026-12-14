# Plays whole matches with computer test players through the real rules code and prints what happened.
# godot --headless --path . --script res://tools/balance/play_matches.gd -- --matches=100 --players=2,3,4,6
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var matches: int = 60
	var sizes: PackedStringArray = ["2", "3", "4", "6"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--matches="):
			matches = int(arg.get_slice("=", 1))
		elif arg.begins_with("--players="):
			sizes = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--set="):
			# --set=houses.snap_m:4
			var pair: PackedStringArray = arg.trim_prefix("--set=").split(":", true, 1)
			root.get_node("Rules").call("set_value", StringName(pair[0]), JSON.parse_string(pair[1]))
	# Loaded here, once the autoloads exist.
	var batch: RefCounted = (load("res://tools/balance/match_batch.gd") as GDScript).new()
	print("| Players | Day 2 leader wins | Last after day 2 wins | Within 20% | Winner's coins | Robberies | home | saved | third | given up | gold | First home s | Tackles hit/missed | Throws hit/all | Sets | Cards | Tumbles while carrying |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for size: String in sizes:
		print(batch.call("play", int(size), matches))
	quit()
