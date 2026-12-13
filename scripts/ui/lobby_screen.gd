# Lobby: who is here, character and hidden pocket card pick, start (host). Local only.
class_name LobbyScreen
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Backdrop := preload("res://scripts/ui/backdrop.gd")
const Tile := preload("res://scripts/ui/pick_tile.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const Social := preload("res://scripts/net/social.gd")
const POCKET_COLUMNS: int = 8
const DECK_COLUMNS: int = 8
const SMALL_TILE: Vector2 = Vector2(118, 92)

var session: ClientSession
var _players: VBoxContainer
var _picks: VBoxContainer
var _card_note: HBoxContainer
var _summary: HBoxContainer
var _board: VBoxContainer
var _start: Button
## The host is looking at city, modifiers and deck instead of their own picks.
var _setup_open: bool = false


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
	_board = VBoxContainer.new()
	left.add_child(_board)
	_players = VBoxContainer.new()
	_players.add_theme_constant_override(&"separation", 10)
	_players.custom_minimum_size.y = 440
	left.add_child(_players)
	_summary = HBoxContainer.new()
	_summary.add_theme_constant_override(&"separation", 14)
	left.add_child(_summary)
	if Net.is_host():
		var start: Button = UiKit.button(left, tr("LOBBY_START"), Game.start_match, 48)
		Picto.on_button(start, "play", 64)
		_start = start
		var setup: Button = UiKit.button(left, tr("LOBBY_MATCH"), _toggle_setup)
		UiKit.Style.paint_button(Picto.on_button(setup, "gear"), Tokens.SKY)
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
	session.board_changed.connect(_refresh_board)
	_refresh()


func _refresh() -> void:
	# The picks are rebuilt, so remember where a gamepad was.
	var focus: Control = get_viewport().gui_get_focus_owner()
	var focused: String = str(focus.name) if focus != null and _picks.is_ancestor_of(focus) else ""
	_refresh_summary()
	_refresh_board()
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
		if entry.get("waiting", false):
			Art.rect(row, Art.icon("hourglass"), 48.0)
		if peer != session.my_id():
			social_buttons(row, session, peer)

	UiKit.clear(_picks)
	if _setup_open and Game.host != null:
		_build_setup()
	else:
		_build_picks()
	if not focused.is_empty():
		var again: Node = _picks.find_child(focused, true, false)
		if again is Control:
			(again as Control).grab_focus.call_deferred()


func _build_picks() -> void:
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
	grid.columns = POCKET_COLUMNS
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 16)
	_picks.add_child(grid)
	var cards: Array = CardDB.pocket_cards(session.options.get("cards", []))
	cards.sort()
	for id: String in cards:
		var data: Dictionary = CardDB.get_card(id)
		var tile: Button = Tile.create(grid, Art.icon(id), tr(data["name_key"]), id == session.pocket,
				SMALL_TILE, 60.0, Tokens.CARD_TYPE_COLORS[data["type"]])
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


## Host only: the city, the modifier switch and which optional cards are in the deck.
func _build_setup() -> void:
	var options: Dictionary = Game.host.options
	var cities: HBoxContainer = HBoxContainer.new()
	cities.add_theme_constant_override(&"separation", 16)
	_picks.add_child(cities)
	for id: String in CityLayout.CITIES:
		var tile: Button = Tile.create(cities, Art.icon("street3" if id == CityLayout.CITIES[0] else "tower"),
				tr("CITY_" + id.to_upper()), id == options["city"], Vector2(320, 160), 96.0, Tokens.SKY)
		tile.name = "city_" + id
		tile.pressed.connect(_set_options.bind(options["cards"], id, options["modifier"]))
	var random: bool = options["modifier"] == "random"
	var modifier: Button = Tile.create(cities, Art.icon("dial"), tr("LOBBY_MODIFIERS"), random,
			Vector2(320, 160), 96.0, Tokens.CASH_MINT)
	modifier.name = "modifier"
	modifier.pressed.connect(_set_options.bind(options["cards"], options["city"], "off" if random else "random"))
	var heading: HBoxContainer = Picto.strip(_picks, ["bag"], 56.0)
	heading.alignment = BoxContainer.ALIGNMENT_BEGIN
	UiKit.label(heading, tr("LOBBY_DECK"), UiKit.SMALL, Tokens.INK)
	var grid: GridContainer = GridContainer.new()
	grid.columns = DECK_COLUMNS
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 16)
	_picks.add_child(grid)
	for id: String in CardDB.optional_ids():
		var data: Dictionary = CardDB.get_card(id)
		var on: bool = (options["cards"] as Array).has(id)
		var tile: Button = Tile.create(grid, Art.icon(id), tr(data["name_key"]), on, SMALL_TILE, 60.0,
				Tokens.CARD_TYPE_COLORS[data["type"]])
		tile.name = "deck_" + id
		var next: Array = (options["cards"] as Array).duplicate()
		if on:
			next.erase(id)
		else:
			next.append(id)
		tile.pressed.connect(_set_options.bind(next, options["city"], options["modifier"]))
		tile.focus_entered.connect(_describe.bind(id))
		tile.mouse_entered.connect(_describe.bind(id))
	_card_note = HBoxContainer.new()
	_card_note.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_note.custom_minimum_size.y = 64
	_picks.add_child(_card_note)


