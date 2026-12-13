# Guns, health, death and respawn. Host only: every hit, projectile and knockback is decided here.
# Numbers come from rules "combat" and "weapons.<character>".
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
	player.health = Rules.f(&"combat.health")
	player.ammo = int(weapon(player.character)["mag"])
	player.reload_until = 0.0
	player.fire_ready_at = 0.0


static func is_dead(player: SimPlayer) -> bool:
	return player.dead_until > 0.0


static func can_hurt(sim: MatchSim, attacker: int, target: SimPlayer) -> bool:
	return target.id != attacker and target.connected and not is_dead(target) \
			and sim.now >= target.protected_until and sim.now >= target.slip_until \
			and not sim.in_own_vault(target)


static func reload(sim: MatchSim, player: SimPlayer) -> String:
	var gun: Dictionary = weapon(player.character)
	if is_dead(player) or player.reload_until > 0.0 or player.ammo >= int(gun["mag"]):
		return "ignored"
	player.reload_until = sim.now + float(gun["reload_s"])
	sim.emit(StringName("reload_" + player.character), {"player": player.id, "pos": player.pos})
	return ""


## args: {origin, dir, view_age, aim}. The host checks all of them.
static func fire(sim: MatchSim, player: SimPlayer, args: Dictionary) -> String:
	if not player.can_act(sim.now) or sim.now < player.slip_until or sim.in_own_vault(player):
		return "ignored"
	var gun: Dictionary = weapon(player.character)
	if player.reload_until > 0.0 or sim.now < player.fire_ready_at - Rules.f(&"combat.rate_slack_s"):
		return "ignored"
	if player.ammo <= 0:
		reload(sim, player)
		return "ignored"
	var direction: Vector3 = args.get("dir", Vector3.ZERO)
	if not direction.is_finite() or direction.length() < 0.5:
		return "ignored"
	direction = direction.normalized()
	var chest: Vector3 = player.pos + Vector3.UP * MUZZLE_UP
	var origin: Vector3 = args.get("origin", chest)
	if not origin.is_finite() or origin.distance_to(chest) > Rules.f(&"combat.origin_slack_m") \
			or wall_at(sim, chest, origin) < 1.0:
		return "ignored"
	CardActions.cancel(sim, player)
	player.protected_until = 0.0
	player.ammo -= 1
	# A late packet does not earn a faster gun: the next shot counts from the schedule.
	player.fire_ready_at = maxf(sim.now, player.fire_ready_at) + float(gun["interval_s"])
	var rewind: float = clampf(float(args.get("view_age", 0.0)), 0.0,
			Rules.f(&"combat.rewind_max_ms") / 1000.0)
	var spread: float = deg_to_rad(float(gun["aim_spread_deg" if args.get("aim", false) else "spread_deg"]))
	var ends: Array[Vector3] = []
	if str(gun["kind"]) == "lob":
		var aimed: Vector3 = _scatter(sim, direction, spread)
		sim.shots[sim.new_id()] = {"owner": player.id, "character": player.character, "pos": origin,
				"vel": aimed * float(gun["speed_mps"]) + Vector3.UP * float(gun["lift_mps"]),
				"until": sim.now + float(gun["life_s"])}
	else:
		# Victim id -> damage, so a blast of pellets is one hit and one shove.
		var hurt: Dictionary = {}
		var dummy_damage: float = 0.0
		for pellet: int in int(gun["pellets"]):
			var aimed: Vector3 = _scatter(sim, direction, spread)
			var to: Vector3 = origin + aimed * float(gun["range_m"])
			var reach: float = wall_at(sim, origin, to)
			var victim: int = -1
			for peer: int in sim.players:
				var target: SimPlayer = sim.players[peer]
				if not can_hurt(sim, player.id, target):
					continue
				var at: float = body_at(target.position_at(sim.now - rewind), origin, to)
				if at < reach:
					reach = at
					victim = peer
			if not sim.dummy.is_empty():
				var at: float = body_at(sim.dummy["pos"], origin, to)
				if at < reach:
					reach = at
					victim = 0
			var end: Vector3 = origin.lerp(to, minf(reach, 1.0))
			ends.append(end)
			var amount: float = float(gun["damage"]) * falloff(gun, origin.distance_to(end))
			if victim > 0:
				hurt[victim] = float(hurt.get(victim, 0.0)) + amount
			elif victim == 0:
				dummy_damage += amount
		for peer: int in hurt:
			var target: SimPlayer = sim.players[peer]
			_shove(sim, target, direction, float(gun.get("knockback_m", 0.0)))
			damage(sim, target, hurt[peer], player.id, player.character)
		if dummy_damage > 0.0:
			_hit_dummy(sim, player.id, dummy_damage)
	sim.emit(StringName("shot_" + player.character),
			{"player": player.id, "pos": origin, "ends": ends, "weapon": player.character})
	if player.ammo <= 0:
		reload(sim, player)
	return ""


