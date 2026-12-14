# The guided lesson: alone in the waiting room, one small job at a time, each done by playing.
# Offline only, so it may set the town up through the host's own match.
extends Node

const Picto := preload("res://scripts/ui/picto.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
## Step -> pictures. The words are LEARN_<STEP> in the strings file.
const STEPS: Array = [
	["take", ["@interact", "donut"]], ["home", ["carry", ">", "house"]],
	["throw", ["@shoot", "throw"]], ["rob", ["&interact", "star"]],
	["tackle", ["@tackle", "tackle"]], ["set", ["donut", "donut", "donut"]],
	["mail", ["@interact", "card"]], ["card", ["@card"]],
]

var view: MatchView
var host: HostSession

var _step: int = -1
var _next: int = 0
var _neighbour: int = 0
var _box: PanelContainer
var _row: HBoxContainer
var _count: Label
var _wait: float = 0.6
var _finished: bool = false


func _ready() -> void:
	view.lesson = true
	var sim: MatchSim = host.sim
	for id: int in sim.houses.keys():
		sim.remove_house(id)
	for index: int in 3:
		Houses.add(sim, "donut", 1, sim.square_spot())
	_neighbour = (view.my_slot_now(sim) + 1) % sim.layout.count
	for entry: Array in [[0, "donut", 2], [1, "fish", 1], [2, "pizza", 1], [3, "donut", 1]]:
		var id: int = Houses.add(sim, entry[1], entry[2], Vector3.ZERO)
		var place: Dictionary = sim.layout.lot(_neighbour, entry[0])
		sim.houses[id].merge({"at": Houses.LOT, "slot": _neighbour, "lot": entry[0],
				"pos": place["pos"], "yaw": place["yaw"]}, true)
	_build()
	view.session.game_event.connect(_on_event)


func _build() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_box = PanelContainer.new()
	_box.theme = Style.theme()
	var look: StyleBoxFlat = Style.sheet(20.0)
	look.content_margin_left = 32.0
	look.content_margin_right = 36.0
	_box.add_theme_stylebox_override(&"panel", look)
	_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.offset_top = 26
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_box)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 24)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(line)
	_count = UiKit.typed(line, "", 30, Tokens.INK_SOFT)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_row)
	_box.visible = false


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_open(_next)
		return
	if _finished or view.session.me().is_empty():
		return
	view.goal = _goal()
	if _is_done():
		_advance()


func _open(step: int) -> void:
	_step = step
	_finished = step >= STEPS.size()
	_box.visible = true
	_count.text = "" if _finished else "%d/%d" % [step + 1, STEPS.size()]
	UiKit.clear(_row)
	if _finished:
		view.goal = Vector3.INF
		Settings.set_value("player", "learned", true)
		Picto.strip(_row, ["=" + tr("LEARN_DONE"), "@pause"], 56.0)
		Vfx.play(view, "set_complete", view.me_at(), Tokens.LOOT_GOLD)
		Feedback.play(&"set_complete")
	else:
		Picto.strip(_row, STEPS[step][1] + ["=" + tr("LEARN_" + str(STEPS[step][0]).to_upper())], 56.0)
	_box.reset_size()
	Style.pop(_box, 0.94)


func _advance() -> void:
	if _wait > 0.0 or _finished:
		return
	Feedback.play(&"rank_up")
	_next = _step + 1
	_wait = 1.0


func _name() -> String:
	return str(STEPS[_step][0]) if _step >= 0 and _step < STEPS.size() else ""


func _is_done() -> bool:
	match _name():
		"take":
			return view.actions.carrying() != 0
		"home":
			return not view.session.street(view.my_slot()).is_empty()
		"set":
			return not Houses.in_sets(view.session.street(view.my_slot())).is_empty()
		"card":
			return view.actions.card().is_empty()
		"mail":
			return not view.actions.card().is_empty()
	return false


func _on_event(type: String, data: Dictionary) -> void:
	if int(data.get("player", 0)) != view.session.my_id() or _wait > 0.0:
		return
	if (_name() == "throw" and type == "thrown") or (_name() == "rob" and type == "uprooted") \
			or (_name() == "tackle" and type == "tackle_start"):
		_advance()


## Where the arrow points for this step.
func _goal() -> Vector3:
	var home: Vector3 = view.layout.on_street(view.my_slot(), view.layout.gate_r + 2.0, 0.0)
	var busy: bool = view.actions.carrying() != 0
	match _name():
		"take", "throw":
			return Vector3.INF if busy else _nearest([Houses.GROUND, Houses.WATER], "")
		"home":
			return home if busy else _nearest([Houses.GROUND, Houses.WATER], "")
		"rob":
			return home if busy else _nearest([Houses.LOT], "")
		"set":
			return home if busy else _nearest([Houses.GROUND, Houses.WATER, Houses.LOT], "donut")
		"mail":
			var best: Vector3 = Vector3.INF
			for box: Vector3 in view.layout.mailboxes:
				if best == Vector3.INF or box.distance_to(view.me_at()) < best.distance_to(view.me_at()):
					best = box
			return best
	return Vector3.INF


func _nearest(where: Array, kind: String) -> Vector3:
	var best: Vector3 = Vector3.INF
	var houses: Dictionary = view.session.state["houses"]
	for id: int in houses:
		var house: Dictionary = houses[id]
		if not house["at"] in where or (not kind.is_empty() and house["kind"] != kind) \
				or (house["at"] == Houses.LOT and house["slot"] == view.my_slot()) or not view.houses.has(id):
			continue
		var at: Vector3 = (view.houses[id] as Node3D).position
		if best == Vector3.INF or at.distance_to(view.me_at()) < best.distance_to(view.me_at()):
			best = at
	return best
