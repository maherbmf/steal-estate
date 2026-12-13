# Crowbar, the safe, carried Deed items, The Big Job and Swap Meet.
class_name Heists
extends RefCounted


static func begin(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String) -> String:
	if not CardActions.at_door(sim, player, target):
		return "go to the door"
	var owner: int = Ownership.owner_of(sim, target)
	if owner == 0 or owner == player.id:
		return "needs a rival building"
	if carried_by(sim, player.id) != "":
		return "bank your deed first"
	var job: bool = card["id"] == "big_job"
	if job:
		var street: String = sim.layout.buildings[target]["street"]
		if sim.streets[street]["owner"] != owner:
			return "needs a complete rival street"
		if not sim.big_job.is_empty():
			return "a Big Job is already running"
		sim.big_job = {"thief": player.id, "street": street, "done": [], "resume_until": 0.0}
		CardActions.spend(sim, player, card)
		sim.emit(&"big_job", {"player": player.id, "street": street})
	_hold_to_crack(sim, player, 0 if job else card["uid"], target)
	return ""


## Next stage of a running Big Job; needs no card.
static func continue_job(sim: MatchSim, player: SimPlayer, target: String) -> String:
	if sim.big_job.get("thief", 0) != player.id:
		return "no job running"
	if not player.can_act(sim.now) or not player.action.is_empty():
		return "busy"
	if not CardActions.at_door(sim, player, target) or sim.deeds.has(target) \
			or sim.layout.buildings[target]["street"] != sim.big_job["street"] \
			or sim.big_job["done"].has(target):
		return "not a target"
	if carried_by(sim, player.id) != "":
		return "bank your deed first"
	sim.big_job["resume_until"] = 0.0
	_hold_to_crack(sim, player, 0, target)
	return ""


static func open_safe(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String) -> void:
	var owner: int = Ownership.owner_of(sim, target)
	var job: bool = sim.big_job.get("thief", 0) == player.id \
			and sim.layout.buildings[target]["street"] == sim.big_job["street"]
	if owner == 0 or owner == player.id or (card.is_empty() and not job):
		return
	if not card.is_empty():
		CardActions.spend(sim, player, card)
	sim.match_log.count("steals", "attempted")
	var debt: bool = Ownership.is_debt_target(sim, target)
	if sim.buildings[target]["alarm"] and not debt:
		_trip_alarm(sim, player, target, owner)
		return
	var stops: int = Rules.i(&"big_job.stops_per_stage") if job else Rules.i(&"crack.stops")
	if sim.streets[sim.layout.buildings[target]["street"]]["penthouse"]:
		stops += 1
	if debt:
		stops = ceili(stops * 0.5)
	var rush: bool = sim.phase == MatchSim.Phase.RUSH
	var factor: float = Rules.f(&"crack.rush_time_factor") if rush else 1.0
	player.lock = DialLock.new()
	player.lock.begin(sim.rng.randi(), {"stops": stops, "zone_deg": Rules.f(&"crack.zone_deg"),
			"zone_shrink_deg": Rules.f(&"crack.zone_shrink_deg"),
			"miss_penalty_s": Rules.f(&"crack.miss_penalty_s") * factor,
			"needle_dps": Rules.f(&"crack.needle_dps") / factor,
			"speed_step": Rules.f(&"crack.speed_step")})
	player.crack = {"building": target, "start": sim.now,
			"alert_at": sim.now + Rules.f(&"crack.owner_alert_delay_s"), "alerted": false}


static func press(sim: MatchSim, player: SimPlayer, time: float, rtt: float) -> String:
	if player.lock == null:
		return "no safe open"
	# The press was made on the client's clock, which runs up to one round trip behind.
	var elapsed: float = sim.now - player.crack["start"]
	var slack: float = Rules.f(&"crack.latency_tolerance_ms") / 1000.0
	if time > elapsed + slack or time < elapsed - rtt - slack * 2.0:
		return "too late"
	var outcome: String = player.lock.on_press(time)
	if outcome == "ignored":
		return "ignored"
	var building: String = player.crack["building"]
	sim.emit(StringName("crack_" + ("success" if outcome == "done" else outcome)),
			{"player": player.id, "pos": player.pos})
	if outcome == "done":
		player.lock = null
		player.crack = {}
		_succeed(sim, player, building)
	return ""


static func tick(sim: MatchSim, player: SimPlayer) -> void:
	_tick_job(sim, player)
	if player.lock == null:
		return
	var building: String = player.crack["building"]
	if player.is_down(sim.now) or not CardActions.at_door(sim, player, building) \
			or Ownership.owner_of(sim, building) == 0:
		player.lock = null
		player.crack = {}
		return
	if not player.crack["alerted"] and sim.now >= player.crack["alert_at"]:
		player.crack["alerted"] = true
		if not Gadgets.in_smoke(sim, player.pos):
			var owner: int = sim.buildings[building]["owner"]
			sim.emit(&"owner_alert", {"building": building, "pos": player.pos}, owner)


static func carried_by(sim: MatchSim, peer: int) -> String:
	for building: String in sim.deeds:
		if sim.deeds[building]["carrier"] == peer:
			return building
	return ""


