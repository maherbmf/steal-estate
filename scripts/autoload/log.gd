# Structured logging to user://logs/game.log, used for bug reports.
# Local to each machine; nothing is sent anywhere.
extends Node

const PATH: String = "user://logs/game.log"
const KEEP_LINES: int = 500

var _lines: PackedStringArray = []


func info(message: String) -> void:
	_write("INFO", message)


func warn(message: String) -> void:
	_write("WARN", message)


func recent() -> String:
	return "\n".join(_lines)


func _write(level: String, message: String) -> void:
	var line: String = "%8d %s %s" % [Time.get_ticks_msec(), level, message]
	_lines.append(line)
	if _lines.size() > KEEP_LINES:
		_lines.remove_at(0)
	print(line)


func _exit_tree() -> void:
	DirAccess.make_dir_recursive_absolute("user://logs")
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(recent())
