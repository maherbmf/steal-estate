# "How to play": the six rules and the controls on one page, the eight cards on the other.
# Local only.
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const CARDS: Array[String] = ["hook", "skates", "glue", "fake_house", "smoke", "shutters", "nope", "deal_breaker"]
## Heading, words.
const RULES: Array = [["HELP_GOAL_T", "HELP_GOAL"], ["HELP_TAKE_T", "HELP_TAKE"], ["HELP_SET_T", "HELP_SET"],
	["HELP_ROB_T", "HELP_ROB"], ["HELP_STOP_T", "HELP_STOP"], ["HELP_PAY_T", "HELP_PAY"]]
const CONTROLS: Array = [
	["HELP_T_MOVE", ["#WASD"], ["#L"]], ["HELP_T_JUMP", ["@jump"], ["@jump"]],
	["HELP_T_USE", ["@interact"], ["@interact"]], ["HELP_T_SHOOT", ["@shoot"], ["@shoot"]],
	["HELP_T_AIM", ["@aim"], ["@aim"]], ["HELP_T_TACKLE", ["@tackle"], ["@tackle"]],
	["HELP_T_CARD", ["@card"], ["@card"]], ["HELP_T_RELOAD", ["@reload"], ["@reload"]],
	["HELP_T_PING", ["@ping"], ["@ping"]],
]

signal closed

var _column: VBoxContainer
var _built_for_pad: bool = false
var _page: int = 0


func _ready() -> void:
	_column = UiKit.centered(self, 8)
	_column.custom_minimum_size.x = 1380
	UiKit.dim(_column)
	_build()


func _input(event: InputEvent) -> void:
	Picto.watch(event)
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif Picto.pad != _built_for_pad:
		_built_for_pad = Picto.pad
		_build.call_deferred()


func close() -> void:
	closed.emit()
	queue_free()


func _turn() -> void:
	_page = 1 - _page
	_build()


func _build() -> void:
	_built_for_pad = Picto.pad
	UiKit.clear(_column)
	if _page == 0:
		_build_rules()
	else:
		_build_cards()
	UiKit.gap(_column, 10)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 20)
	_column.add_child(bar)
	UiKit.button(bar, tr("MENU_BACK"), close, "main").grab_focus.call_deferred()
	UiKit.button(bar, tr("HELP_CARDS" if _page == 0 else "HELP_RULES"), _turn)


func _grid() -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 64)
	grid.add_theme_constant_override(&"v_separation", 18)
	_column.add_child(grid)
	return grid


func _entry(grid: GridContainer, title: String, words: String, icon: String = "") -> void:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.ruled(6.0))
	holder.custom_minimum_size = Vector2(658, 0)
	grid.add_child(holder)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	holder.add_child(row)
	if not icon.is_empty():
		Art.rect(row, Art.icon(icon), 72.0)
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override(&"separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	UiKit.label(text, title, UiKit.TEXT)
	var body: Label = UiKit.label(text, words, UiKit.SMALL, Tokens.INK_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_rules() -> void:
	UiKit.heading(_column, tr("HELP_RULES"), 60)
	var grid: GridContainer = _grid()
	for rule: Array in RULES:
		_entry(grid, tr(rule[0]), tr(rule[1]))
	UiKit.gap(_column, 4)
	var keys: HFlowContainer = HFlowContainer.new()
	keys.add_theme_constant_override(&"h_separation", 36)
	keys.add_theme_constant_override(&"v_separation", 14)
	_column.add_child(keys)
	for control: Array in CONTROLS:
		var pair: HBoxContainer = Picto.strip(keys, control[2] if Picto.pad else control[1], 40.0)
		UiKit.label(pair, tr(control[0]), UiKit.SMALL)


func _build_cards() -> void:
	UiKit.heading(_column, tr("HELP_CARDS"), 60)
	var grid: GridContainer = _grid()
	for id: String in CARDS:
		_entry(grid, tr("CARD_" + id.to_upper()), tr("CARD_%s_DESC" % id.to_upper()), id)