static func falloff(gun: Dictionary, distance: float) -> float:
	var near: float = float(gun.get("falloff_from_m", 0.0))
	var far: float = float(gun.get("range_m", 0.0))
	if near <= 0.0 or distance <= near or far <= near:
		return 1.0
	return lerpf(1.0, float(gun["falloff_min"]), clampf((distance - near) / (far - near), 0.0, 1.0))


## How far along from..to the first wall or the ground is, 0..1; 1 when nothing is in the way.
static func wall_at(sim: MatchSim, from: Vector3, to: Vector3) -> float:
	var length: float = from.distance_to(to)
	var best: float = 1.0
	if length < 0.01:
		return best
	for box: AABB in sim.layout.solids():
		var hit: Variant = box.intersects_segment(from, to)
		if hit != null:
			best = minf(best, from.distance_to(hit) / length)
	if to.y < 0.0 and from.y > 0.0:
		best = minf(best, from.y / (from.y - to.y))
	return best


## Where along from..to a character standing at `feet` is struck, 0..1; 2 for a miss.
static func body_at(feet: Vector3, from: Vector3, to: Vector3) -> float:
	var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, to,
			feet + Vector3.UP * BODY_LOW, feet + Vector3.UP * BODY_HIGH)
	if near[0].distance_to(near[1]) > Rules.f(&"combat.hit_radius_m"):
		return 2.0
	return from.distance_to(near[0]) / maxf(from.distance_to(to), 0.01)


static func damage(sim: MatchSim, target: SimPlayer, amount: float, attacker: int,
		character: String) -> void:
	if is_dead(target) or amount <= 0.0:
		return
	var dealt: float = minf(ceilf(amount), target.health)
	target.health -= dealt
	target.hurt_at = sim.now
	var dead: bool = target.health <= 0.0
	sim.emit(&"hit", {"player": attacker, "target": target.id, "amount": dealt, "pos": target.pos,
			"kill": dead})
	if dead:
		kill(sim, target, attacker, character)


static func kill(sim: MatchSim, target: SimPlayer, attacker: int, character: String) -> void:
	var at: Vector3 = target.pos
	CardActions.cancel(sim, target)
	target.lunge = {}
	target.ride = {}
	target.rooted_until = 0.0
	target.recovery_until = 0.0
	target.reload_until = 0.0
	target.health = 0.0
	target.dead_until = sim.now + Rules.f(&"combat.respawn_s")
	# Down until the respawn, so everything that leaves knocked players alone leaves the dead alone.
	target.knocked_until = target.dead_until
	target.immune_until = target.dead_until
	var lost: float = target.carried
	if lost > 0.0:
		target.carried = 0.0
		Pickups.spill(sim, at, lost, target.id)
	var building: String = Heists.carried_by(sim, target.id)
	if not building.is_empty():
		Heists.drop(sim, building, at, target.id)
	if sim.big_job.get("thief", 0) == target.id:
		sim.big_job["resume_until"] = sim.now + Rules.f(&"big_job.resume_window_s")
	target.stats["deaths"] += 1
	if sim.players.has(attacker):
		sim.players[attacker].stats["kills"] += 1
	sim.match_log.count("kills", character)
	sim.emit(&"killed", {"player": target.id, "by": attacker, "weapon": character, "pos": at})


