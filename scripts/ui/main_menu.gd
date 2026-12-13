# First screen: name, practice, LAN host and join, Steam, test floor. Local only.
class_name MainMenu
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Backdrop := preload("res://scripts/ui/backdrop.gd")
const Logo := preload("res://scripts/ui/logo.gd")
const Help := preload("res://scripts/ui/help_screen.gd")

var _status: Label
var _name: LineEdit
var _address: LineEdit


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	var backdrop: Control = Backdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(backdrop)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(centre)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 96)
	centre.add_child(row)

	var show: VBoxContainer = VBoxContainer.new()
	show.alignment = BoxContainer.ALIGNMENT_CENTER
	show.add_theme_constant_override(&"separation", 30)
	row.add_child(show)
	show.add_child(Logo.new())
	var crew: HBoxContainer = HBoxContainer.new()
	crew.alignment = BoxContainer.ALIGNMENT_CENTER
	show.add_child(crew)
	for id: String in ["oinkers", "vaultie", "sackett", "ching"]:
		Art.rect(crew, Art.portrait(id), 208.0)

	var column: VBoxContainer = UiKit.panel(row)
	column.custom_minimum_size.x = 700
	column.add_theme_constant_override(&"separation", 16)
	_name = _field(column, tr("MENU_NAME"), Game.player_name())
	var practice: Button = UiKit.button(column, tr("MENU_PRACTICE"), _go.bind(Game.practice), 44)
	practice.grab_focus.call_deferred()
	UiKit.button(column, tr("MENU_HOST_LAN"), _go.bind(Game.host_lan))
	_address = _field(column, tr("MENU_ADDRESS"), Settings.get_value("player", "address", "127.0.0.1"))
	UiKit.Style.paint_button(UiKit.button(column, tr("MENU_JOIN_LAN"), _go.bind(func() -> void:
		Settings.set_value("player", "address", _address.text)
		Game.join_lan(_address.text))), Tokens.CASH_MINT)
	var steam: Button = UiKit.button(column, tr("MENU_HOST_STEAM"), _go.bind(Game.host_steam))
	steam.disabled = not SteamService.is_available()
	var last: HBoxContainer = HBoxContainer.new()
	last.add_theme_constant_override(&"separation", 16)
	column.add_child(last)
	var floor_button: Button = UiKit.button(last, tr("MENU_TEST_FLOOR"), Game.open_test_level, UiKit.SMALL)
	floor_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.Style.paint_button(floor_button, Tokens.SKY)
	var help: Button = UiKit.button(last, tr("MENU_HELP"), func() -> void: add_child(Help.new()), UiKit.SMALL)
	UiKit.Style.paint_button(help, Tokens.CASH_MINT)
	var quit: Button = UiKit.button(last, tr("MENU_QUIT"), get_tree().quit, UiKit.SMALL)
	quit.custom_minimum_size.x = 180
	UiKit.Style.paint_button(quit, Tokens.ALARM_RED)
	_status = UiKit.label(column, Game.take_message(), UiKit.SMALL, Tokens.ALARM_RED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.visible = not _status.text.is_empty()
	if not SteamService.is_available():
		var note: Label = UiKit.label(column, tr("MENU_NO_STEAM"), UiKit.SMALL, Color(Tokens.INK, 0.75))
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _field(parent: Node, caption: String, value: String) -> LineEdit:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	UiKit.label(row, caption, UiKit.SMALL, Tokens.INK).custom_minimum_size.x = 260
	var field: LineEdit = LineEdit.new()
	field.text = value
	field.max_length = 40
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override(&"font_size", UiKit.SMALL)
	row.add_child(field)
	return field


func _go(action: Callable) -> void:
	Settings.set_value("player", "name", _name.text.strip_edges())
	_status.text = tr("MENU_CONNECTING")
	_status.visible = true
	action.call()
