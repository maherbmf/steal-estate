# In-match extras that sit above the HUD: pause menu, rival/building picker and the F1 panel.
class_name MatchOverlay
extends Node

const Help := preload("res://scripts/ui/help_screen.gd")

var view: MatchView
var _pause: VBoxContainer
var _pause_layer: CanvasLayer


func _ready() -> void:
	view.actions.picker_wanted.connect(_open_picker)
	_pause = UiKit.centered(self, 7)
	_pause_layer = _pause.get_parent().get_parent().get_parent() as CanvasLayer
	_pause.custom_minimum_size.x = 520
	UiKit.dim(_pause)
	UiKit.ribbon(_pause, tr("MENU_PAUSED"))
	UiKit.button(_pause, tr("MENU_RESUME"), _set_paused.bind(false), 44)
	UiKit.Style.paint_button(UiKit.button(_pause, tr("MENU_HELP"), func() -> void: add_child(Help.new())),
			Tokens.LOOT_GOLD)
	if SteamService.in_lobby():
		# Lets a friend who dropped out come back into their seat.
		UiKit.Style.paint_button(UiKit.button(_pause, tr("LOBBY_INVITE"), SteamService.invite),
				Tokens.CASH_MINT)
	UiKit.Style.paint_button(UiKit.button(_pause, tr("MENU_LEAVE"), Game.to_menu.bind("")), Tokens.SKY)
	UiKit.Style.paint_button(UiKit.button(_pause, tr("MENU_QUIT"), get_tree().quit), Tokens.ALARM_RED)
	_pause_layer.visible = false
	_add_tuning()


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
