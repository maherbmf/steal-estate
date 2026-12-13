# In-match extras that sit above the HUD: pause menu, rival/building picker and the F1 panel.
class_name MatchOverlay
extends Node

const Help := preload("res://scripts/ui/help_screen.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const SettingsScreen := preload("res://scripts/ui/settings_screen.gd")
const Lobby := preload("res://scripts/ui/lobby_screen.gd")
const TrialHost := preload("res://scripts/trials/trial_host.gd")

var view: MatchView
var _pause: VBoxContainer
var _pause_layer: CanvasLayer
var _people: VBoxContainer


func _ready() -> void:
	view.actions.picker_wanted.connect(_open_picker)
	_pause = UiKit.centered(self, 7)
	_pause_layer = _pause.get_parent().get_parent().get_parent() as CanvasLayer
	_pause.custom_minimum_size.x = 520
	UiKit.dim(_pause)
	var heading: HBoxContainer = Picto.strip(_pause, ["pause"], 110.0)
	heading.tooltip_text = tr("MENU_PAUSED")
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	Picto.on_button(UiKit.button(_pause, tr("MENU_RESUME"), _set_paused.bind(false), 44), "play")
	_entry("MENU_HELP", "help", Tokens.LOOT_GOLD, func() -> void: add_child(Help.new()))
	_entry("MENU_SETTINGS", "gear", Tokens.PAPER, _open_settings)
	if SteamService.in_lobby():
		# Lets a friend who dropped out come back into their seat.
		_entry("LOBBY_INVITE", "invite", Tokens.CASH_MINT, SteamService.invite)
	_entry("MENU_LEAVE", "leave", Tokens.SKY, Game.to_menu.bind(""))
	_entry("MENU_QUIT", "power", Tokens.ALARM_RED, get_tree().quit)
	if Net.online:
		_entry("PAUSE_PLAYERS", "friends", Tokens.PAPER, _toggle_people)
		_people = VBoxContainer.new()
		_people.add_theme_constant_override(&"separation", 8)
		_people.visible = false
		_pause.add_child(_people)
		view.session.lobby_changed.connect(_fill_people)
	_pause_layer.visible = false
	# Tuning changes the rules, which would make a trial time worthless.
	if not Game.host is TrialHost:
		_add_tuning()
	Game.state_changed.connect(_on_state)


## A menu left open when time runs out must not sit on top of the results.
func _on_state(state: Game.State) -> void:
	if state != Game.State.RESULTS:
		return
	_pause_layer.visible = false
	for child: Node in get_children():
		if child is Picker or child is Help or child is SettingsScreen:
			child.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _toggle_people() -> void:
	_people.visible = not _people.visible
	_fill_people()


## Everyone else, with mute, report and (for the host) kick.
func _fill_people() -> void:
	if not _people.visible:
		return
	UiKit.clear(_people)
	var session: ClientSession = view.session
	for peer: int in session.lobby:
		if peer == session.my_id():
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		_people.add_child(row)
		var who: Label = UiKit.label(row, str(session.lobby[peer]["name"]), UiKit.SMALL, Tokens.INK)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		Lobby.social_buttons(row, session, peer)


func _entry(key: String, icon: String, color: Color, action: Callable) -> void:
	UiKit.Style.paint_button(Picto.on_button(UiKit.button(_pause, tr(key), action), icon), color)


func _open_settings() -> void:
	var opener: Control = get_viewport().gui_get_focus_owner()
	var screen: SettingsScreen = SettingsScreen.new()
	if opener != null:
		screen.closed.connect(opener.grab_focus)
	add_child(screen)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and Game.state == Game.State.MATCH:
		_set_paused(not _pause_layer.visible)
	elif event is InputEventMouseButton and event.is_pressed() and not _pause_layer.visible \
			and Game.state == Game.State.MATCH:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_paused(on: bool) -> void:
	_pause_layer.visible = on
	view.set_input_enabled(not on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if on:
		(_pause.get_child(1) as Button).grab_focus()
		UiKit.Style.pop(_pause.get_parent() as Control, 0.9)


func _open_picker(title: String, options: Array, chosen: Callable) -> void:
	var picker: Picker = Picker.new()
	add_child(picker)
	view.set_input_enabled(false)
	picker.closed.connect(view.set_input_enabled.bind(true))
	picker.open(title, options, chosen)


func _add_tuning() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 2
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiKit.style(Color(Tokens.VAULT_NAVY, 0.88), 24.0))
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -756
	panel.offset_right = -16
	panel.offset_top = 16
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	layer.add_child(panel)
	layer.set_script(load("res://scripts/ui/tuning_panel.gd"))
	layer.set("panel", panel)
	add_child(layer)
