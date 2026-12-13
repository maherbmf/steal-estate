# Glue traps, smoke, the stun dart, the Collector drone and Tax Day.
class_name Gadgets
extends RefCounted


static func place_trap(sim: MatchSim, player: SimPlayer, kind: String = "glue") -> void:
	var mine: Array = []
	for id: int in sim.traps:
		if sim.traps[id]["owner"] == player.id:
			mine.append(id)
	while mine.size() >= Rules.i(&"glue_trap.max_active"):
		sim.traps.erase(mine.pop_front())
	sim.traps[sim.new_id()] = {"owner": player.id, "pos": Vector3(player.pos.x, 0, player.pos.z),
			"expires": sim.now + Rules.f(&"glue_trap.life_s"), "kind": kind,
			"armed_at": sim.now + (Rules.f(&"extra.marbles.arm_s") if kind == "marbles" else 0.0)}
	sim.emit(&"trap_set", {"pos": player.pos}, player.id)


static func throw_smoke(sim: MatchSim, player: SimPlayer, point: Vector3) -> void:
	var offset: Vector3 = Vector3(point.x - player.pos.x, 0, point.z - player.pos.z)
	offset = offset.limit_length(Rules.f(&"smoke_bomb.throw_m"))
	var at: Vector3 = Vector3(player.pos.x + offset.x, 0, player.pos.z + offset.z)
	sim.smokes[sim.new_id()] = {"pos": at, "until": sim.now + Rules.f(&"smoke_bomb.duration_s")}
	sim.emit(&"smoke", {"pos": at})


static func in_smoke(sim: MatchSim, at: Vector3) -> bool:
	for id: int in sim.smokes:
		if CityLayout.flat_distance(at, sim.smokes[id]["pos"]) <= Rules.f(&"smoke_bomb.radius_m"):
			return true
	return false


static func fire_dart(sim: MatchSim, player: SimPlayer, direction: Vector3) -> void:
	var flat: Vector3 = Vector3(direction.x, 0, direction.z)
	flat = flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD
	sim.darts[sim.new_id()] = {"owner": player.id, "pos": player.pos + Vector3.UP, "dir": flat,
			"left": Rules.f(&"stun_dart.range_m")}
	sim.emit(&"dart_fire", {"player": player.id, "pos": player.pos})


static func send_drone(sim: MatchSim, owner: SimPlayer, target: SimPlayer) -> void:
	sim.drones[sim.new_id()] = {"owner": owner.id, "target": target.id,
			"pos": sim.vault_of(owner) + Vector3.UP * 2.0, "fee": 0.0, "returning": false,
			"until": sim.now + Rules.f(&"collector.timeout_s")}
	sim.emit(&"collector", {"player": owner.id, "target": target.id})


## A null player means the city itself is collecting (Tax Season), so nobody is spared.
static func tax_day(sim: MatchSim, player: SimPlayer) -> void:
	var by: int = player.id if player != null else 0
	for peer: int in sim.players:
		var rival: SimPlayer = sim.players[peer]
		if peer == by or not rival.connected or sim.now < rival.exempt_until or Combat.is_dead(rival):
			continue
		var paid: float = Economy.charge(sim, rival, Rules.f(&"tax_day.drop_k"))
		if paid > 0.0:
			# Out of arm's reach, so the card is not undone by standing still (spec 5: anyone may
			# pick it up, the victim included, but they have to step to it).
			Pickups.spill(sim, rival.pos, paid, rival.id, Rules.f(&"tax_day.scatter_m"))
	sim.emit(&"tax_day", {"player": by})


static func tick(sim: MatchSim, delta: float) -> void:
	for id: int in sim.smokes.keys():
		if sim.now >= sim.smokes[id]["until"]:
			sim.smokes.erase(id)
	_tick_traps(sim)
	_tick_darts(sim, delta)
	_tick_drones(sim, delta)


