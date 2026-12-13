# Rare card crates at the foot of the clock tower, announced 5 seconds before they land.
class_name Drops
extends RefCounted

## Which rare cards a crate can hold, with weights.
const RARE: Dictionary = {"big_job": 3, "penthouse": 2, "grapple": 2, "stun_dart": 2, "collector": 2,
		"swap_meet": 1}
const SPOT: Vector3 = Vector3(0, 0, 4.5)


static func position(_sim: MatchSim) -> Vector3:
	return SPOT


static func interval(sim: MatchSim) -> float:
	return Rules.f(&"drop.rush_interval_s") if sim.phase == MatchSim.Phase.RUSH \
			else Rules.f(&"drop.interval_s")


## Announces a crate that lands after the warning time.
static func call_drop(sim: MatchSim) -> void:
	sim.next_drop_at = sim.now + interval(sim)
	if not sim.crate.is_empty():
		return
	var total: float = 0.0
	for weight: Variant in RARE.values():
		total += float(weight)
	var roll: float = sim.rng.randf() * total
	var picked: String = "big_job"
	for card: String in RARE:
		roll -= float(RARE[card])
		if roll <= 0.0:
			picked = card
			break
	sim.crate = {"card": picked, "lands_at": sim.now + Rules.f(&"drop.warning_s"), "landed": false}
	sim.emit(&"drop_incoming", {"pos": SPOT}, 0)


static func tick(sim: MatchSim) -> void:
	if sim.now >= sim.next_drop_at:
		call_drop(sim)
	if not sim.crate.is_empty() and not sim.crate["landed"] and sim.now >= sim.crate["lands_at"]:
		sim.crate["landed"] = true
		sim.emit(&"drop_landed", {"pos": SPOT})


static func begin_pickup(sim: MatchSim, player: SimPlayer) -> String:
	if sim.crate.is_empty() or not sim.crate["landed"]:
		return "nothing to take"
	if not player.can_act(sim.now) or not player.action.is_empty():
		return "busy"
	if CityLayout.flat_distance(player.pos, SPOT) > Rules.f(&"interact.range_m"):
		return "too far"
	if player.hand.size() >= Rules.i(&"hand.limit"):
		return "hand is full"
	CardActions.start_action(sim, player, "crate", 0, "", Rules.f(&"drop.pickup_hold_s"))
	return ""


static func take(sim: MatchSim, player: SimPlayer) -> void:
	if sim.crate.is_empty() or player.hand.size() >= Rules.i(&"hand.limit"):
		return
	var card: Dictionary = Deck.make(sim, sim.crate["card"])
	sim.crate = {}
	Deck._give(sim, player, card)
	sim.emit(&"drop_taken", {"player": player.id, "card": card["id"], "pos": SPOT})
