# Payday: the camera visits every street, the houses hop one after the other and drop their
# coins. The same show on every machine, timed by the host's clock. Cosmetic; the coins were
# already added by the host.
extends Node3D

const INTRO_S: float = 1.1

var view: MatchView
## The "payday" event while the show runs, else empty.
var data: Dictionary = {}

var _camera: Camera3D = Camera3D.new()
## Peer id -> coins counted so far on top of "before".
var _counted: Dictionary = {}
var _popped: Dictionary = {}
var _spot: int = -1


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.fov = 58.0
	add_child(_camera)
	view.session.game_event.connect(_on_event)


func running() -> bool:
	return not data.is_empty()


func elapsed() -> float:
	return view.session.time - float(data["start"]) if running() else 0.0


## All streets have been shown; time for the ranking.
func at_ranking() -> bool:
	return running() and elapsed() >= INTRO_S + (data["rows"] as Array).size() * _street_s()


## Whose street is on screen, 0 before and after.
func current() -> int:
	return int(data["rows"][_spot]["id"]) if running() and _spot >= 0 and _spot < (data["rows"] as Array).size() else 0


func coins_of(peer: int) -> int:
	if running():
		for row: Dictionary in data["rows"]:
			if row["id"] == peer:
				return int(row["before"]) + int(_counted.get(peer, 0))
	return int(view.session.state["players"].get(peer, {}).get("coins", 0))


func _street_s() -> float:
	return Rules.f(&"match.payday_per_street_s")


func _on_event(type: String, event: Dictionary) -> void:
	if type == "payday":
		data = event
		_counted.clear()
		_popped.clear()
		_spot = -1
		_camera.current = true
	elif type in ["morning", "match_over"]:
		_stop(type == "morning")


func _stop(back_to_player: bool) -> void:
	if data.is_empty():
		return
	view.town.show_gate(_spot_slot(), true)
	data = {}
	if back_to_player and view.camera != null:
		view.camera.camera.current = true
	elif back_to_player and view._watch_camera != null:
		view._watch_camera.current = true


func _process(_delta: float) -> void:
	if not running():
		return
	var time: float = elapsed()
	var rows: Array = data["rows"]
	var street: int = floori((time - INTRO_S) / _street_s())
	if time < INTRO_S or street >= rows.size():
		_show_square(time)
		view.town.show_gate(_spot_slot(), true)
		_spot = rows.size() if street >= rows.size() else -1
		return
	if _spot != street:
		view.town.show_gate(_spot_slot(), true)
		view.town.show_gate(row_slot(street), false)
	_spot = street
	var row: Dictionary = rows[street]
	var part: float = fposmod(time - INTRO_S, _street_s()) / _street_s()
	_show_street(row["slot"], part)
	var houses: Array = row["houses"]
	for index: int in houses.size():
		if part >= 0.16 + 0.6 * (float(index) / maxf(houses.size(), 1.0)) and not _popped.has(houses[index][0]):
			_pop(row, houses[index][0], houses[index][1], index)
	if houses.is_empty() and part > 0.2 and not _popped.has(-street - 1):
		_popped[-street - 1] = true
		Feedback.play(&"empty_street")


func _pop(row: Dictionary, id: int, coins: int, index: int) -> void:
	_popped[id] = true
	_counted[row["id"]] = int(_counted.get(row["id"], 0)) + coins
	var house: HouseView = view.houses.get(id)
	if house == null:
		return
	house.hop(house.position, 0.34, 1.5)
	house.feel("happy", 3.0)
	var at: Vector3 = house.position + Vector3.UP * (house.height() + 1.0)
	Vfx.play(self, "coins_big" if coins >= 6 else "coins", at, Tokens.LOOT_GOLD)
	Feedback.play_pitched(&"coin_tick", 1.0 + index * 0.09)
	if coins >= 6:
		Feedback.play(&"coin_shower")
	_number(at + Vector3.UP * 1.1, "+$%d" % coins, view.is_golden(id))


func _number(at: Vector3, text: String, golden: bool) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font = UiKit.Style.sign_font()
	label.font_size = 150
	label.outline_size = 30
	label.pixel_size = 0.011 if golden else 0.0085
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Tokens.LOOT_GOLD if golden else Tokens.PAPER
	label.outline_modulate = Tokens.NIGHT
	label.position = at
	add_child(label)
	label.scale = Vector3.ONE * 0.3
	var tween: Tween = label.create_tween()
	tween.tween_property(label, ^"scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, ^"position:y", at.y + 1.2, 0.8)
	tween.tween_property(label, ^"modulate:a", 0.0, 0.25)
	tween.tween_callback(label.queue_free)


func row_slot(index: int) -> int:
	var rows: Array = data.get("rows", [])
	return int(rows[index]["slot"]) if index >= 0 and index < rows.size() else -1


func _spot_slot() -> int:
	return row_slot(_spot)


## From just outside the gate, high enough to see all six lots, drifting slowly inwards.
func _show_street(slot: int, part: float) -> void:
	var from: Vector3 = view.layout.on_street(slot, view.layout.gate_r - 4.6 + part * 2.0, 0.0) + Vector3.UP * 12.2
	_camera.look_at_from_position(from, view.layout.on_street(slot, view.layout.gate_r + 9.0, 0.0) + Vector3.UP * 0.6)


func _show_square(time: float) -> void:
	var angle: float = 0.6 + time * 0.07
	var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
	_camera.look_at_from_position(out * 25.0 + Vector3.UP * 12.0, Vector3.UP * 8.0)
