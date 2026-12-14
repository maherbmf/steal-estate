extends SceneTree
func _init() -> void:
	await process_frame
	_walk("res://scripts"); _walk("res://tests"); _walk("res://tools")
	quit()
func _walk(dir: String) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var s: Script = load(dir + "/" + f)
			if s == null or not s.can_instantiate(): print("BAD ", dir, "/", f)
	for d: String in DirAccess.get_directories_at(dir): _walk(dir + "/" + d)
