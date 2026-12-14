# Bottom right: your one card with its key. Under the crosshair: rounds left, only while it
# matters (aiming, reloading or not full). Local only.
extends Control

const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const GUN_STAYS_S: float = 1.4

var view: MatchView
var session: ClientSession

var _card: PanelContainer = PanelContainer.new()
var _card_row: HBoxContainer = HBoxContainer.new()
var _gun: Control = Control.new()
var _held: String = "-"
var _gun_for: float = 0.0


func _ready() -> void:
	_card.add_theme_stylebox_override(&"panel", Style.sheet(20.0))
	_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_left = -52
	_card.offset_right = -52
	_card.offset_top = -40
	_card.offset_bottom = -40
	_card.rotation_degrees = 2.2
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_row)
	_card.visible = false
	_gun.set_anchors_preset(Control.PRESET_CENTER)
	_gun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gun.draw.connect(_draw_gun)
	add_child(_gun)


func _process(delta: float) -> void:
	visible = not session.me().is_empty()
	if not visible:
		return
	var card: String = view.actions.card()
	var key: String = card + ("+" if Picto.pad else "")
	if key != _held:
		_held = key
		_card.visible = not card.is_empty()
		if _card.visible:
			UiKit.clear(_card_row)
			Picto.strip(_card_row, [card, "=" + tr("CARD_" + card.to_upper()), "@card"], 54.0)
			_card.reset_size()
			Style.pop(_card, 1.12)
	var free: bool = session.me()["carrying"] == 0
	var busy: bool = free and (view.gunplay.aiming or _loading() or view.gunplay.ammo < int(view.gunplay.gun_data()["mag"]))
	_gun_for = GUN_STAYS_S if busy else _gun_for - delta
	_gun.visible = _gun_for > 0.0 and free and view.actions.running() and view.actions.own_action().is_empty()
	_gun.modulate.a = clampf(_gun_for * 3.0, 0.0, 1.0)
	_gun.queue_redraw()


func _loading() -> bool:
	return float(session.mine.get("reload", 0.0)) > session.time


## Rounds left as tally marks; a rule fills up while reloading.
func _draw_gun() -> void:
	if session.me().is_empty():
		return
	var gun: Dictionary = view.gunplay.gun_data()
	if _loading():
		var part: float = 1.0 - clampf((float(session.mine["reload"]) - session.time) / float(gun["reload_s"]), 0.0, 1.0)
		_gun.draw_rect(Rect2(-76, 46, 152, 10), Color(Tokens.NIGHT, 0.7))
		_gun.draw_rect(Rect2(-74, 48, 148 * part, 6), Tokens.PAPER)
		return
	var count: int = int(gun["mag"])
	var step: float = minf(13.0, 150.0 / count)
	for index: int in count:
		var area: Rect2 = Rect2(-step * count * 0.5 + index * step, 42, step * 0.5, 20)
		_gun.draw_rect(area.grow(2.0), Color(Tokens.NIGHT, 0.6))
		_gun.draw_rect(area, Tokens.PAPER if index < view.gunplay.ammo else Color(Tokens.PAPER, 0.22))