## The thief reached their own vault: ownership moves.
static func bank(sim: MatchSim, player: SimPlayer) -> void:
	var building: String = carried_by(sim, player.id)
	if building.is_empty():
		return
	sim.deeds.erase(building)
	player.stats["heists"] += 1
	sim.match_log.count("steals", "succeeded")
	sim.match_log.note(sim.now, player.id, "stole " + building)
	Ownership.set_owner(sim, building, player.id)
	sim.emit(&"deed_banked", {"player": player.id, "building": building, "pos": player.pos})
	if sim.big_job.get("thief", 0) == player.id and sim.big_job["done"].size() >= 3:
		sim.big_job = {}
	Flow.sudden_deposit(sim, player)


static func drop(sim: MatchSim, building: String, at: Vector3, from: int = 0) -> void:
	var floating: bool = sim.layout.in_water(at)
	var wait: float = Rules.f(&"canal.deed_return_s") if floating else Rules.f(&"deed_item.return_s")
	sim.deeds[building] = {"carrier": 0, "pos": Vector3(at.x, 0.0, at.z),
			"return_at": sim.now + wait, "floating": floating, "from": from,
			"ready_at": sim.now + Rules.f(&"items.own_drop_delay_s")}


## Back to the building it came from.
static func give_back(sim: MatchSim, building: String) -> void:
	sim.deeds.erase(building)
	if sim.big_job.has("done"):
		sim.big_job["done"].erase(building)
	Ownership.refresh(sim)
	sim.emit(&"deed_returned", {"building": building})


static func begin_swap(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String,
		own: String) -> String:
	if not CardActions.at_door(sim, player, target):
		return "go to the door"
	var owner: int = Ownership.owner_of(sim, target)
	if owner == 0 or owner == player.id:
		return "needs a rival building"
	if not sim.buildings.has(own) or Ownership.owner_of(sim, own) != player.id:
		return "pick one of your buildings"
	CardActions.start_action(sim, player, "swap", card["uid"], target,
			Rules.f(&"swap_meet.hold_s"), {"own": own})
	return ""


static func finish_swap(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String,
		own: String) -> void:
	var owner: int = Ownership.owner_of(sim, target)
	if card.is_empty() or owner == 0 or Ownership.owner_of(sim, own) != player.id:
		return
	CardActions.spend(sim, player, card)
	if sim.buildings[target]["alarm"] and not Ownership.is_debt_target(sim, target):
		_trip_alarm(sim, player, target, owner)
		return
	sim.buildings[own]["owner"] = owner
	sim.buildings[own]["alarm"] = false
	Ownership.set_owner(sim, target, player.id)
	sim.emit(&"swapped", {"player": player.id, "building": target, "own": own, "pos": player.pos})


static func _hold_to_crack(sim: MatchSim, player: SimPlayer, uid: int, target: String) -> void:
	var factor: float = Rules.f(&"crack.rush_time_factor") if sim.phase == MatchSim.Phase.RUSH else 1.0
	CardActions.start_action(sim, player, "crack_start", uid, target,
			Rules.f(&"crack.start_hold_s") * factor)


static func _trip_alarm(sim: MatchSim, player: SimPlayer, target: String, owner: int) -> void:
	sim.buildings[target]["alarm"] = false
	if Gadgets.in_smoke(sim, player.pos):
		return
	player.marked_until = sim.now + Rules.f(&"crack.alarm_reveal_s")
	sim.emit(&"alarm_trip", {"player": player.id, "building": target, "pos": player.pos})
	sim.emit(&"owner_alert", {"building": target, "pos": player.pos}, owner)


static func _succeed(sim: MatchSim, player: SimPlayer, building: String) -> void:
	# One deed in hand at a time: one picked up while the safe was open goes back on the ground.
	var held: String = carried_by(sim, player.id)
	if not held.is_empty():
		drop(sim, held, player.pos, player.id)
	sim.deeds[building] = {"carrier": player.id, "pos": player.pos, "return_at": 0.0, "floating": false}
	if sim.big_job.get("thief", 0) == player.id \
			and sim.layout.buildings[building]["street"] == sim.big_job["street"]:
		sim.big_job["done"].append(building)
		sim.big_job["between"] = true
	Ownership.refresh(sim)


## A thief who is knocked down or breaks off has a short window to come back. After a finished
## stage there is a longer one to reach the next door.
static func _tick_job(sim: MatchSim, player: SimPlayer) -> void:
	if sim.big_job.get("thief", 0) != player.id:
		return
	var working: bool = player.lock != null or player.action.get("kind", "") == "crack_start"
	var carrying: String = carried_by(sim, player.id)
	if working or (not carrying.is_empty()
			and sim.layout.buildings[carrying]["street"] == sim.big_job["street"]):
		sim.big_job["resume_until"] = 0.0
		if working:
			sim.big_job["between"] = false
	elif float(sim.big_job["resume_until"]) <= 0.0:
		var window: StringName = &"big_job.next_stage_s" if sim.big_job.get("between", false) \
				else &"big_job.resume_window_s"
		sim.big_job["resume_until"] = sim.now + Rules.f(window)
	elif sim.now > float(sim.big_job["resume_until"]):
		sim.big_job = {}
		return
	# End the job once nothing on the street is left to rob, or it would block all later ones.
	for id: String in sim.buildings:
		var owner: int = sim.buildings[id]["owner"]
		if sim.layout.buildings[id]["street"] == sim.big_job["street"] and not sim.big_job["done"].has(id) \
				and owner != 0 and owner != player.id:
			return
	sim.big_job = {}