static func _tick_traps(sim: MatchSim) -> void:
	for id: int in sim.traps.keys():
		var trap: Dictionary = sim.traps[id]
		if sim.now >= trap["expires"]:
			sim.traps.erase(id)
			continue
		for peer: int in sim.players:
			var victim: SimPlayer = sim.players[peer]
			var marbles: bool = trap.get("kind", "glue") == "marbles"
			# Marbles trip anyone, their owner included, once they have settled.
			if (marbles or peer != trap["owner"]) and sim.now >= trap.get("armed_at", 0.0) \
					and sim.now >= victim.slip_until and not victim.is_down(sim.now) \
					and victim.connected and victim.ride.is_empty() \
					and absf(victim.pos.y) < 1.0 and sim.now >= victim.rooted_until \
					and CityLayout.flat_distance(victim.pos, trap["pos"]) <= Rules.f(&"glue_trap.radius_m"):
				sim.traps.erase(id)
				if marbles:
					sim.knock_down(victim, sim.players.get(trap["owner"]))
				else:
					victim.rooted_until = sim.now + Rules.f(&"glue_trap.root_s")
				sim.emit(&"trap_triggered", {"player": peer, "pos": victim.pos})
				break


static func _tick_darts(sim: MatchSim, delta: float) -> void:
	var solids: Array[AABB] = sim.layout.solids()
	for id: int in sim.darts.keys():
		var dart: Dictionary = sim.darts[id]
		var travel: float = minf(Rules.f(&"stun_dart.speed_mps") * delta, dart["left"])
		var from: Vector3 = dart["pos"]
		var to: Vector3 = from + (dart["dir"] as Vector3) * travel
		var stopped: bool = false
		for box: AABB in solids:
			if box.intersects_segment(from, to) != null:
				stopped = true
		for peer: int in sim.players:
			var target: SimPlayer = sim.players[peer]
			if stopped or not Tackle.can_be_hit(sim, sim.players.get(dart["owner"], target), target):
				continue
			var near: Vector3 = Geometry3D.get_closest_point_to_segment(
					target.pos + Vector3.UP, from, to)
			if near.distance_to(target.pos + Vector3.UP) <= Rules.f(&"stun_dart.hit_radius_m"):
				stopped = true
				sim.emit(&"dart_hit", {"target": peer, "pos": target.pos})
				sim.knock_down(target, sim.players.get(dart["owner"]))
		dart["pos"] = to
		dart["left"] -= travel
		if stopped or dart["left"] <= 0.0:
			sim.darts.erase(id)


static func _tick_drones(sim: MatchSim, delta: float) -> void:
	var speed: float = Rules.f(&"move.sprint_mps") * Rules.f(&"collector.speed_factor")
	for id: int in sim.drones.keys():
		var drone: Dictionary = sim.drones[id]
		var owner: SimPlayer = sim.players.get(drone["owner"])
		var target: SimPlayer = sim.players.get(drone["target"])
		if owner == null or (target == null and not drone["returning"]):
			sim.drones.erase(id)
			continue
		var goal: Vector3 = (owner.pos if drone["returning"] else target.pos) + Vector3.UP * 2.0
		drone["pos"] = (drone["pos"] as Vector3).move_toward(goal, speed * delta)
		var reached: bool = CityLayout.flat_distance(drone["pos"], goal) \
				<= Rules.f(&"collector.hit_radius_m")
		if drone["returning"]:
			if reached:
				owner.carried += drone["fee"]
				sim.drones.erase(id)
		elif sim.in_own_vault(target) or Combat.is_dead(target) or sim.now >= drone["until"] \
				or (reached and sim.now < target.exempt_until):
			sim.drones.erase(id)
			sim.emit(&"collector_failed", {"player": drone["owner"]})
		elif reached:
			drone["fee"] = Economy.charge(sim, target, Economy.hiked(owner, Rules.f(&"collector.fee_k")))
			drone["returning"] = true
			owner.stats["tolls"] += drone["fee"]
			sim.emit(&"toll_paid", {"from": target.id, "to": owner.id, "amount": drone["fee"],
					"pos": target.pos})
