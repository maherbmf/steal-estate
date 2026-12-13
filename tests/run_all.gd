# Runs every test_* method in tests/unit/test_*.gd. Exit code 1 on any failure.
# godot --headless --fixed-fps 60 --path . --script res://tests/run_all.gd
extends SceneTree

const DIR: String = "res://tests/unit"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var only: String = OS.get_environment("TEST_ONLY")
	var passed: int = 0
	var failed: int = 0
	var files: PackedStringArray = DirAccess.get_files_at(DIR)
	files.sort()
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not only.is_empty() and not file.contains(only):
			continue
		var script: GDScript = load(DIR.path_join(file)) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL %s: script did not load" % file)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			var test: Object = script.new()
			test.set("tree", self)
			await test.call(test_name)
			await test.call("after_each")
			var failures: PackedStringArray = test.get("failures")
			if failures.is_empty():
				passed += 1
				print("PASS %s.%s" % [file.get_basename(), test_name])
			else:
				failed += 1
				for failure: String in failures:
					print("FAIL %s.%s: %s" % [file.get_basename(), test_name, failure])
	print("TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
