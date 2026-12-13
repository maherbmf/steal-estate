# Who owns which building, which streets are complete, and deeds in transit.
class_name Ownership
extends RefCounted


static func tier(sim: MatchSim, building: String) -> String:
	return sim.layout.streets[sim.layout.buildings[building]["street"]]["tier"]


static func deed_value(sim: MatchSim, building: String) -> float:
	return Rules.f(StringName("tiers.%s.deed_k" % tier(sim, building)))


## The owner for completion and robbery purposes: nobody while the deed is in transit.
static func owner_of(sim: MatchSim, building: String) -> int:
	return 0 if sim.deeds.has(building) else sim.buildings[building]["owner"]


static func owned_by(sim: MatchSim, peer: int) -> Array[String]:
	var found: Array[String] = []
	for id: String in sim.buildings:
		if owner_of(sim, id) == peer:
			found.append(id)
	return found


static func complete_streets(sim: MatchSim, peer: int) -> Array[String]:
	var found: Array[String] = []
	for street: String in sim.streets:
		if sim.streets[street]["owner"] == peer:
			found.append(street)
	return found


static func set_owner(sim: MatchSim, building: String, peer: int) -> void:
	sim.buildings[building]["owner"] = peer
	sim.buildings[building]["alarm"] = false
	sim.buildings[building]["fit"] = ""
	refresh(sim)


## Recomputes completed streets and announces new ones.
static func refresh(sim: MatchSim) -> void:
	for street: String in sim.streets:
		var first: int = owner_of(sim, street + ":0")
		var owner: int = first
		for index: int in [1, 2]:
			if owner_of(sim, street + ":" + str(index)) != first:
				owner = 0
		var state: Dictionary = sim.streets[street]
		if state["owner"] == owner:
			continue
		state["owner"] = owner
		if owner == 0:
			state["booth_until"] = 0.0
			state["party_until"] = 0.0
		else:
			sim.emit(&"street_complete", {"player": owner, "street": street})
			sim.match_log.street_completed(sim.now, owner, street)


## The cheapest building of a player in debt is easier to rob (spec 4.5).
static func is_debt_target(sim: MatchSim, building: String) -> bool:
	var owner: int = owner_of(sim, building)
	if owner == 0 or not sim.players.has(owner) or sim.now >= sim.players[owner].debt_until:
		return false
	var cheapest: String = ""
	for id: String in owned_by(sim, owner):
		if cheapest.is_empty() or deed_value(sim, id) < deed_value(sim, cheapest):
			cheapest = id
	return cheapest == building
