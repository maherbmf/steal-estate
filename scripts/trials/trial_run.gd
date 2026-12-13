# One solo time trial on top of the host's MatchSim: sets the course up and watches the steps.
# The rules themselves are the match's own; nothing here claims, cracks or banks anything.
extends RefCounted

const PATH: String = "res://data/trials/courses.json"
## Owner of the buildings to rob. Not a player: there are no bots.
const HOUSE: int = 999
const ALARM_PENALTY_S: float = 5.0
const REACH_M: float = 3.0
const FOREVER: float = 1.0e9

var course: Dictionary
var peer: int = 1
var step: int = 0
var penalty_s: float = 0.0
var finished: bool = false

var _spawn: Vector3
var _started_at: float = -1.0
var _ended_at: float = 0.0
var _marked: float = 0.0


static func courses() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string(PATH)) as Dictionary)["courses"]


static func find(id: String) -> Dictionary:
	for entry: Dictionary in courses():
		if entry["id"] == id:
			return entry
	return {}


static func point(at: Array) -> Vector3:
	return Vector3(at[0], 0, at[1])


## Turns a freshly started one-player match into this course.
func setup(sim: MatchSim, player_id: int, entry: Dictionary) -> void:
	course = entry
	peer = player_id
	step = 0
	penalty_s = 0.0
	finished = false
	_started_at = -1.0
	var player: SimPlayer = sim.players[peer]
	sim.phase = MatchSim.Phase.MAIN
	sim.phase_ends = FOREVER
	sim.next_drop_at = FOREVER
	sim.next_income_at = FOREVER
	player.next_draw_at = FOREVER
	player.hand.clear()
	player.offer.clear()
	player.carried = 0.0
	player.vault = 0.0
	_spawn = player.pos
	_marked = player.marked_until
	for house: Dictionary in course["house"]:
		sim.buildings[house["building"]] = {"owner": HOUSE, "alarm": house.get("alarm", false)}
	for street: String in course.get("penthouse", []):
		sim.streets[street]["penthouse"] = true
	Ownership.refresh(sim)
	for at: Array in course.get("traps", []):
		sim.traps[sim.new_id()] = {"owner": HOUSE, "pos": point(at), "expires": FOREVER}
	for entry_step: Dictionary in course["steps"]:
		if entry_step["do"] == "cash":
			sim.cash[sim.new_id()] = {"pos": point(entry_step["at"]), "amount": float(entry_step["amount"]),
					"expires": FOREVER, "floating": false, "from": 0, "ready_at": 0.0}
	for card_id: String in course.get("cards", []):
		_give(sim, card_id)
	_stand_dummy(sim)
	_supply(sim)


func current() -> Dictionary:
	return {} if finished or course.is_empty() else course["steps"][step]


## Seconds on the clock, penalties included. It starts with the first move.
func time(sim: MatchSim) -> float:
	if _started_at < 0.0:
		return 0.0
	return (_ended_at if finished else sim.now) - _started_at + penalty_s


## Call after every sim step.
func tick(sim: MatchSim) -> void:
	if finished or not sim.players.has(peer):
		return
	var player: SimPlayer = sim.players[peer]
	if _started_at < 0.0 and (CityLayout.flat_distance(player.pos, _spawn) > 0.3
			or not player.lunge.is_empty()):
		_started_at = sim.now
	if player.marked_until > _marked:
		_marked = player.marked_until
		penalty_s += ALARM_PENALTY_S
		sim.emit(&"trial_penalty", {"seconds": ALARM_PENALTY_S})
	if _done(sim, player, current()):
		sim.emit(&"trial_step", {"step": step})
		if step + 1 >= (course["steps"] as Array).size():
			finished = true
			_ended_at = sim.now
			return
		step += 1
		_stand_dummy(sim)
	# A deed that was lost (a swim) is back on its building: crack it again.
	if current()["do"] in ["bank", "reach"]:
		var crack_step: int = step
		while crack_step > 0 and course["steps"][crack_step]["do"] != "crack":
			crack_step -= 1
		var target: String = course["steps"][crack_step].get("building", "")
		if course["steps"][crack_step]["do"] == "crack" and not sim.deeds.has(target) \
				and sim.buildings[target]["owner"] != peer:
			step = crack_step
	_supply(sim)


func _done(sim: MatchSim, player: SimPlayer, entry: Dictionary) -> bool:
	match str(entry["do"]):
		"claim":
			return sim.buildings[entry["building"]]["owner"] == peer
		"cash":
			return player.vault >= float(entry["amount"])
		"dummy":
			if not sim.dummy.is_empty() and float(sim.dummy["health"]) <= 0.0:
				return true
			if player.lunge.is_empty():
				return false
			# The same reach as a tackle on a rival, against a prop.
			var progress: float = clampf((sim.now - player.lunge["start"]) / Rules.f(&"tackle.lunge_s"), 0.0, 1.0)
			var tip: Vector3 = (player.lunge["from"] as Vector3) \
					+ (player.lunge["dir"] as Vector3) * Rules.f(&"tackle.lunge_m") * progress
			return CityLayout.flat_distance(tip, point(entry["at"])) <= Rules.f(&"tackle.hit_radius_m")
		"crack":
			return Heists.carried_by(sim, peer) == entry["building"] \
					or sim.buildings[entry["building"]]["owner"] == peer
		"reach":
			return CityLayout.flat_distance(player.pos, point(entry["at"])) <= REACH_M
		"bank":
			return sim.buildings[entry["building"]]["owner"] == peer
	return false


## The practice target can be tackled or shot down.
func _stand_dummy(sim: MatchSim) -> void:
	sim.dummy.clear()
	if current().get("do", "") == "dummy":
		sim.dummy.merge({"pos": point(current()["at"]), "health": Rules.f(&"combat.health")})


## The card the current step needs, if any.
func wanted_card(sim: MatchSim) -> String:
	var entry: Dictionary = current()
	match str(entry.get("do", "")):
		"claim":
			return "deed"
		"crack":
			if sim.buildings[entry["building"]]["alarm"] \
					and not Gadgets.in_smoke(sim, sim.players[peer].pos):
				return "smoke_bomb"
			return "crowbar"
	return ""


## Keeps the cards a step needs in the hand, also after one was wasted.
func _supply(sim: MatchSim) -> void:
	var entry: Dictionary = current()
	var player: SimPlayer = sim.players[peer]
	if entry.is_empty() or player.lock != null or not player.action.is_empty():
		return
	match str(entry["do"]):
		"claim":
			_give(sim, "deed", sim.layout.buildings[entry["building"]]["street"])
		"crack":
			_give(sim, "crowbar")
			if sim.buildings[entry["building"]]["alarm"] and not Gadgets.in_smoke(sim, player.pos):
				_give(sim, "smoke_bomb")


func _give(sim: MatchSim, card_id: String, street: String = "") -> void:
	var player: SimPlayer = sim.players[peer]
	for card: Dictionary in player.hand:
		if card["id"] == card_id:
			return
	if card_id == "grapple":
		player.grapple_left = Rules.i(&"grapple.charges")
	player.hand.append(Deck.make(sim, card_id, street))