static func tick(sim: MatchSim, player: SimPlayer, delta: float) -> void:
	if is_dead(player):
		if sim.now >= player.dead_until:
			_respawn(sim, player)
		return
	if player.reload_until > 0.0 and sim.now >= player.reload_until:
		player.reload_until = 0.0
		player.ammo = int(weapon(player.character)["mag"])
	var full: float = Rules.f(&"combat.health")
	if player.health < full and sim.now >= player.hurt_at + Rules.f(&"combat.regen_delay_s"):
		player.health = minf(full, player.health + Rules.f(&"combat.regen_hps") * delta)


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
		var reach: float = wall_at(sim, from, to)
		var direct: int = -1
		for peer: int in sim.players:
			if not can_hurt(sim, shot["owner"], sim.players[peer]):
				continue
			var at: float = body_at(sim.players[peer].pos, from, to)
			if at <= reach and at <= 1.0:
				reach = at
				direct = peer
		if not sim.dummy.is_empty():
			var at: float = body_at(sim.dummy["pos"], from, to)
			if at <= reach and at <= 1.0:
				reach = at
				direct = 0
		shot["pos"] = from.lerp(to, minf(reach, 1.0))
		if reach < 1.0 or direct >= 0 or sim.now >= shot["until"]:
			# Just short of the wall, so the wall does not swallow its own blast.
			_burst(sim, shot, gun, from.lerp(to, clampf(reach - 0.02, 0.0, 1.0)), direct)
			sim.shots.erase(id)


static func _burst(sim: MatchSim, shot: Dictionary, gun: Dictionary, at: Vector3, direct: int) -> void:
	var radius: float = float(gun["splash_m"])
	sim.emit(&"pouch_burst", {"pos": at})
	for peer: int in sim.players:
		var target: SimPlayer = sim.players[peer]
		if not can_hurt(sim, shot["owner"], target):
			continue
		var middle: Vector3 = target.pos + Vector3.UP
		var gap: float = at.distance_to(middle)
		var amount: float = 0.0
		if peer == direct:
			amount = float(gun["damage"])
		elif gap <= radius and wall_at(sim, at, middle) >= 1.0:
			amount = lerpf(float(gun["splash_damage"]), float(gun["splash_min"]), gap / radius)
		damage(sim, target, amount, shot["owner"], shot["character"])
	if not sim.dummy.is_empty():
		var gap: float = at.distance_to((sim.dummy["pos"] as Vector3) + Vector3.UP)
		if direct == 0:
			_hit_dummy(sim, shot["owner"], float(gun["damage"]))
		elif gap <= radius:
			_hit_dummy(sim, shot["owner"],
					lerpf(float(gun["splash_damage"]), float(gun["splash_min"]), gap / radius))


static func _hit_dummy(sim: MatchSim, attacker: int, amount: float) -> void:
	if float(sim.dummy["health"]) <= 0.0:
		return
	var dealt: float = minf(ceilf(amount), sim.dummy["health"])
	sim.dummy["health"] -= dealt
	sim.emit(&"hit", {"player": attacker, "target": 0, "amount": dealt, "pos": sim.dummy["pos"],
			"kill": sim.dummy["health"] <= 0.0})


static func _shove(sim: MatchSim, target: SimPlayer, direction: Vector3, metres: float) -> void:
	var flat: Vector3 = Vector3(direction.x, 0, direction.z)
	if metres <= 0.0 or flat.length() < 0.1 or not target.ride.is_empty():
		return
	target.shoved_until = sim.now + 0.8
	sim.emit(&"shoved", {"target": target.id, "push": flat.normalized() * metres})


static func _respawn(sim: MatchSim, player: SimPlayer) -> void:
	arm(player)
	player.dead_until = 0.0
	player.knocked_until = sim.now
	player.pos = sim.vault_of(player)
	player.history.clear()
	player.protected_until = sim.now + Rules.f(&"combat.spawn_protect_s")
	sim.emit(&"respawn", {"player": player.id, "pos": player.pos})


static func _scatter(sim: MatchSim, direction: Vector3, spread: float) -> Vector3:
	if spread <= 0.0:
		return direction
	var side: Vector3 = direction.cross(Vector3.UP if absf(direction.y) < 0.95 else Vector3.RIGHT) \
			.normalized()
	var off: float = tan(spread) * sqrt(sim.shot_rng.randf())
	return (direction + side.rotated(direction, sim.shot_rng.randf() * TAU) * off).normalized()
