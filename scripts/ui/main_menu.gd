# First screen: the town at dusk and one sheet of paper: the title, what to do, and your signature.
# Local only.
class_name MainMenu
extends Node

const Style := preload("res://scripts/art/ui_theme.gd")
const Town := preload("res://scripts/ui/menu_town.gd")
const Help := preload("res://scripts/ui/help_screen.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const SettingsScreen := preload("res://scripts/ui/settings_screen.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const ProfileScreen := preload("res://scripts/ui/profile_screen.gd")
const CollectionScreen := preload("res://scripts/ui/collection_screen.gd")

var _status: Label
var _name: LineEdit
var _address: LineEdit
var _main: VBoxContainer
var _lan: VBoxContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(Town.new())
	Profile.watch()
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	# Taller than the screen, so that the tilted sheet runs off both edges.
	var paper: PanelContainer = PanelContainer.new()
	paper.theme = Style.theme()
	paper.add_theme_stylebox_override(&"panel", Style.sheet(0.0))
	paper.anchor_bottom = 1.0
	paper.offset_left = 84
	paper.offset_right = 84 + 700
	paper.offset_top = -60
	paper.offset_bottom = 60
	paper.rotation_degrees = -1.6
	canvas.add_child(paper)
	var edge: MarginContainer = MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		edge.add_theme_constant_override(side, 76)
	edge.add_theme_constant_override(&"margin_top", 140)
	edge.add_theme_constant_override(&"margin_bottom", 130)
	paper.add_child(edge)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	edge.add_child(column)
	_title(column)

	UiKit.gap(column, 34)
	UiKit.rule(column, 5)
	UiKit.gap(column, 30)
	_main = VBoxContainer.new()
	_main.add_theme_constant_override(&"separation", 14)
	column.add_child(_main)
	var learned: bool = Settings.get_value("player", "learned", false)
	var steam: bool = SteamService.is_available()
	# The first line is the right one to press: the lesson once, after that a game with friends.
	var friends: Array = ["MENU_PLAY_FRIENDS", _go.bind(Game.host_steam) if steam else _show_lan.bind(true)]
	var learn: Array = ["MENU_LEARN", _go.bind(Game.learn)]
	var lines: Array = [friends, learn] if learned else [learn, friends]
	if steam:
		lines.insert(1 if learned else 2, ["MENU_QUICK_MATCH", _go.bind(Game.quick_match)])
		lines.append(["MENU_SAME_HOUSE", _show_lan.bind(true)])
	for entry: Array in lines:
		UiKit.line(_main, tr(entry[0]), entry[1], 54 if entry == lines[0] else 46)
	_lan = VBoxContainer.new()
	_lan.add_theme_constant_override(&"separation", 14)
	_lan.visible = false
	column.add_child(_lan)
	UiKit.line(_lan, tr("MENU_HOST_LAN"), _go.bind(Game.host_lan), 50)
	UiKit.line(_lan, tr("MENU_JOIN_LAN"), _go.bind(func() -> void:
		Settings.set_value("player", "address", _address.text)
		Game.join_lan(_address.text)), 46)
	_address = _field(_lan, "MENU_ADDRESS", str(Settings.get_value("player", "address", "127.0.0.1")), 40)
	UiKit.line(_lan, tr("MENU_BACK"), _show_lan.bind(false), UiKit.TEXT)

	_status = UiKit.typed(column, Game.take_message(), UiKit.SMALL, Tokens.ALARM_RED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	UiKit.gap(column, 16)
	_name = _field(column, "MENU_NAME", Game.player_name(), 16)
	_name.add_theme_font_override(&"font", Style.hand_font())
	_name.add_theme_font_size_override(&"font_size", 36)
	UiKit.gap(column, 30)
	var small: HFlowContainer = HFlowContainer.new()
	small.add_theme_constant_override(&"h_separation", 30)
	column.add_child(small)
	for entry: Array in [["MENU_HELP", _open.bind(Help)], ["MENU_COLLECTION", _open.bind(CollectionScreen)],
			["MENU_PROFILE", _open.bind(ProfileScreen)], ["MENU_SETTINGS", _open.bind(SettingsScreen)],
			["MENU_QUIT", get_tree().quit]]:
		var made: Button = UiKit.line(small, tr(entry[0]), entry[1], 27)
		made.add_theme_font_override(&"font", Style.type_font())
	(_main.get_child(0) as Button).grab_focus.call_deferred()


## The two words of the title, big and tight, with a stamp across the corner.
func _title(column: VBoxContainer) -> void:
	var holder: Control = Control.new()
	holder.custom_minimum_size.y = 236
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(holder)
	var words: PackedStringArray = tr("GAME_TITLE").split(" ", false, 1)
	for index: int in words.size():
		var word: Label = UiKit.label(holder, words[index], 138)
		word.position = Vector2(-6, index * 112 - 34)
	var mark: Label = UiKit.stamp(holder, tr("MENU_STAMP"), 62, -13.0)
	mark.position = Vector2(352, 92)


func _show_lan(on: bool) -> void:
	_lan.visible = on
	_main.visible = not on
	((_lan if on else _main).get_child(0) as Control).grab_focus()


func _open(script: GDScript) -> void:
	var from: Control = get_viewport().gui_get_focus_owner()
	var screen: Node = script.new()
	if from != null:
		screen.connect(&"closed", from.grab_focus)
	add_child(screen)


func _input(event: InputEvent) -> void:
	Picto.watch(event)
	if event.is_action_pressed(&"ui_cancel") and _lan.visible:
		_show_lan(false)


## A caption and a line to fill in.
func _field(parent: Node, key: String, value: String, longest: int) -> LineEdit:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	parent.add_child(row)
	UiKit.typed(row, tr(key), 26, Tokens.INK_SOFT)
	var field: LineEdit = LineEdit.new()
	field.text = value
	field.max_length = longest
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override(&"font_size", UiKit.SMALL)
	row.add_child(field)
	return field


func _go(action: Callable) -> void:
	Settings.set_value("player", "name", _name.text.strip_edges())
	_status.text = tr("MENU_CONNECTING")
	action.call()
