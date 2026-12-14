# Saves each finished match's summary to user://matchlogs for playtest review (task 2.19).
class_name MatchLogFile
extends RefCounted

const DIR: String = "user://matchlogs"


static func save(results: Dictionary) -> void:
	if Settings.is_rehearsal():
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-")
	var file: FileAccess = FileAccess.open("%s/%s.json" % [DIR, stamp], FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(results, "  "))
