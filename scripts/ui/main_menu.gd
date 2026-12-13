# First screen: name, practice, LAN host and join, Steam, test floor. Local only.
class_name MainMenu
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Backdrop := preload("res://scripts/ui/backdrop.gd")
const Logo := preload("res://scripts/ui/logo.gd")
const Help := preload("res://scripts/ui/help_screen.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const SettingsScreen := preload("res://scripts/ui/settings_screen.gd")
const Trials := preload("res://scripts/trials/course_select.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const ProfileScreen := preload("res://scripts/ui/profile_screen.gd")
const CollectionScreen := preload("res://scripts/ui/collection_screen.gd")

var _status: Label
var _status_icon: TextureRect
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
	var mine: HBoxContainer = HBoxContainer.new()
	mine.alignment = BoxContainer.ALIGNMENT_CENTER
	mine.add_theme_constant_override(&"separation", 24)
	show.add_child(mine)
	for entry: Array in [["MENU_PROFILE", "person", ProfileScreen], ["MENU_COLLECTION", "crown", CollectionScreen]]:
		var open: Button = UiKit.button(mine, tr(entry[0]), _open_meta.bind(entry[2]), UiKit.SMALL)
		UiKit.Style.paint_button(Picto.on_button(open, entry[1], 56), Tokens.LOOT_GOLD)
	Profile.watch()

	var column: VBoxContainer = UiKit.panel(row)
	column.custom_minimum_size.x = 700
	column.add_theme_constant_override(&"separation", 16)
	_name = _field(column, "person", tr("MENU_NAME"), Game.player_name())
	var solo: HBoxContainer = HBoxContainer.new()
	solo.add_theme_constant_override(&"separation", 16)
	column.add_child(solo)
	var practice: Button = UiKit.button(solo, tr("MENU_PRACTICE"), _go.bind(Game.practice), 44)
	practice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Picto.on_button(practice, "play", 60)
	practice.grab_focus.call_deferred()
	var trials: Button = UiKit.button(solo, tr("MENU_TRIALS"), _open_trials.bind(false), 44)
	trials.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.Style.paint_button(Picto.on_button(trials, "trophy", 60), Tokens.LOOT_GOLD)
	Picto.on_button(UiKit.button(column, tr("MENU_HOST_LAN"), _go.bind(Game.host_lan)), "network")
	_address = _field(column, "pin", tr("MENU_ADDRESS"), Settings.get_value("player", "address", "127.0.0.1"))
	var join: Button = UiKit.button(column, tr("MENU_JOIN_LAN"), _go.bind(func() -> void:
		Settings.set_value("player", "address", _address.text)
		Game.join_lan(_address.text)))
	UiKit.Style.paint_button(Picto.on_button(join, "join"), Tokens.CASH_MINT)
	var steam: Button = UiKit.button(column, tr("MENU_HOST_STEAM"), _go.bind(Game.host_steam))
	Picto.on_button(steam, "friends")
	steam.disabled = not SteamService.is_available()
	if steam.disabled:
		Picto.on_button(steam, "unplug")
		steam.tooltip_text = tr("MENU_NO_STEAM")
	var quick: Button = UiKit.button(column, tr("MENU_QUICK_MATCH"), _go.bind(Game.quick_match), UiKit.SMALL)
	Picto.on_button(quick, "friends")
	quick.disabled = steam.disabled
	var last: GridContainer = GridContainer.new()
	last.columns = 2
	last.add_theme_constant_override(&"h_separation", 16)
	last.add_theme_constant_override(&"v_separation", 16)
	column.add_child(last)
	var floor_button: Button = UiKit.button(last, tr("MENU_TEST_FLOOR"), Game.open_test_level, UiKit.SMALL)
	floor_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.Style.paint_button(Picto.on_button(floor_button, "cone", 44), Tokens.SKY)
	var help: Button = UiKit.button(last, tr("MENU_HELP"), func() -> void: add_child(Help.new()), UiKit.SMALL)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.Style.paint_button(Picto.on_button(help, "help", 44), Tokens.CASH_MINT)
	var setup: Button = UiKit.button(last, tr("MENU_SETTINGS"), _open_settings.bind(last), UiKit.SMALL)
	setup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.Style.paint_button(Picto.on_button(setup, "gear", 44), Tokens.LOOT_GOLD)
	var quit: Button = UiKit.button(last, tr("MENU_QUIT"), get_tree().quit, UiKit.SMALL)
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.Style.paint_button(Picto.on_button(quit, "power", 44), Tokens.ALARM_RED)
	var message: HBoxContainer = HBoxContainer.new()
	message.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(message)
	_status_icon = Art.rect(message, Art.icon("warn"), 52.0)
	_status = UiKit.label(message, Game.take_message(), UiKit.SMALL, Tokens.INK)
	message.visible = not _status.text.is_empty()
	# First launch offers the tutorial; a finished trial can come back to the course list.
	if Game.trials_wanted:
		Game.trials_wanted = false
		_open_trials.call_deferred(false)
	elif not Settings.get_value("trials", "offered", false):
		_open_trials.call_deferred(true)


func _open_trials(offer: bool) -> void:
	var screen: Trials = Trials.new()
	screen.offer = offer
	add_child(screen)


func _open_meta(script: GDScript) -> void:
	var from: Control = get_viewport().gui_get_focus_owner()
	var screen: Node = script.new()
	if from != null:
		screen.connect(&"closed", from.grab_focus)
	add_child(screen)


## The gear is the third button of the bottom grid; focus returns to it on the way back.
func _open_settings(grid: GridContainer) -> void:
	var screen: SettingsScreen = SettingsScreen.new()
	screen.closed.connect((grid.get_child(2) as Button).grab_focus)
	add_child(screen)


func _input(event: InputEvent) -> void:
	Picto.watch(event)


## A picture instead of a caption; the words show on hover and while the box is empty.
func _field(parent: Node, icon: String, caption: String, value: String) -> LineEdit:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	parent.add_child(row)
	var picture: TextureRect = Art.rect(row, Art.icon(icon), 64.0)
	picture.tooltip_text = caption
	picture.mouse_filter = Control.MOUSE_FILTER_PASS
	var field: LineEdit = LineEdit.new()
	field.text = value
	field.placeholder_text = caption
	field.tooltip_text = caption
	field.max_length = 40
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override(&"font_size", UiKit.SMALL)
	row.add_child(field)
	return field


func _go(action: Callable) -> void:
	Settings.set_value("player", "name", _name.text.strip_edges())
	_status.text = tr("MENU_CONNECTING")
	_status_icon.texture = Art.icon("hourglass")
	(_status.get_parent() as Control).visible = true
	action.call()
