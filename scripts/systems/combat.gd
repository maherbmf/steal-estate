# Toy blasters. Hits fill the target's wobble; a full wobble knocks them over. Nobody gets hurt.
# Host only. Numbers come from rules "wobble" and "weapons.<character>".
class_name Combat
extends RefCounted

## Height of a shot's origin and of a character's middle above the feet.
const MUZZLE_UP: float = 1.2
const BODY_LOW: float = 0.35
const BODY_HIGH: float = 1.45


static func weapon(character: String) -> Dictionary:
	var all: Dictionary = Rules.value(&"weapons")
	return all.get(character, all["oinkers"])


static func arm(player: SimPlayer) -> void:
	player.wobble = 0.0
	player.ammo = int(weapon(player.character)["mag"])
	player.reload_until = 0.0
	player.fire_ready_at = 0.0


static func refill(sim: MatchSim, player: SimPlayer) -> String:
	var gun: Dictionary = weapon(player.character)
	if player.reload_until > 0.0 or player.ammo >= int(gun["mag"]):
		return "ignored"
	player.reload_until = sim.now + float(gun["reload_s"])
	sim.emit(StringName("reload_" + player.character), {"player": player.id, "pos": player.pos})
	return ""


## args: {origin, dir, view_age, aim}. The host checks all of them.
static func fire(sim: MatchSim, player: SimPlayer, args: Dictionary) -> String:
	if not player.can_act(sim.now) or player.carrying != 0 or sim.layout.in_water(player.pos):
		return "ignored"
	var gun: Dictionary = weapon(player.character)
	if player.reload_until > 0.0 or sim.now < player.fire_ready_at - Rules.f(&"wobble.rate_slack_s"):
		return "ignored"
	if player.ammo <= 0:
		refill(sim, player)
		return "ignored"
	var direction: Vector3 = MatchSim.vector_of(args, "dir")
	if direction.length() < 0.5:
		return "ignored"
	direction = direction.normalized()
	var chest: Vector3 = player.pos + Vector3.UP * MUZZLE_UP
	var origin: Vector3 = MatchSim.vector_of(args, "origin") if args.has("origin") else chest
	if origin.distance_to(chest) > Rules.f(&"wobble.origin_slack_m") or sim.layout.wall_at(chest, origin) < 1.0:
		return "ignored"
	Houses.cancel(sim, player)
	player.ammo -= 1
	# A late packet does not earn a faster gun: the next shot counts from the schedule.
	player.fire_ready_at = maxf(sim.now, player.fire_ready_at) + float(gun["interval_s"])
	var rewind: float = clampf(MatchSim.float_of(args, "view_age"), 0.0,
			Rules.f(&"wobble.rewind_max_ms") / 1000.0)
	var aiming: bool = args.get("aim") is bool and args["aim"]
	var spread: float = deg_to_rad(float(gun["aim_spread_deg" if aiming else "spread_deg"]))
	var ends: Array[Vector3] = []
	if str(gun["kind"]) == "lob":
		var aimed: Vector3 = _scatter(sim, direction, spread)
		sim.shots[sim.new_id()] = {"owner": player.id, "character": player.character, "pos": origin,
				"vel": aimed * float(gun["speed_mps"]) + Vector3.UP * float(gun["lift_mps"]),
				"until": sim.now + float(gun["life_s"])}
	else:
		# Victim id -> amount, so a blast of pellets is one hit and one shove.
		var struck: Dictionary = {}
		for pellet: int in int(gun["pellets"]):
			var aimed: Vector3 = _scatter(sim, direction, spread)
			var to: Vector3 = origin + aimed * float(gun["range_m"])
			var reach: float = minf(sim.layout.wall_at(origin, to), _house_at(sim, origin, to))
			var victim: int = 0
			for peer: int in sim.players:
				var target: SimPlayer = sim.players[peer]
				if peer == player.id or not Tackle.can_fall(sim, target):
					continue
				var at: float = body_at(target.position_at(sim.now - rewind), origin, to)
				if at < reach:
					reach = at
					victim = peer
			var end: Vector3 = origin.lerp(to, minf(reach, 1.0))
			ends.append(end)
			if victim != 0:
				struck[victim] = float(struck.get(victim, 0.0)) \
						+ float(gun["damage"]) * falloff(gun, origin.distance_to(end))
		for peer: int in struck:
			var target: SimPlayer = sim.players[peer]
			_shove(sim, target, direction, float(gun.get("knockback_m", 0.0)))
			shake(sim, target, struck[peer], player.id)
	sim.emit(StringName("shot_" + player.character),
			{"player": player.id, "pos": origin, "ends": ends, "weapon": player.character})
	if player.ammo <= 0:
		refill(sim, player)
	return ""


static func falloff(gun: Dictionary, distance: float) -> float:
	var near: float = float(gun.get("falloff_from_m", 0.0))
	var far: float = float(gun.get("range_m", 0.0))
	if near <= 0.0 or distance <= near or far <= near:
		return 1.0
	return lerpf(1.0, float(gun["falloff_min"]), clampf((distance - near) / (far - near), 0.0, 1.0))


