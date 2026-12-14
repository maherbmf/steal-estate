# Host sanity check of a client's reported position (spec 7.1): speed, walls and the town's edge.
class_name MoveCheck
extends RefCounted


## Returns true if the move from the last accepted position is believable.
static func allowed(sim: MatchSim, player: SimPlayer, to: Vector3, elapsed: float) -> bool:
	if not to.is_finite() or not sim.layout.in_bounds(to) or to.y < -4.0 or to.y > 12.0:
		return false
	# Deep inside a wall; a little overlap is only a difference between two physics engines.
	if sim.layout.is_solid(to, -0.6) and to.y < 4.0:
		return false
	var top: float = Rules.f(&"move.run_mps") * 1.25
	if player.carrying != 0 and sim.now >= player.skates_until:
		top *= Houses.speed(sim.houses[player.carrying]["floors"])
	var lunge: float = Rules.f(&"tackle.lunge_m") / Rules.f(&"tackle.lunge_s")
	if not player.lunge.is_empty() or sim.now < player.flop_until or sim.now < player.shoved_until:
		top = maxf(top, lunge)
	var reach: float = top * clampf(elapsed, 0.0, 1.0) + Rules.f(&"move.lag_slack_m")
	return TownLayout.flat_distance(player.pos, to) <= reach
