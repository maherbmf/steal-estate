# Reads and writes the rules JSON with one section per line, so diffs stay readable.
# Pure helper, no state.
class_name RulesFile
extends RefCounted


static func read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("Could not read rules file: " + path)
	return {}


static func write(path: String, data: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(format(data))
	return true


static func format(data: Dictionary) -> String:
	var lines: PackedStringArray = []
	for key: String in data:
		lines.append("  %s: %s" % [JSON.stringify(key), _inline(data[key])])
	return "{\n" + ",\n".join(lines) + "\n}\n"


static func _inline(value: Variant) -> String:
	if value is Dictionary:
		var pairs: PackedStringArray = []
		for key: String in (value as Dictionary):
			pairs.append("%s: %s" % [JSON.stringify(key), _inline((value as Dictionary)[key])])
		return "{" + ", ".join(pairs) + "}"
	if value is Array:
		var items: PackedStringArray = []
		for item: Variant in (value as Array):
			items.append(_inline(item))
		return "[" + ", ".join(items) + "]"
	if value is float:
		var number: float = snappedf(value, 0.001)
		return str(int(number)) if number == floorf(number) else str(number)
	return JSON.stringify(value)
