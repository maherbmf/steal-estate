# The sheet of the playable waiting room: who is here, which character, start. Click the town to
# walk around and try things; Esc brings the sheet back. Local only.
class_name LobbyScreen
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const Social := preload("res://scripts/net/social.gd")
const Help := preload("res://scripts/ui/help_screen.gd")
const SettingsScreen := preload("res://scripts/ui/settings_screen.gd")

var session: ClientSession
var view: MatchView

var _canvas: CanvasLayer = CanvasLayer.new()
var _panel: VBoxContainer
var _note: PanelContainer
var _note_row: HBoxContainer
var _players: VBoxContainer
var _picks: HBoxContainer
var _about: Label
var _first: Button
var _walking: bool = false
var _note_key: String = ""


func _ready() -> void:
	_canvas.layer = 5
	add_child(_canvas)
	var holder: MarginContainer = MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	holder.add_theme_constant_override(&"margin_left", 72)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(holder)
	_panel = UiKit.sheet(holder)
	_panel.custom_minimum_size.x = 640
	(_panel.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiKit.heading(_panel, tr("LOBBY_TITLE"), 60)

	_players = VBoxContainer.new()
	_players.add_theme_constant_override(&"separation", 0)
	_panel.add_child(_players)
	UiKit.gap(_panel, 6)
	_picks = HBoxContainer.new()
	_picks.add_theme_constant_override(&"separation", 14)
	_panel.add_child(_picks)
	_about = UiKit.label(_panel, "", UiKit.SMALL, Tokens.INK_SOFT)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(620, 74)
	if Net.is_host():
		_first = UiKit.button(_panel, tr("LOBBY_START"), Game.start_match, "main", 44)
		_first.grab_focus.call_deferred()
	else:
		UiKit.typed(_panel, tr("LOBBY_WAIT"), 32, Tokens.ALARM_RED)
	if Net.is_host() and Net.online and not SteamService.in_lobby():
		var address: Label = UiKit.typed(_panel, tr("LOBBY_ADDRESS") % ", ".join(_addresses()), 25)
		address.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		address.custom_minimum_size.x = 620
	UiKit.gap(_panel, 4)
	var last: HBoxContainer = HBoxContainer.new()
	last.add_theme_constant_override(&"separation", 30)
	_panel.add_child(last)
	var entries: Array = [["LOBBY_WALK", _walk.bind(true)], ["MENU_HELP", _open.bind(Help)],
			["MENU_SETTINGS", _open.bind(SettingsScreen)], ["MENU_LEAVE", Game.to_menu.bind("")]]
	if SteamService.in_lobby():
		entries.push_front(["LOBBY_INVITE", SteamService.invite])
	for entry: Array in entries:
		var made: Button = UiKit.line(last, tr(entry[0]), entry[1], 27)
		made.add_theme_font_override(&"font", Style.type_font())
		if _first == null:
			_first = made

	_build_note()
	session.lobby_changed.connect(_refresh)
	_refresh()
	_walk(false)


## What is on screen while walking around: how to get the sheet back.
func _build_note() -> void:
	_note = PanelContainer.new()
	_note.theme = Style.theme()
	_note.add_theme_stylebox_override(&"panel", Style.sheet(18.0))
	_note.position = Vector2(48, 40)
	_note.rotation_degrees = -1.2
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_note)
	_note_row = HBoxContainer.new()
	_note.add_child(_note_row)


func _process(_delta: float) -> void:
	if not _walking:
		return
	var key: String = "%d %s" % [session.lobby.size(), Picto.pad]
	if key == _note_key:
		return
	_note_key = key
	UiKit.clear(_note_row)
	Picto.strip(_note_row, ["@pause", "=" + tr("LOBBY_PANEL_HOST" if Net.is_host() else "LOBBY_PANEL")], 44.0)
	_note.reset_size()


## Walking around the town with the mouse captured, or using the sheet.
func _walk(on: bool) -> void:
	_walking = on
	(_panel.get_parent() as Control).visible = not on
	_note.visible = on
	view.set_input_enabled(on)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	if not on:
		_first.grab_focus.call_deferred()


func _open(script: GDScript) -> void:
	var opener: Control = get_viewport().gui_get_focus_owner()
	var screen: Node = script.new()
	if opener != null:
		screen.connect(&"closed", opener.grab_focus)
	add_child(screen)


