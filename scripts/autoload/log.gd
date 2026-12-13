# Structured logging to user://logs/game.log, used for bug reports.
# Local to each machine; nothing is sent anywhere.
extends Node

const PATH: String = "user://logs/game.log"
const KEEP_LINES: int = 500

var _lines: PackedStringArray = []
var _file: FileAccess


func _ready() -> void:
	# Written line by line, so it survives a crash or a frozen game. Test runs skip the file.
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute("user://logs")
	_file = FileAccess.open(PATH, FileAccess.WRITE)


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
	if _file != null:
		_file.store_line(line)
		_file.flush()

