# "How to play": the goal, the controls and what all sixteen cards do. Local only.
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const STEPS: Array[String] = ["HELP_GOAL", "HELP_CLAIM", "HELP_MONEY", "HELP_STEAL", "HELP_TACKLE"]

signal closed

var _column: VBoxContainer


func _ready() -> void:
	_column = UiKit.centered(self, 8)
	_column.custom_minimum_size.x = 1700
	_column.add_theme_constant_override(&"separation", 8)
	UiKit.dim(_column)
	UiKit.ribbon(_column, tr("MENU_HELP"), Tokens.LOOT_GOLD, 48)
	for key: String in STEPS:
		_line(_column, tr(key), 27)
	_line(_column, tr("HELP_KEYS"), 27).add_theme_color_override(&"font_color", Tokens.GADGET_VIOLET)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 36)
	grid.add_theme_constant_override(&"v_separation", 2)
	_column.add_child(grid)
	var ids: Array = CardDB.card_ids()
	ids.sort()
	for id: String in ids:
		var data: Dictionary = CardDB.get_card(id)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		grid.add_child(row)
		Art.rect(row, Art.icon(id), 54.0)
		var text: Label = UiKit.label(row, "%s: %s" % [tr(data["name_key"]), tr(data["desc_key"])],
				26, Tokens.INK)
		text.custom_minimum_size.x = 750
	var back: Button = UiKit.button(_column, tr("MENU_BACK"), close, UiKit.SMALL)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 260
	back.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


func _line(parent: Node, text: String, size: int) -> Label:
	var label: Label = UiKit.label(parent, text, size, Tokens.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 1650
	return label
