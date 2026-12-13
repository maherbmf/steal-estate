# Host sanity check of a client's reported position (spec 7.1): speed, walls, rival vaults.
class_name MoveCheck
extends RefCounted


## Returns true if the move from the last accepted position is believable.
static func allowed(sim: MatchSim, player: SimPlayer, to: Vector3, elapsed: float) -> bool:
	if not to.is_finite() or not sim.layout.in_bounds(to) or to.y < -4.0 or to.y > 25.0:
		return false
	var lunge: float = Rules.f(&"tackle.lunge_m") / Rules.f(&"tackle.lunge_s")
	var top: float = Rules.f(&"move.sprint_mps") * 1.25
	if sim.now < player.tackle_ready_at - Rules.f(&"tackle.cooldown_s") + 1.0:
		top = lunge
	if sim.now < player.shoved_until:
		top = maxf(top, lunge)
	var reach: float = top * clampf(elapsed, 0.0, 1.0) + Rules.f(&"move.lag_slack_m")
	if CityLayout.flat_distance(player.pos, to) > reach:
		return false
	for peer: int in sim.players:
		if peer != player.id and CityLayout.flat_distance(to, sim.vault_of(sim.players[peer])) \
				< sim.layout.n("vault_zone_m") - 1.0:
			return false
	return true
