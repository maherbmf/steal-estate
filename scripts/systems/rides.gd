# Grapple pulls and zip line rides: host-owned fixed paths the player follows.
class_name Rides
extends RefCounted


static func grapple(sim: MatchSim, player: SimPlayer, card: Dictionary, point: Vector3) -> String:
	if sim.now < player.rooted_until:
		return "stuck in glue"
	var to: Vector3 = Vector3(point.x, 0, point.z)
	if CityLayout.flat_distance(player.pos, to) > Rules.f(&"grapple.range_m") + 1.0:
		return "out of range"
	if not can_land(sim, player, to):
		return "cannot land there"
	start(sim, player, "grapple", to, Rules.f(&"grapple.speed_mps"))
	player.grapple_left -= 1
	if player.grapple_left <= 0:
		CardActions.spend(sim, player, card)
		for other: Dictionary in player.hand:
			if other["id"] == "grapple":
				player.grapple_left = Rules.i(&"grapple.charges")
	sim.emit(&"grapple", {"player": player.id, "pos": player.pos})
	return ""


## Dry, open ground that is not a rival vault: MoveCheck would refuse every step inside one.
static func can_land(sim: MatchSim, player: SimPlayer, to: Vector3) -> bool:
	if not sim.layout.in_bounds(to) or sim.layout.in_water(to) or _inside_solid(sim, to):
		return false
	for peer: int in sim.players:
		if peer != player.id and CityLayout.flat_distance(to, sim.vault_of(sim.players[peer])) \
				< sim.layout.n("vault_zone_m"):
			return false
	return true


static func zip(sim: MatchSim, player: SimPlayer) -> String:
	if not player.can_act(sim.now):
		return "busy"
	if sim.now < player.rooted_until:
		return "stuck in glue"
	for line: Dictionary in sim.layout.ziplines:
		if CityLayout.flat_distance(player.pos, line["from"]) <= Rules.f(&"interact.range_m"):
			CardActions.cancel(sim, player)
			start(sim, player, "zip", line["to"], Rules.f(&"zipline.speed_mps"))
			sim.emit(&"zip", {"player": player.id, "pos": player.pos})
			return ""
	return "no zip line here"


## Where a ride is at a given time: a straight line with a hop in the middle.
static func point(ride: Dictionary, time: float) -> Vector3:
	var progress: float = clampf((time - ride["start"]) / maxf(ride["end"] - ride["start"], 0.01), 0.0, 1.0)
	var at: Vector3 = (ride["from"] as Vector3).lerp(ride["to"], progress)
	# The cab hops over the roofs; a towed player is only dragged along.
	var hop: float = {"zip": 6.0, "cab": 11.0, "tow": 1.0}.get(ride["kind"], 3.0)
	at.y += sin(progress * PI) * hop
	return at


static func tick(sim: MatchSim, player: SimPlayer) -> void:
	if player.ride.is_empty():
		return
	player.pos = point(player.ride, sim.now)
	if sim.now >= player.ride["end"]:
		player.pos = player.ride["to"]
		player.ride = {}


static func start(sim: MatchSim, player: SimPlayer, kind: String, to: Vector3, speed: float) -> void:
	var seconds: float = maxf(CityLayout.flat_distance(player.pos, to) / speed, 0.2)
	player.ride = {"kind": kind, "from": player.pos, "to": to, "start": sim.now,
			"end": sim.now + seconds}


static func _inside_solid(sim: MatchSim, at: Vector3) -> bool:
	for box: AABB in sim.layout.solids():
		if box.grow(0.4).has_point(at + Vector3.UP):
			return true
	return false