## Houses standing on lots or in the road stop shots too.
static func _house_at(sim: MatchSim, from: Vector3, to: Vector3) -> float:
	var best: float = 1.0
	for id: int in sim.houses:
		var house: Dictionary = sim.houses[id]
		if house["at"] != Houses.LOT and house["at"] != Houses.GROUND:
			continue
		var at: Vector3 = house["pos"]
		var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, to,
				at, at + Vector3.UP * (1.3 * float(house["floors"])))
		if near[0].distance_to(near[1]) < 0.95:
			best = minf(best, from.distance_to(near[0]) / maxf(from.distance_to(to), 0.01))
	return best


## Where along from..to a character standing at `feet` is struck, 0..1; 2 for a miss.
static func body_at(feet: Vector3, from: Vector3, to: Vector3) -> float:
	var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, to,
			feet + Vector3.UP * BODY_LOW, feet + Vector3.UP * BODY_HIGH)
	if near[0].distance_to(near[1]) > Rules.f(&"wobble.hit_radius_m"):
		return 2.0
	return from.distance_to(near[0]) / maxf(from.distance_to(to), 0.01)


static func shake(sim: MatchSim, target: SimPlayer, amount: float, attacker: int) -> void:
	if amount <= 0.0 or not Tackle.can_fall(sim, target):
		return
	target.wobble += amount
	target.hit_at = sim.now
	var falls: bool = target.wobble >= Rules.f(&"wobble.full")
	sim.emit(&"hit", {"player": attacker, "target": target.id, "pos": target.pos, "falls": falls,
			"wobble": target.wobble})
	if falls:
		target.wobble = 0.0
		if Cards.bounce(sim, target, sim.players.get(attacker)):
			return
		sim.log.count("tumbles", "by_blaster")
		Tackle.knock_down(sim, target, sim.players.get(attacker))


static func tick(sim: MatchSim, player: SimPlayer, delta: float) -> void:
	if player.reload_until > 0.0 and sim.now >= player.reload_until:
		player.reload_until = 0.0
		player.ammo = int(weapon(player.character)["mag"])
	if player.wobble > 0.0 and sim.now >= player.hit_at + Rules.f(&"wobble.fade_delay_s"):
		player.wobble = maxf(player.wobble - Rules.f(&"wobble.fade_per_s") * delta, 0.0)


## Lobbed pouches in flight.
static func tick_shots(sim: MatchSim, delta: float) -> void:
	for id: int in sim.shots.keys():
		var shot: Dictionary = sim.shots[id]
		var gun: Dictionary = weapon(shot["character"])
		var velocity: Vector3 = shot["vel"]
		velocity.y -= float(gun["gravity_mps2"]) * delta
		shot["vel"] = velocity
		var from: Vector3 = shot["pos"]
		var to: Vector3 = from + velocity * delta
		var reach: float = minf(sim.layout.wall_at(from, to), _house_at(sim, from, to))
		var direct: int = 0
		for peer: int in sim.players:
			if peer == shot["owner"] or not Tackle.can_fall(sim, sim.players[peer]):
				continue
			var at: float = body_at(sim.players[peer].pos, from, to)
			if at <= reach and at <= 1.0:
				reach = at
				direct = peer
		shot["pos"] = from.lerp(to, minf(reach, 1.0))
		if reach < 1.0 or direct != 0 or sim.now >= shot["until"]:
			# Just short of the wall, so the wall does not swallow its own blast.
			_burst(sim, shot, gun, from.lerp(to, clampf(reach - 0.02, 0.0, 1.0)), direct)
			sim.shots.erase(id)


static func _burst(sim: MatchSim, shot: Dictionary, gun: Dictionary, at: Vector3, direct: int) -> void:
	var radius: float = float(gun["splash_m"])
	sim.emit(&"pouch_burst", {"pos": at})
	for peer: int in sim.players:
		var target: SimPlayer = sim.players[peer]
		if peer == shot["owner"]:
			continue
		var middle: Vector3 = target.pos + Vector3.UP
		var gap: float = at.distance_to(middle)
		if peer == direct:
			shake(sim, target, float(gun["damage"]), shot["owner"])
		elif gap <= radius and sim.layout.wall_at(at, middle) >= 1.0:
			shake(sim, target, lerpf(float(gun["splash_damage"]), float(gun["splash_min"]), gap / radius),
					shot["owner"])


static func _shove(sim: MatchSim, target: SimPlayer, direction: Vector3, metres: float) -> void:
	var flat: Vector3 = TownLayout.flat(direction)
	if metres <= 0.0 or flat.length() < 0.1 or not target.ride.is_empty():
		return
	target.shoved_until = sim.now + 0.8
	sim.emit(&"shoved", {"target": target.id, "push": flat.normalized() * metres})


static func _scatter(sim: MatchSim, direction: Vector3, spread: float) -> Vector3:
	if spread <= 0.0:
		return direction
	var side: Vector3 = direction.cross(Vector3.UP if absf(direction.y) < 0.95 else Vector3.RIGHT) \
			.normalized()
	var off: float = tan(spread) * sqrt(sim.shot_rng.randf())
	return (direction + side.rotated(direction, sim.shot_rng.randf() * TAU) * off).normalized()
