# One short tip at a time, the first few times something can be done. It goes away
# for good once the player has done it. Local only.
extends Control

const Picto := preload("res://scripts/ui/picto.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
## How often something has to be done before its tip stops.
const ENOUGH: int = 2
## Tip -> the event that shows the player knows it.
const LEARNED: Dictionary = {"take": "picked_up", "home": "settled", "rob": "uprooted", "throw": "thrown",
		"chase": "tackle_hit", "card": "card_used", "mail": "mailbox_open"}

var view: MatchView
var session: ClientSession

var _box: PanelContainer = PanelContainer.new()
var _row: HBoxContainer = HBoxContainer.new()
var _shown: String = ""
var _since: float = 0.0


func _ready() -> void:
	_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_top = -168
	_box.offset_bottom = -168
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override(&"panel", Style.sheet(14.0, Tokens.PAPER, 0.7))
	add_child(_box)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_row)
	_box.visible = false
	session.game_event.connect(_on_event)


static func done(tip: String) -> int:
	return int(Settings.get_value("hints", tip, 0))


func _process(delta: float) -> void:
	_since += delta
	if _since < 0.4:
		return
	_since = 0.0
	var tip: String = _wanted()
	var key: String = tip + (" pad" if Picto.pad else "")
	if key == _shown:
		return
	_shown = key
	_box.visible = not tip.is_empty()
	if tip.is_empty():
		return
	UiKit.clear(_row)
	Picto.strip(_row, _keys(tip) + ["=" + tr("HINT_" + tip.to_upper())], 42.0)
	_box.reset_size()
	Style.pop(_box)


func _keys(tip: String) -> Array:
	match tip:
		"home": return []
		"rob": return ["&interact"]
		"throw": return ["@shoot"]
		"chase": return ["@tackle"]
		"card": return ["@card"]
		_: return ["@interact"]


## The most useful thing this player has not done yet. No tips during the lesson: it has its own.
func _wanted() -> String:
	var me: Dictionary = session.me()
	if me.is_empty() or session.phase() != MatchSim.Phase.DAY or view.lesson or not view.actions.own_action().is_empty() \
			or session.time < me["down"]:
		return ""
	var wanted: Array[String] = []
	if not (session.mine.get("stolen", []) as Array).is_empty():
		wanted.append("chase")
	if me["carrying"] != 0:
		wanted.append("home")
		if view.layout.street_at(view.me_at()) != view.my_slot():
			wanted.append("throw")
	else:
		if not view.actions.card().is_empty():
			wanted.append("card")
		var loose: bool = false
		var foreign: bool = false
		var houses: Dictionary = session.state["houses"]
		for id: int in houses:
			loose = loose or houses[id]["at"] == Houses.GROUND
			foreign = foreign or (houses[id]["at"] == Houses.LOT and houses[id]["slot"] != me["slot"])
		if loose:
			wanted.append("take")
		if foreign:
			wanted.append("rob")
	for tip: String in wanted:
		if done(tip) < ENOUGH:
			return tip
	return ""


func _on_event(type: String, data: Dictionary) -> void:
	if int(data.get("player", 0)) != session.my_id():
		return
	for tip: String in LEARNED:
		if LEARNED[tip] == type or (tip == "card" and type.begins_with("card_")):
			if done(tip) < ENOUGH:
				Settings.set_value("hints", tip, done(tip) + 1)
