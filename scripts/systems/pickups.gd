# Loose cash and dropped Deed items: spilling, collecting, drifting in the canal, expiring.
# Also the canal and vault checks that move things in and out of a player's hands.
class_name Pickups
extends RefCounted


static func spill(sim: MatchSim, at: Vector3, amount: float, from: int = 0, away_m: float = 0.8) -> void:
	var floating: bool = sim.layout.in_water(at)
	var life: float = Rules.f(&"canal.cash_float_s") if floating else Rules.f(&"items.cash_life_s")
	var angle: float = sim.rng.randf() * TAU
	var spot: Vector3 = Vector3(at.x, 0, at.z) + Vector3(cos(angle), 0, sin(angle)) * away_m
	if sim.layout.in_water(spot) != floating:
		spot = Vector3(at.x, 0, at.z)
	sim.cash[sim.new_id()] = {"pos": spot, "amount": amount, "expires": sim.now + life,
			"floating": floating, "from": from,
			"ready_at": sim.now + Rules.f(&"items.own_drop_delay_s")}


## Whoever just lost something cannot snatch it straight back.
static func _blocked(sim: MatchSim, item: Dictionary, player: SimPlayer) -> bool:
	return item.get("from", 0) == player.id and sim.now < item.get("ready_at", 0.0)


static func player_tick(sim: MatchSim, player: SimPlayer) -> void:
	var wet: bool = sim.layout.in_water(player.pos) and player.pos.y < -0.3
	if wet and not player.swimming:
		_fell_in(sim, player)
	player.swimming = wet
	if player.is_down(sim.now):
		return
	_collect(sim, player)
	if sim.in_own_vault(player):
		Economy.deposit(sim, player)
		Heists.bank(sim, player)


static func world_tick(sim: MatchSim, delta: float) -> void:
	var drift: float = Rules.f(&"canal.current_mps") * delta
	for id: int in sim.cash.keys():
		var item: Dictionary = sim.cash[id]
		if sim.now >= item["expires"]:
			sim.cash.erase(id)
		elif item["floating"]:
			item["pos"] = drifted(sim.layout, item["pos"], drift)
	for building: String in sim.deeds.keys():
		var deed: Dictionary = sim.deeds[building]
		if deed["carrier"] != 0:
			deed["pos"] = sim.players[deed["carrier"]].pos
		elif sim.now >= deed["return_at"]:
			Heists.give_back(sim, building)
		elif deed["floating"]:
			deed["pos"] = drifted(sim.layout, deed["pos"], drift)


## One step of the current, clockwise round the moat. Bridges stop things.
static func drifted(layout: CityLayout, at: Vector3, distance: float) -> Vector3:
	var flow: Vector3
	if absf(at.x) >= absf(at.z):
		flow = Vector3(0, 0, signf(at.x))
	else:
		flow = Vector3(-signf(at.z), 0, 0)
	var next: Vector3 = at + flow * distance
	return next if layout.in_water(next) else at


static func _fell_in(sim: MatchSim, player: SimPlayer) -> void:
	CardActions.cancel(sim, player)
	sim.emit(&"splash", {"player": player.id, "pos": player.pos})
	if player.carried > 0.0:
		spill(sim, player.pos, player.carried, player.id)
		player.carried = 0.0
	var building: String = Heists.carried_by(sim, player.id)
	if not building.is_empty():
		Heists.drop(sim, building, player.pos, player.id)


static func _collect(sim: MatchSim, player: SimPlayer) -> void:
	var reach: float = Rules.f(&"items.pickup_m")
	for id: int in sim.cash.keys():
		if not _blocked(sim, sim.cash[id], player) \
				and CityLayout.flat_distance(player.pos, sim.cash[id]["pos"]) <= reach:
			player.carried += sim.cash[id]["amount"]
			sim.emit(&"cash_pickup", {"player": player.id, "amount": sim.cash[id]["amount"],
					"pos": player.pos})
			sim.cash.erase(id)
	for building: String in sim.deeds.keys():
		var deed: Dictionary = sim.deeds[building]
		if deed["carrier"] != 0 or _blocked(sim, deed, player) or CityLayout.flat_distance(player.pos, deed["pos"]) > reach:
			continue
		if sim.buildings[building]["owner"] == player.id:
			Heists.give_back(sim, building)
		elif Heists.carried_by(sim, player.id).is_empty():
			deed["carrier"] = player.id
			deed["floating"] = false
			sim.emit(&"deed_taken", {"player": player.id, "building": building, "pos": player.pos})
