# The F1 panel: sliders change the game live, Reset rereads the file, Save writes it back.
extends TestCase

const PATH: String = "res://data/rules.json"

var level: Node


func after_each() -> void:
	tree.root.get_node("Rules").reload()
	if is_instance_valid(level):
		level.queue_free()
		await tree.physics_frame


func test_slider_applies_live_and_reset_restores() -> void:
	var panel: Node = await _open_level()
	var sliders: Dictionary = panel.get("_sliders")
	(sliders["camera.distance_m"] as HSlider).value = 6.0
	(sliders["move.run_mps"] as HSlider).value = 7.0
	near((level.get_node("CameraRig/Shoulder/Arm") as SpringArm3D).spring_length, 6.0, 0.001, "camera moved")
	near(tree.root.get_node("Rules").f(&"move.run_mps"), 7.0, 0.001, "run speed changed")
	panel.call("_reset")
	near(tree.root.get_node("Rules").f(&"move.run_mps"), 6.0, 0.001, "reset to the file")


func test_every_slider_has_a_rule_and_a_string() -> void:
	var panel: Node = await _open_level()
	for entry: Array in panel.get_script().get_script_constant_map()["SLIDERS"]:
		var current: float = tree.root.get_node("Rules").f(entry[0])
		check(current >= entry[2] and current <= entry[3], "%s outside its slider range" % entry[0])
		check(tr_key(entry[1]) != entry[1], "missing string " + entry[1])


func test_save_writes_the_file() -> void:
	var rules: Node = tree.root.get_node("Rules")
	var original: String = FileAccess.get_file_as_string(PATH)
	rules.set_value(&"move.run_mps", 6.5)
	equal(rules.save(), PATH, "saved to the project file")
	near(RulesFile.read(PATH)["move"]["run_mps"], 6.5, 0.001, "new value on disk")
	rules.set_value(&"move.run_mps", 6.0)
	rules.save()
	equal(FileAccess.get_file_as_string(PATH), original.replace("\r", ""), "only the changed number differs")
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(original)


func tr_key(key: String) -> String:
	return String(TranslationServer.translate(key))


func _open_level() -> Node:
	level = (load("res://scenes/world/test_level.tscn") as PackedScene).instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	return level.get_node("Tuning")
