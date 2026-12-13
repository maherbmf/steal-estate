# Tackle: lunge, lag-compensated hit test against the target's past position, knockdown.
class_name Tackle
extends RefCounted


static func start(sim: MatchSim, player: SimPlayer, direction: Vector3, view_age: float) -> String:
	if not player.can_act(sim.now) or sim.now < player.rooted_until or sim.now < player.slip_until:
		return "busy"
	if sim.now < player.tackle_ready_at:
		return "cooling down"
	var flat: Vector3 = Vector3(direction.x, 0, direction.z)
	if flat.length() < 0.1:
		return "no direction"
	CardActions.cancel(sim, player)
	var rewind: float = clampf(view_age, 0.0, Rules.f(&"tackle.rewind_max_ms") / 1000.0)
	player.lunge = {"from": player.pos, "dir": flat.normalized(), "start": sim.now, "rewind": rewind}
	player.tackle_ready_at = sim.now + Rules.f(&"tackle.cooldown_s")
	sim.emit(&"tackle_start", {"player": player.id, "pos": player.pos})
	return ""


static func tick(sim: MatchSim, player: SimPlayer) -> void:
	if player.lunge.is_empty():
		return
	var lunge: Dictionary = player.lunge
	var progress: float = clampf((sim.now - lunge["start"]) / Rules.f(&"tackle.lunge_s"), 0.0, 1.0)
	var from: Vector3 = lunge["from"]
	var point: Vector3 = from + (lunge["dir"] as Vector3) * Rules.f(&"tackle.lunge_m") * progress
	for peer: int in sim.players:
		var target: SimPlayer = sim.players[peer]
		if not can_be_hit(sim, player, target):
			continue
		var seen: Vector3 = target.position_at(sim.now - lunge["rewind"])
		if absf(seen.y - point.y) < 2.0 \
				and CityLayout.flat_distance(seen, point) <= Rules.f(&"tackle.hit_radius_m"):
			player.lunge = {}
			player.stats["tackles"] += 1
			sim.match_log.count("tackles", "hit")
			sim.emit(&"tackle_hit", {"player": player.id, "target": peer, "pos": target.pos})
			knock_down(sim, target, player)
			return
	if progress >= 1.0:
		player.lunge = {}
		player.recovery_until = sim.now + Rules.f(&"tackle.miss_recovery_s")
		sim.match_log.count("tackles", "missed")


static func can_be_hit(sim: MatchSim, attacker: SimPlayer, target: SimPlayer) -> bool:
	return target.id != attacker.id and target.connected and not target.is_down(sim.now) \
			and sim.now >= target.immune_until and sim.now >= target.slip_until and target.ride.is_empty() \
			and not target.swimming and not sim.in_own_vault(target)


static func knock_down(sim: MatchSim, target: SimPlayer, attacker: SimPlayer) -> void:
	var seconds: float = target.perk_value("knockdown_s", Rules.f(&"tackle.knockdown_s"))
	target.knocked_until = sim.now + seconds
	target.immune_until = target.knocked_until + Rules.f(&"tackle.immunity_s")
	target.lunge = {}
	target.ride = {}
	target.stats["knocked"] += 1
	CardActions.cancel(sim, target)
	var fraction: float = target.perk_value("tackle_cash_drop_frac", Rules.f(&"tackle.cash_drop_frac"))
	var lost: float = minf(ceilf(target.carried * fraction), target.carried)
	if lost > 0.0:
		target.carried -= lost
		Pickups.spill(sim, target.pos, lost, target.id)
	var building: String = Heists.carried_by(sim, target.id)
	if not building.is_empty():
		Heists.drop(sim, building, target.pos, target.id)
	if sim.big_job.get("thief", 0) == target.id:
		sim.big_job["resume_until"] = sim.now + Rules.f(&"big_job.resume_window_s")
	sim.emit(&"knocked_down", {"player": target.id, "by": attacker.id if attacker != null else 0,
			"pos": target.pos})
