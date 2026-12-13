# Loads data/strings/en.csv into Godot's translation server so tr() works.
# Local only. English is the only language at launch (spec 12.7).
extends Node

const CSV_PATH: String = "res://data/strings/en.csv"


func _enter_tree() -> void:
	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("Missing strings file: " + CSV_PATH)
		return
	var header: PackedStringArray = file.get_csv_line()
	var translation: Translation = Translation.new()
	translation.locale = header[1]
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 2 and not row[0].is_empty():
			translation.add_message(row[0], row[1])
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale(header[1])
