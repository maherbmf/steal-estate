# Tackle: a short dive, a lag-compensated hit test, and being knocked over. Nobody ever dies.
class_name Tackle
extends RefCounted


static func start(sim: MatchSim, player: SimPlayer, direction: Vector3, view_age: float) -> String:
	if not player.can_act(sim.now) or sim.now < player.stuck_until or player.carrying != 0:
		return "ignored"
	if sim.now < player.tackle_ready_at or sim.layout.in_water(player.pos):
		return "ignored"
	var flat: Vector3 = TownLayout.flat(direction)
	if not flat.is_finite() or flat.length() < 0.1:
		return "ignored"
	Houses.cancel(sim, player)
	var rewind: float = clampf(view_age, 0.0, Rules.f(&"tackle.rewind_max_ms") / 1000.0)
	player.lunge = {"from": player.pos, "dir": flat.normalized(), "start": sim.now, "rewind": rewind}
	player.tackle_ready_at = sim.now + Rules.f(&"tackle.lunge_s") + Rules.f(&"tackle.cooldown_s")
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
		if peer == player.id or not can_fall(sim, target):
			continue
		var seen: Vector3 = target.position_at(sim.now - lunge["rewind"])
		if absf(seen.y - point.y) < 2.0 \
				and TownLayout.flat_distance(seen, point) <= Rules.f(&"tackle.hit_radius_m"):
			player.lunge = {}
			if Cards.bounce(sim, target, player):
				return
			player.stats["tackles"] += 1
			sim.log.count("tackles", "hit")
			sim.emit(&"tackle_hit", {"player": player.id, "target": peer, "pos": target.pos})
			knock_down(sim, target, player)
			return
	if progress >= 1.0:
		player.lunge = {}
		player.flop_until = sim.now + Rules.f(&"tackle.miss_s")
		player.stats["misses"] += 1
		sim.log.count("tackles", "missed")
		sim.emit(&"tackle_miss", {"player": player.id, "pos": player.pos})


static func can_fall(sim: MatchSim, target: SimPlayer) -> bool:
	return target.connected and not target.is_down(sim.now) and sim.now >= target.immune_until \
			and not (sim.layout.in_water(target.pos) and target.pos.y < -0.5)


static func knock_down(sim: MatchSim, target: SimPlayer, attacker: SimPlayer, even_if_safe: bool = false) -> void:
	if not can_fall(sim, target) and not even_if_safe:
		return
	target.down_until = sim.now + Rules.f(&"tackle.down_s")
	target.immune_until = target.down_until + Rules.f(&"tackle.immune_s")
	target.lunge = {}
	target.ride = {}
	target.flop_until = 0.0
	target.wobble = 0.0
	target.stats["tumbles"] += 1
	var held: int = target.carrying
	sim.log.count("tumbles", "carrying" if held != 0 else "empty")
	Houses.cancel(sim, target)
	Houses.drop(sim, target)
	sim.emit(&"knocked_down", {"player": target.id, "by": attacker.id if attacker != null else 0,
			"carrying": held != 0, "pos": target.pos})
