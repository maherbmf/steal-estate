# The eight cards: one from a mailbox, one button, one sentence each (docs/RULES_V3.md, section 7).
# Host only, except `ids`.
class_name Cards
extends RefCounted


static func ids() -> Array:
	return (Rules.value(&"cards.weights") as Dictionary).keys()


## Takes a card from a mailbox. Whoever is behind draws two and keeps the stronger.
static func open_mailbox(sim: MatchSim, player: SimPlayer, index: int) -> String:
	if index < 0 or index >= sim.layout.mailboxes.size() or not player.can_act(sim.now):
		return "ignored"
	if TownLayout.flat_distance(player.pos, sim.layout.mailboxes[index]) > Rules.f(&"cards.mailbox_reach_m") + 1.0:
		return "ignored"
	if sim.now < sim.mail_ready[index]:
		return "TOAST_MAIL_EMPTY"
	if not player.card.is_empty():
		return "TOAST_HAVE_CARD"
	sim.mail_ready[index] = sim.now + Rules.f(&"cards.mailbox_refill_s")
	player.card = draw(sim)
	if sim.is_trailing(player):
		var other: String = draw(sim)
		var strength: Dictionary = Rules.value(&"cards.strength")
		if float(strength[other]) > float(strength[player.card]):
			player.card = other
	sim.emit(&"mailbox_open", {"player": player.id, "box": index, "pos": sim.layout.mailboxes[index]})
	sim.tell(player.id, &"got_card", {"player": player.id, "card": player.card})
	return ""


static func draw(sim: MatchSim) -> String:
	var weights: Dictionary = Rules.value(&"cards.weights")
	var total: float = 0.0
	for id: String in weights:
		total += float(weights[id])
	var roll: float = sim.rng.randf() * total
	for id: String in weights:
		roll -= float(weights[id])
		if roll <= 0.0:
			return id
	return "skates"


## args: {dir, house}. `house` is the house the player points at or stands next to.
static func use(sim: MatchSim, player: SimPlayer, args: Dictionary) -> String:
	if player.card.is_empty() or not player.can_act(sim.now):
		return "ignored"
	var flat: Vector3 = TownLayout.flat(MatchSim.vector_of(args, "dir"))
	if flat.length() < 0.1:
		flat = Basis(Vector3.UP, player.yaw) * Vector3.FORWARD
	flat = flat.normalized()
	var card: String = player.card
	var problem: String = ""
	match card:
		"hook":
			problem = _hook(sim, player, flat)
		"skates":
			player.skates_until = sim.now + Rules.f(&"cards.skates_s")
			player.stuck_until = 0.0
		"glue":
			problem = _glue(sim, player)
		"fake_house":
			problem = _fake(sim, player)
		"smoke":
			sim.smokes[sim.new_id()] = {"pos": TownLayout.flat(player.pos),
					"until": sim.now + Rules.f(&"cards.smoke_s")}
		"shutters":
			sim.shutters[player.slot] = sim.now + Rules.f(&"cards.shutters_s")
		"nope":
			player.nope_until = sim.now + Rules.f(&"cards.nope_s")
		"deal_breaker":
			problem = _deal_breaker(sim, player, MatchSim.int_of(args, "house"))
	if not problem.is_empty():
		return problem
	player.card = ""
	player.stats["cards"] += 1
	sim.log.count("cards", card)
	sim.emit(StringName("card_" + card), {"player": player.id, "card": card, "pos": player.pos})
	return ""


## Nope!: the next tackle, hook or hit bounces back. True when it did.
static func bounce(sim: MatchSim, target: SimPlayer, attacker: SimPlayer) -> bool:
	if sim.now >= target.nope_until:
		return false
	target.nope_until = 0.0
	sim.emit(&"nope_bounce", {"player": target.id, "by": attacker.id if attacker != null else 0,
			"pos": target.pos})
	if attacker != null:
		Tackle.knock_down(sim, attacker, target)
	return true


