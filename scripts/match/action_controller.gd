# Turns buttons into requests: E for houses and mailboxes, click to throw, Q for the card, F to
# tackle. One button always does the one obvious thing in front of you.
class_name ActionController
extends Node

const Combo := preload("res://scripts/match/throw_arc.gd")

var session: ClientSession
var view: MatchView
var enabled: bool = true

## The house being pulled right now as this machine sees it: {house, seconds, held, rob, start}. Timed on the match clock,
## which a stutter of this computer does not run ahead of.
var _pull: Dictionary = {}
var _target: int = 0
var _arc: Combo


func _ready() -> void:
	_arc = Combo.new()
	add_child(_arc)


func own_action() -> Dictionary:
	return _pull


func drop_action() -> void:
	_pull = {}


func carrying() -> int:
	return int(session.me().get("carrying", 0))


func card() -> String:
	return str(session.mine.get("card", ""))


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or session.me().is_empty() or not running():
		return
	if event.is_action_pressed(&"interact"):
		if not _pull.is_empty():
			# Toggle mode: the second press lets go.
			_let_go()
		else:
			_use()
	elif event.is_action_released(&"interact") and not _toggles():
		_let_go()
	elif event.is_action_pressed(&"shoot") and carrying() != 0:
		session.send_move(view.player.global_position, view.camera.yaw)
		session.request("throw", {"dir": view.aim_flat()})
		view.gunplay.hold_fire(0.45)
	elif event.is_action_pressed(&"tackle"):
		view.tackle()
	elif event.is_action_pressed(&"card") and not card().is_empty():
		session.send_move(view.player.global_position, view.camera.yaw)
		session.request("card", {"dir": view.aim_flat(), "house": _target})


func running() -> bool:
	return session.phase() in [MatchSim.Phase.WARMUP, MatchSim.Phase.DAY]


func _toggles() -> bool:
	return bool(Settings.get_value("accessibility", "toggle_interact", false))


func _use() -> void:
	var found: Dictionary = context()
	if found.is_empty():
		return
	session.send_move(view.player.global_position, view.camera.yaw)
	match str(found["kind"]):
		"rob", "take", "move":
			var house: Dictionary = session.state["houses"][found["house"]]
			var seconds: float = Rules.f(&"houses.grab_s")
			if found["kind"] == "rob":
				seconds = float((Rules.value(&"houses.uproot_s") as Array)[int(house["floors"]) - 1])
			elif found["kind"] == "move":
				seconds = Rules.f(&"houses.own_grab_s")
			_pull = {"house": found["house"], "seconds": seconds, "held": 0.0, "rob": found["kind"] == "rob",
					"start": session.time, "seen": false}
			session.request("grab", {"house": found["house"]})
			if found["kind"] == "rob":
				Feedback.play(&"grab")
		"mail":
			session.request("mail", {"box": found["box"]})
		"put", "swap":
			session.request("put", {"swap": found.get("house", 0)})


func _let_go() -> void:
	if _pull.is_empty():
		return
	# A quick tap is enough for a loose house: only robberies need the button held.
	if not _pull["rob"]:
		return
	session.request("release", {"held": session.time - float(_pull["start"])})
	_pull = {}


func _process(_delta: float) -> void:
	if view.player == null or session.me().is_empty():
		return
	_tick_pull()
	_target = _find_target()
	var me: Dictionary = session.me()
	var floors: int = 0
	if me["carrying"] != 0 and session.state["houses"].has(me["carrying"]):
		floors = session.state["houses"][me["carrying"]]["floors"]
	_arc.show_for(view, floors if enabled and running() and Input.is_action_pressed(&"aim") else 0)


func _tick_pull() -> void:
	if _pull.is_empty():
		return
	_pull["held"] = session.time - float(_pull["start"])
	var action: Dictionary = session.me().get("action", {})
	if not action.is_empty():
		_pull["seen"] = true
	# Over on the host: done, or somebody knocked us away.
	var late: bool = float(_pull["held"]) > float(_pull["seconds"]) + 0.6 + Net.rtt
	if carrying() != 0 or session.time < session.me()["down"] or (action.is_empty() and _pull["seen"]) or late \
			or not session.state["houses"].has(_pull["house"]) or not running():
		_pull = {}
	elif not enabled:
		_let_go()


func target_house() -> int:
	return _target if enabled and _pull.is_empty() else 0


## The nearest house within reach, with those in front of the camera first.
func _find_target() -> int:
	if carrying() != 0 or session.time < session.me()["down"]:
		return 0
	var at: Vector3 = view.player.global_position
	var forward: Vector3 = view.aim_flat()
	var best: int = 0
	var score: float = INF
	var houses: Dictionary = session.state["houses"]
	for id: int in houses:
		var house: Dictionary = houses[id]
		if not house["at"] in [Houses.LOT, Houses.GROUND, Houses.WATER]:
			continue
		var there: Vector3 = Houses.water_point(house, session.time) if house["at"] == Houses.WATER else house["pos"]
		var offset: Vector3 = TownLayout.flat(there - at)
		var distance: float = offset.length()
		if distance > Rules.f(&"houses.reach_m"):
			continue
		var value: float = distance - offset.normalized().dot(forward) * 1.6
		if value < score:
			score = value
			best = id
	return best


## What E would do right now: {kind, prompt, house or box}, or empty.
func context() -> Dictionary:
	if session.me().is_empty() or not running() or view.player == null:
		return {}
	var at: Vector3 = view.player.global_position
	var slot: int = view.my_slot()
	if carrying() != 0:
		if view.layout.street_at(at) != slot:
			return {"kind": "put", "prompt": "PROMPT_PUT"}
		var street: Array = session.street(slot)
		if street.size() < Rules.i(&"houses.lots"):
			return {"kind": "put", "prompt": "PROMPT_PLACE"}
		var weakest: int = _nearest_own(street, at)
		return {"kind": "swap", "prompt": "PROMPT_SWAP", "house": weakest} if weakest != 0 else {}
	for box: int in view.layout.mailboxes.size():
		if TownLayout.flat_distance(at, view.layout.mailboxes[box]) <= Rules.f(&"cards.mailbox_reach_m") \
				and session.time >= float(session.state["items"]["mail"][box]) and card().is_empty():
			return {"kind": "mail", "prompt": "PROMPT_MAIL", "box": box}
	if _target == 0:
		return {}
	var house: Dictionary = session.state["houses"][_target]
	if house["at"] != Houses.LOT:
		return {"kind": "take", "prompt": "PROMPT_TAKE", "house": _target}
	if house["slot"] == slot:
		return {"kind": "move", "prompt": "PROMPT_MOVE", "house": _target}
	return {"kind": "rob", "prompt": "PROMPT_ROB", "house": _target}


func _nearest_own(street: Array, at: Vector3) -> int:
	var best: int = 0
	var near: float = 4.6
	for entry: Array in street:
		var distance: float = TownLayout.flat_distance(at, entry[1]["pos"])
		if distance < near:
			near = distance
			best = entry[0]
	return best
