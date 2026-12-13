# Turns buttons into requests: card selection, using the selected card, the E prompt at the
# target, discarding and tackling. Card control is always manual (spec 4.4).
class_name ActionController
extends Node

signal picker_wanted(title: String, options: Array, chosen: Callable)

const BUILDING_CARDS: Array[String] = ["deed", "alarm", "crowbar", "big_job", "swap_meet",
		"neon_sign", "double_lock", "sticky_step", "open_title", "quick_sale", "buyout", "condemned"]

var session: ClientSession
var view: MatchView
var selected: int = 0
var enabled: bool = true
var _holding: bool = false
## Seconds since this safe was first shown; presses are timed with it.
var safe_age: float = 0.0
var _safe_of: String = ""
var _discard_s: float = 0.0


func hand() -> Array:
	return session.mine.get("hand", [])


func card() -> Dictionary:
	var cards: Array = hand()
	return cards[selected] if selected < cards.size() else {}


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or session.me().is_empty():
		return
	if not session.mine.get("safe", {}).is_empty():
		if event.is_action_pressed(&"interact") or event.is_action_pressed(&"play_card"):
			session.request("press", {"t": safe_age, "rtt": Net.rtt})
		elif event.is_action_pressed(&"discard"):
			session.request("leave")
		return
	var count: int = maxi(hand().size(), 1)
	for slot: int in 7:
		if event.is_action_pressed("card_slot_%d" % (slot + 1)) and slot < hand().size():
			selected = slot
	if event.is_action_pressed(&"card_next"):
		selected = (selected + 1) % count
	elif event.is_action_pressed(&"card_prev"):
		selected = (selected + count - 1) % count
	elif event.is_action_pressed(&"play_card") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		play()
	elif event.is_action_pressed(&"interact"):
		var found: Dictionary = context()
		if not found.is_empty():
			_holding = true
			(found["act"] as Callable).call()
	elif event.is_action_released(&"interact") and _holding:
		_holding = false
		if not session.me().get("action", {}).is_empty():
			session.request("cancel")
	elif event.is_action_pressed(&"pick_left"):
		session.request("pick", {"index": 0})
	elif event.is_action_pressed(&"pick_right"):
		session.request("pick", {"index": 1})
	elif event.is_action_pressed(&"tackle"):
		view.tackle()


func _process(delta: float) -> void:
	var safe: Dictionary = session.mine.get("safe", {})
	var key: String = str(safe.get("building", "")) + str(safe.get("start", ""))
	if key != _safe_of:
		_safe_of = key
		safe_age = 0.0
	else:
		safe_age += delta
	selected = clampi(selected, 0, maxi(hand().size() - 1, 0))
	if enabled and Input.is_action_pressed(&"discard") and not card().is_empty():
		_discard_s += delta
		if _discard_s >= 0.5:
			_discard_s = -999.0
			session.request("discard", {"uid": card()["uid"]})
	elif not Input.is_action_pressed(&"discard"):
		_discard_s = 0.0


## The left mouse button: cards that take effect from where you stand.
func play() -> void:
	var held: Dictionary = card()
	if held.is_empty():
		return
	var id: String = held["id"]
	var args: Dictionary = {"uid": held["uid"]}
	if BUILDING_CARDS.has(id):
		view.toast(tr("HINT_HOLD_AT_DOOR"))
		return
	if CardDB.get_card(id).get("target", "") == "rival":
		var rivals: Array = []
		for peer: int in session.state["players"]:
			if peer != session.my_id():
				rivals.append([view.player_label(peer), peer])
		picker_wanted.emit(tr("PICK_RIVAL_ANY") if id != "collector" else tr("PICK_RIVAL"), rivals,
				func(peer: int) -> void:
					session.request("use", {"uid": held["uid"], "rival": peer}))
		return
	match id:
		"smoke_bomb":
			args["point"] = view.player.global_position + view.aim_flat() * Rules.f(&"smoke_bomb.throw_m")
		"stun_dart":
			args["dir"] = view.aim_flat()
		"grapple":
			args["point"] = view.aim_landing(Rules.f(&"grapple.range_m"))
	session.request("use", args)


## What E would do right now: {prompt, act}, or empty.
func context() -> Dictionary:
	# Nothing can be used during the warm-up count, so offer nothing.
	if session.me().is_empty() or view.layout == null or session.phase() < 2:
		return {}
	var at: Vector3 = view.player.global_position
	var reach: float = Rules.f(&"interact.range_m")
	var held: Dictionary = card()
	var board: Dictionary = session.state.get("board", {})
	var crate: Dictionary = board.get("crate", {})
	if not crate.is_empty() and crate["landed"] and CityLayout.flat_distance(at, Drops.SPOT) <= reach:
		return _option("PROMPT_CRATE", func() -> void: session.request("crate"))
	for line: Dictionary in view.layout.ziplines:
		if CityLayout.flat_distance(at, line["from"]) <= reach:
			return _option("PROMPT_ZIP", func() -> void: session.request("zip"))
	if held.is_empty():
		held = {"id": "", "uid": 0}
	if CityLayout.flat_distance(at, view.own_vault()) <= view.layout.n("vault_zone_m") and held["id"] == "cash_bundle":
		return _option("PROMPT_CASH", func() -> void: session.request("cash", {"uid": held["uid"]}))
	var building: String = view.layout.building_near(at, reach)
	if building.is_empty():
		return {}
	var job: Dictionary = board.get("job", {})
	if job.get("thief", 0) == session.my_id() and view.layout.buildings[building]["street"] == job["street"] \
			and not job["done"].has(building) and board["owners"][building] != session.my_id():
		return _option("PROMPT_JOB", func() -> void: session.request("job", {"target": building}))
	if not BUILDING_CARDS.has(held["id"]):
		return {}
	var use: Callable = func() -> void: session.request("use", {"uid": held["uid"], "target": building})
	if held["id"] == "swap_meet":
		use = func() -> void: _pick_swap(held["uid"], building)
	return _option("PROMPT_" + str(held["id"]).to_upper(), use)


func _pick_swap(uid: int, building: String) -> void:
	var options: Array = []
	for id: String in session.state["board"]["owners"]:
		if session.state["board"]["owners"][id] == session.my_id():
			options.append([view.building_label(id), id])
	if options.is_empty():
		view.toast(tr("HINT_NO_BUILDING"))
		return
	_holding = false
	picker_wanted.emit(tr("PICK_BUILDING"), options, func(own: String) -> void:
		session.request("use", {"uid": uid, "target": building, "own": own}))


func _option(key: String, act: Callable) -> Dictionary:
	return {"prompt": tr(key), "act": act}
