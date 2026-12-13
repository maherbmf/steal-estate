# Lobby: who is here, character and hidden pocket card pick, start (host). Local only.
class_name LobbyScreen
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Backdrop := preload("res://scripts/ui/backdrop.gd")
const Tile := preload("res://scripts/ui/pick_tile.gd")
const Picto := preload("res://scripts/ui/picto.gd")

var session: ClientSession
var _players: VBoxContainer
var _picks: VBoxContainer
var _card_note: HBoxContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var column: VBoxContainer = UiKit.centered(self)
	var backdrop: Control = Backdrop.new()
	UiKit.behind(column, backdrop)
	column.add_theme_constant_override(&"separation", 14)
	var sides: HBoxContainer = HBoxContainer.new()
	sides.add_theme_constant_override(&"separation", 44)
	column.add_child(sides)

	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size.x = 600
	left.add_theme_constant_override(&"separation", 14)
	sides.add_child(left)
	_players = VBoxContainer.new()
	_players.add_theme_constant_override(&"separation", 10)
	_players.custom_minimum_size.y = 500
	left.add_child(_players)
	if Net.is_host():
		var start: Button = UiKit.button(left, tr("LOBBY_START"), Game.start_match, 48)
		Picto.on_button(start, "play", 64)
		start.grab_focus.call_deferred()
		if SteamService.in_lobby():
			var invite: Button = UiKit.button(left, tr("LOBBY_INVITE"), SteamService.invite)
			UiKit.Style.paint_button(Picto.on_button(invite, "invite"), Tokens.CASH_MINT)
		if Net.online:
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 12)
			left.add_child(row)
			Art.rect(row, Art.icon("network"), 56.0)
			var address: Label = UiKit.label(row, ", ".join(_addresses()), UiKit.SMALL, Tokens.INK)
			address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			address.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var waiting: HBoxContainer = Picto.strip(left, ["hourglass", "crown"], 64.0)
		UiKit.label(waiting, tr("LOBBY_WAIT"), UiKit.SMALL, Tokens.INK)
	var leave: Button = UiKit.button(left, tr("MENU_LEAVE"), Game.to_menu.bind(""))
	UiKit.Style.paint_button(Picto.on_button(leave, "leave"), Tokens.ALARM_RED)

	_picks = VBoxContainer.new()
	_picks.add_theme_constant_override(&"separation", 8)
	sides.add_child(_picks)
	session.lobby_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	# The picks are rebuilt, so remember where a gamepad was.
	var focus: Control = get_viewport().gui_get_focus_owner()
	var focused: String = str(focus.name) if focus != null and _picks.is_ancestor_of(focus) else ""
	UiKit.clear(_players)
	for peer: int in session.lobby:
		var entry: Dictionary = session.lobby[peer]
		var chip: PanelContainer = PanelContainer.new()
		chip.add_theme_stylebox_override(&"panel", UiKit.Style.box(
				Tokens.LOOT_GOLD if peer == session.my_id() else Color.WHITE, 4.0, 16, 4.0, 4))
		_players.add_child(chip)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 14)
		chip.add_child(row)
		Art.rect(row, Art.portrait(entry["character"]), 62.0)
		var who: Label = UiKit.label(row, str(entry["name"]), UiKit.TEXT, Tokens.INK)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true

	UiKit.clear(_picks)
	var heading: HBoxContainer = Picto.strip(_picks, ["person"], 56.0)
	heading.alignment = BoxContainer.ALIGNMENT_BEGIN
	heading.tooltip_text = tr("LOBBY_CHARACTER")
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	var characters: HBoxContainer = HBoxContainer.new()
	characters.add_theme_constant_override(&"separation", 16)
	_picks.add_child(characters)
	var ids: Array = CardDB.character_ids()
	ids.sort()
	for id: String in ids:
		var tile: Button = Tile.create(characters, Art.portrait(id), tr(CardDB.character(id)["name_key"]),
				id == session.character, Vector2(254, 170), 112.0, Tokens.SKY)
		tile.name = "who_" + id
		tile.pressed.connect(func() -> void: _choose(id, session.pocket))
	var chosen: Dictionary = CardDB.character(session.character)
	var perk: HBoxContainer = Picto.strip(_picks, Picto.perk_tokens(chosen), 56.0)
	perk.tooltip_text = tr(chosen["perk_key"])
	perk.mouse_filter = Control.MOUSE_FILTER_PASS
	# Your pocket card: a secret from everyone else.
	var pocket: HBoxContainer = Picto.strip(_picks, ["payday", "eyeoff"], 56.0)
	pocket.alignment = BoxContainer.ALIGNMENT_BEGIN
	pocket.tooltip_text = tr("LOBBY_POCKET")
	pocket.mouse_filter = Control.MOUSE_FILTER_PASS
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 16)
	_picks.add_child(grid)
	var cards: Array = CardDB.pocket_cards()
	cards.sort()
	for id: String in cards:
		var data: Dictionary = CardDB.get_card(id)
		var tile: Button = Tile.create(grid, Art.icon(id), tr(data["name_key"]), id == session.pocket,
				Vector2(206, 118), 66.0, Tokens.CARD_TYPE_COLORS[data["type"]])
		tile.name = "card_" + id
		tile.pressed.connect(func() -> void: _choose(session.character, id))
		tile.focus_entered.connect(_describe.bind(id))
		tile.mouse_entered.connect(_describe.bind(id))
		tile.mouse_exited.connect(func() -> void: _describe(session.pocket))
	_card_note = HBoxContainer.new()
	_card_note.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_note.custom_minimum_size.y = 64
	_picks.add_child(_card_note)
	_describe(session.pocket)
	if not focused.is_empty():
		var again: Node = _picks.find_child(focused, true, false)
		if again is Control:
			(again as Control).grab_focus.call_deferred()


## How the card under the cursor is used, in pictures and a few words.
func _describe(card: String) -> void:
	UiKit.clear(_card_note)
	if CardDB.get_card(card).is_empty():
		return
	Picto.strip(_card_note, Picto.card_tokens(card) + ["=  " + tr("CARD_%s_SHORT" % card.to_upper())], 56.0)


func _input(event: InputEvent) -> void:
	Picto.watch(event)


func _choose(character: String, pocket: String) -> void:
	session.choose(character, pocket)
	_refresh.call_deferred()


func _addresses() -> PackedStringArray:
	var found: PackedStringArray = []
	for address: String in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			found.append(address)
	return found