## Pulls a house out of a rival's hands or off the road; with nothing to pull, pulls you.
static func _hook(sim: MatchSim, player: SimPlayer, flat: Vector3) -> String:
	if sim.now < player.stuck_until:
		return "TOAST_STUCK"
	var reach: float = Rules.f(&"cards.hook_m")
	var best: float = reach
	var victim: SimPlayer = null
	var loose: int = 0
	if player.carrying == 0:
		for peer: int in sim.players:
			var other: SimPlayer = sim.players[peer]
			var along: float = _ahead(player.pos, flat, other.pos)
			if peer != player.id and other.carrying != 0 and along < best \
					and sim.layout.clear_between(player.pos, other.pos):
				best = along
				victim = other
		for id: int in sim.houses:
			var at: Vector3 = sim.houses[id]["pos"]
			var along: float = _ahead(player.pos, flat, at)
			if sim.houses[id]["at"] == Houses.GROUND and along < best and sim.layout.clear_between(player.pos, at):
				best = along
				loose = id
				victim = null
	if victim != null:
		if bounce(sim, victim, player):
			return ""
		loose = victim.carrying
		victim.carrying = 0
	if loose != 0:
		sim.emit(&"hooked", {"player": player.id, "target": victim.id if victim != null else 0, "house": loose,
				"pos": sim.houses[loose]["pos"]})
		Houses.hold(sim, player, loose)
		return ""
	# The furthest dry, open place on the line.
	for step: int in range(ceili(reach), 2, -1):
		var to: Vector3 = TownLayout.flat(player.pos) + flat * step
		if not sim.layout.is_open(to, 0.7) or sim.layout.in_water(to) or not sim.layout.clear_between(player.pos, to):
			continue
		Houses.cancel(sim, player)
		var from: Vector3 = TownLayout.flat(player.pos)
		player.ride = {"from": from, "to": to, "start": sim.now,
				"end": sim.now + maxf(from.distance_to(to) / Rules.f(&"cards.hook_mps"), 0.2)}
		return ""
	return "TOAST_NO_ROOM"


## Distance to a point in front, or INF when it is behind or too far to the side.
static func _ahead(from: Vector3, flat: Vector3, at: Vector3) -> float:
	var offset: Vector3 = TownLayout.flat(at - from)
	var along: float = offset.dot(flat)
	var wide: float = Rules.f(&"cards.hook_aim_m") + along * 0.06
	return along if along > 0.5 and (offset - flat * along).length() <= wide else INF


static func _glue(sim: MatchSim, player: SimPlayer) -> String:
	if sim.layout.in_water(player.pos):
		return "TOAST_NO_ROOM"
	sim.glue[sim.new_id()] = {"pos": TownLayout.flat(player.pos), "owner": player.id,
			"until": sim.now + Rules.f(&"cards.glue_life_s")}
	return ""


static func _fake(sim: MatchSim, player: SimPlayer) -> String:
	var lot: int = Houses.free_lot(sim, player.slot, player.pos)
	if lot < 0:
		return "TOAST_FULL"
	# Dressed up as what the street is collecting, so that it looks worth stealing.
	var place: Dictionary = sim.layout.lot(player.slot, lot)
	var id: int = Houses.add(sim, sim.favourite_kind(player), 2, place["pos"])
	sim.houses[id].merge({"at": Houses.LOT, "slot": player.slot, "lot": lot, "yaw": place["yaw"],
			"fake": true}, true)
	return ""


static func _deal_breaker(sim: MatchSim, player: SimPlayer, id: int) -> String:
	if player.carrying != 0 or not sim.houses.has(id):
		return "TOAST_NEED_HOUSE"
	var house: Dictionary = sim.houses[id]
	if house["at"] != Houses.LOT or house["slot"] == player.slot \
			or TownLayout.flat_distance(player.pos, house["pos"]) > Rules.f(&"houses.reach_m") + 1.2:
		return "TOAST_NEED_HOUSE"
	if sim.now < float(sim.shutters.get(house["slot"], 0.0)):
		return "TOAST_SHUTTERS"
	Houses.cancel(sim, player)
	sim.house_notes[id]["robbery"] = {"thief": player.id, "owner": house["slot"], "start": sim.now}
	sim.log.count("robberies", "started")
	Houses.lift(sim, player, id, {"rob": true, "silent": true})
	return ""


static func tick(sim: MatchSim) -> void:
	for id: int in sim.smokes.keys():
		if sim.now >= float(sim.smokes[id]["until"]):
			sim.smokes.erase(id)
	for id: int in sim.glue.keys():
		var puddle: Dictionary = sim.glue[id]
		if sim.now >= float(puddle["until"]):
			sim.glue.erase(id)
			continue
		for peer: int in sim.players:
			var player: SimPlayer = sim.players[peer]
			if peer == puddle["owner"] or not player.connected or not player.ride.is_empty() \
					or player.pos.y > Rules.f(&"cards.glue_jump_m") or player.is_down(sim.now) \
					or TownLayout.flat_distance(player.pos, puddle["pos"]) > Rules.f(&"cards.glue_radius_m"):
				continue
			player.stuck_until = sim.now + Rules.f(&"cards.glue_s")
			player.skates_until = 0.0
			player.lunge = {}
			sim.glue.erase(id)
			sim.emit(&"stuck", {"player": peer, "pos": puddle["pos"]})
			break