func _input(event: InputEvent) -> void:
	Picto.watch(event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		_walk(not _walking)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not _walking:
		get_viewport().set_input_as_handled()
		_walk(true)


func _refresh() -> void:
	# The pictures are rebuilt, so remember where a gamepad was.
	var focus: Control = get_viewport().gui_get_focus_owner()
	var focused: String = str(focus.name) if focus != null and _picks.is_ancestor_of(focus) else ""
	UiKit.clear(_players)
	for peer: int in session.lobby:
		var entry: Dictionary = session.lobby[peer]
		var line: PanelContainer = PanelContainer.new()
		line.add_theme_stylebox_override(&"panel", Style.ruled(6.0))
		_players.add_child(line)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 16)
		line.add_child(row)
		Art.rect(row, Art.portrait(entry["character"]), 54.0)
		var who: Label = UiKit.label(row, str(entry["name"]), UiKit.TEXT,
				Tokens.ALARM_RED if peer == session.my_id() else Tokens.INK)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		if peer != session.my_id():
			social_buttons(row, session, peer)
	UiKit.clear(_picks)
	var ids: Array = CardDB.character_ids()
	ids.sort()
	for id: String in ids:
		_mugshot(id)
	_about.text = tr("GUN_" + session.character.to_upper())
	if not focused.is_empty():
		var again: Node = _picks.find_child(focused, true, false)
		if again is Control:
			(again as Control).grab_focus.call_deferred()


## A police photograph to pick; the chosen one is framed in red.
func _mugshot(id: String) -> void:
	var chosen: bool = id == session.character
	var tile: Button = Button.new()
	tile.name = "who_" + id
	tile.custom_minimum_size = Vector2(149, 190)
	tile.add_theme_stylebox_override(&"normal", Style.frame(6 if chosen else 2, Tokens.ALARM_RED if chosen else Tokens.INK, 0.0))
	for state: StringName in [&"hover", &"pressed"]:
		tile.add_theme_stylebox_override(state, Style.frame(6, Tokens.ALARM_RED, 0.0))
	tile.add_theme_stylebox_override(&"focus", Style.focus_box())
	_picks.add_child(tile)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(column)
	Art.rect(column, Art.portrait(id), 134.0)
	var word: Label = UiKit.typed(column, tr(CardDB.character(id)["name_key"]), 24, Tokens.ALARM_RED if chosen else Tokens.INK)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.pressed.connect(func() -> void:
		session.choose(id)
		_refresh.call_deferred())


## Mute, report and (host only) kick for one other player; also used by the pause menu.
static func social_buttons(row: HBoxContainer, from: ClientSession, peer: int) -> void:
	var entry: Dictionary = from.lobby[peer]
	var muted: bool = entry.get("muted", false)
	var mute: Button = _icon_button(row, "eyeoff", "LOBBY_UNMUTE" if muted else "LOBBY_MUTE", "chosen" if muted else "plain")
	mute.name = "mute_%d" % peer
	mute.pressed.connect(func() -> void: from.set_muted.call_deferred(peer, not muted))
	var report: Button = _icon_button(row, "warn", "LOBBY_REPORT", "plain")
	report.name = "report_%d" % peer
	report.pressed.connect(func() -> void:
		if Social.report(entry.get("real_name", entry["name"]), entry.get("sid", 0)):
			report.disabled = true
			report.tooltip_text = report.tr("LOBBY_REPORTED"))
	if Game.host != null:
		var kick: Button = _icon_button(row, "leave", "LOBBY_KICK", "danger")
		kick.name = "kick_%d" % peer
		# can_kick also holds a short pause between kicks; an early press does nothing.
		kick.disabled = Game.host.kicks_used >= HostSession.KICK_MAX
		UiKit.ask_first(kick, "?", func() -> void:
			if Game.host != null:
				Game.host.kick.call_deferred(peer))


static func _icon_button(row: HBoxContainer, icon: String, key: String, kind: String) -> Button:
	var node: Button = Button.new()
	node.custom_minimum_size = Vector2(52, 50)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.tooltip_text = row.tr(key)
	Style.box_button(node, kind)
	row.add_child(node)
	# A child, not Button.icon: the button's padding would shrink it to a dot.
	var ink: Color = Tokens.PAPER if kind == "chosen" else (Tokens.ALARM_RED if kind == "danger" else Tokens.INK)
	var picture: TextureRect = Art.rect(node, Art.icon(icon, ink), 30.0)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
	return node


func _addresses() -> PackedStringArray:
	var found: PackedStringArray = []
	for address: String in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			found.append(address)
	return found