func _set_options(cards: Array, city: String, modifier: String) -> void:
	# Deferred: the host answers by rebuilding the tile that was just pressed.
	_apply_options.call_deferred(cards, city, modifier)


func _apply_options(cards: Array, city: String, modifier: String) -> void:
	if Game.host == null:
		return
	Game.host.set_options(cards, city, modifier)
	Settings.set_value("lobby", "options", Game.host.options)


func _toggle_setup() -> void:
	_setup_open = not _setup_open
	_refresh()


## What everyone should know about the next match: city, modifier, size of the deck.
func _refresh_summary() -> void:
	UiKit.clear(_summary)
	if session.options.is_empty():
		return
	Art.rect(_summary, Art.icon("street3"), 48.0)
	UiKit.label(_summary, tr("CITY_" + str(session.options["city"]).to_upper()), UiKit.SMALL, Tokens.INK)
	if session.options["modifier"] == "random":
		var dial: TextureRect = Art.rect(_summary, Art.icon("dial"), 48.0)
		dial.tooltip_text = tr("LOBBY_MODIFIERS")
		dial.mouse_filter = Control.MOUSE_FILTER_PASS
	var deck: TextureRect = Art.rect(_summary, Art.icon("bag"), 48.0)
	deck.tooltip_text = tr("LOBBY_DECK")
	deck.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.label(_summary, "+%d" % (session.options["cards"] as Array).size(), UiKit.SMALL, Tokens.INK)


## For someone who joined mid-match: streets held by each player, until it ends.
func _refresh_board() -> void:
	UiKit.clear(_board)
	if _start != null:
		_start.visible = not session.running
	if not session.running:
		return
	var banner: HBoxContainer = Picto.strip(_board, ["eye", "hourglass"], 56.0)
	UiKit.label(banner, tr("LOBBY_RUNNING"), UiKit.SMALL, Tokens.INK)
	var players: Dictionary = session.board.get("players", {})
	for peer: int in players:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		_board.add_child(row)
		Art.rect(row, Art.portrait(players[peer]["character"]), 40.0)
		UiKit.label(row, str(players[peer]["name"]), UiKit.SMALL, Tokens.INK)
		for count: int in int(players[peer]["streets"]):
			Art.rect(row, Art.icon("street3"), 40.0)


## Mute, report and (host only) kick for one other player; also used by the pause menu.
static func social_buttons(row: HBoxContainer, from: ClientSession, peer: int) -> void:
	var entry: Dictionary = from.lobby[peer]
	var muted: bool = entry.get("muted", false)
	var mute: Button = _icon_button(row, "eyeoff", "LOBBY_UNMUTE" if muted else "LOBBY_MUTE",
			Tokens.LOOT_GOLD if muted else Color.WHITE)
	mute.name = "mute_%d" % peer
	mute.pressed.connect(func() -> void: from.set_muted.call_deferred(peer, not muted))
	var report: Button = _icon_button(row, "warn", "LOBBY_REPORT", Color.WHITE)
	report.name = "report_%d" % peer
	report.pressed.connect(func() -> void:
		if Social.report(entry.get("real_name", entry["name"]), entry.get("sid", 0)):
			report.disabled = true
			report.tooltip_text = report.tr("LOBBY_REPORTED"))
	if Game.host != null:
		var kick: Button = _icon_button(row, "leave", "LOBBY_KICK", Tokens.ALARM_RED)
		kick.name = "kick_%d" % peer
		# can_kick also holds a short pause between kicks; an early press does nothing.
		kick.disabled = Game.host.kicks_used >= HostSession.KICK_MAX
		kick.pressed.connect(func() -> void:
			if Game.host != null:
				Game.host.kick.call_deferred(peer))


static func _icon_button(row: HBoxContainer, icon: String, key: String, color: Color) -> Button:
	var node: Button = Button.new()
	node.custom_minimum_size = Vector2(60, 56)
	node.tooltip_text = row.tr(key)
	UiKit.Style.paint_button(node, color)
	row.add_child(node)
	# A child, not Button.icon: the button's padding would shrink it to a dot.
	var picture: TextureRect = Art.rect(node, Art.icon(icon), 40.0)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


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
