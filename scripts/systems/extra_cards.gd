# The optional cards (spec 4.14): what each one does and the checks before it. Numbers are in
# rules.json under "extra". CardActions calls in here; a refusal returns the reason and keeps the card.
extends RefCounted

## Cards that upgrade one of your buildings. A building holds one of these or an Alarm.
const FITTINGS: Array[String] = ["neon_sign", "double_lock", "sticky_step"]
## Cards held at a door, besides the base ones.
const DOOR_CARDS: Array[String] = ["neon_sign", "double_lock", "sticky_step", "open_title",
		"quick_sale", "buyout", "condemned"]


static func n(path: String) -> float:
	return Rules.f(StringName("extra." + path))


static func fit_of(sim: MatchSim, building: String) -> String:
	return str(sim.buildings[building].get("fit", ""))


static func has_fitting(sim: MatchSim, building: String) -> bool:
	return sim.buildings[building]["alarm"] or not fit_of(sim, building).is_empty()


## Cards that take effect at once. "" means it worked and the card should be spent.
static func use(sim: MatchSim, player: SimPlayer, id: String, args: Dictionary) -> String:
	var target: String = str(args.get("target", ""))
	if DOOR_CARDS.has(id):
		return "go to the door" # handled by hold(); reaching here means no door was given
	var rival: SimPlayer = sim.players.get(int(args.get("rival", 0)))
	if id in ["mail_redirect", "tow_line"] and (rival == null or rival == player or not rival.connected):
		return "pick a rival"
	match id:
		"court_order":
			var found: int = 0
			for building: String in sim.deeds.keys():
				if sim.buildings[building]["owner"] == player.id:
					Heists.give_back(sim, building)
					found += 1
			if found == 0:
				return "nothing of yours is stolen"
		"loophole":
			player.exempt_until = sim.now + n("loophole.duration_s")
		"slip_away":
			player.slip_until = sim.now + n("slip_away.duration_s")
			player.rooted_until = 0.0
		"air_horn":
			var hit: int = 0
			for other: SimPlayer in _rivals_within(sim, player, n("air_horn.radius_m")):
				if other.action.is_empty() and other.lock == null:
					continue
				CardActions.cancel(sim, other)
				hit += 1
			if hit == 0:
				return "nobody close enough"
		"sticky_fingers":
			var best: SimPlayer = null
			for other: SimPlayer in _rivals_within(sim, player, n("sticky_fingers.range_m")):
				if other.carried > 0.0 and sim.now >= other.slip_until and not sim.in_own_vault(other) \
						and (best == null or other.carried > best.carried):
					best = other
			if best == null:
				return "nobody close enough"
			var taken: float = minf(best.carried, n("sticky_fingers.take_k"))
			best.carried -= taken
			player.carried += taken
			sim.emit(&"toll_paid", {"from": best.id, "to": player.id, "amount": taken, "pos": best.pos})
		"stethoscope":
			if player.stops_off > 0:
				return "already active"
			player.stops_off = roundi(n("stethoscope.stops_off"))
		"soft_shoes":
			if player.quiet:
				return "already active"
			player.quiet = true
		"clean_slate":
			if player.hand.size() < 2:
				return "nothing to swap out"
		"early_rent":
			if sim.phase == MatchSim.Phase.SUDDEN:
				return "no rent in sudden death"
			var due: float = Economy.income_of(sim, player.id) * n("early_rent.payouts")
			if due <= 0.0:
				return "you have no building"
			player.carried += due
		"block_party":
			for street: String in Ownership.complete_streets(sim, player.id):
				if sim.layout.on_street(player.pos, street):
					sim.streets[street]["party_until"] = sim.now + n("block_party.duration_s")
					return ""
			return "stand on a street you have completed"
		"courier":
			if player.carried <= 0.0:
				return "you carry no cash"
			var sent: float = player.carried * (1.0 - n("courier.fee_frac"))
			player.carried = 0.0
			player.vault += sent
			player.stats["banked"] += sent
			sim.emit(&"deposit", {"player": player.id, "amount": sent, "pos": player.pos})
			Flow.sudden_deposit(sim, player)
		"mail_redirect":
			if rival.redirect_to != 0:
				return "already active"
			if Economy.income_of(sim, rival.id) <= 0.0:
				return "they have no building"
			rival.redirect_to = player.id
		"cab_home":
			if sim.now < player.rooted_until:
				return "stuck in glue"
			if not Heists.carried_by(sim, player.id).is_empty():
				return "not while carrying a deed"
			if sim.in_own_vault(player):
				return "already at your vault"
			Rides.start(sim, player, "cab", sim.vault_of(player), n("cab_home.speed_mps"))
		"tow_line":
			return _tow(sim, player, rival)
		"marbles":
			Gadgets.place_trap(sim, player, "marbles")
		"cash_magnet":
			var got: float = 0.0
			for item: int in sim.cash.keys():
				if CityLayout.flat_distance(player.pos, sim.cash[item]["pos"]) <= n("cash_magnet.radius_m"):
					got += sim.cash[item]["amount"]
					sim.cash.erase(item)
			if got <= 0.0:
				return "no loose cash near"
			player.carried += got
			sim.emit(&"cash_pickup", {"player": player.id, "amount": got, "pos": player.pos})
		_:
			return "unknown card"
	return ""


## Starts the hold at a door for a fitting, claim, sale, purchase or notice.
static func hold(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String) -> String:
	if not CardActions.at_door(sim, player, target):
		return "go to the door"
	var id: String = card["id"]
	var reason: String = _door_reason(sim, player, id, target)
	if reason.is_empty():
		CardActions.start_action(sim, player, id, card["uid"], target, n(id + ".hold_s"))
	return reason


## The hold finished: everything is checked again, as the board may have changed.
static func finish(sim: MatchSim, player: SimPlayer, card: Dictionary, id: String, target: String) -> void:
	if card.is_empty() or card["id"] != id or not _door_reason(sim, player, id, target).is_empty():
		return
	CardActions.spend(sim, player, card)
	var owner: int = Ownership.owner_of(sim, target)
	match id:
		"neon_sign", "double_lock", "sticky_step":
			sim.buildings[target]["fit"] = id
		"open_title":
			player.stats["claims"] += 1
			Ownership.set_owner(sim, target, player.id)
			sim.emit(&"claim_done", {"player": player.id, "building": target, "pos": player.pos})
		"quick_sale":
			player.carried += Ownership.deed_value(sim, target) * n("quick_sale.value_factor")
			Ownership.set_owner(sim, target, 0)
		"buyout":
			var price: float = price_of(sim, target)
			Economy.take(player, price)
			sim.players[owner].vault += price
			Ownership.set_owner(sim, target, player.id)
			sim.emit(&"toll_paid", {"from": player.id, "to": owner, "amount": price, "pos": player.pos})
		"condemned":
			if sim.buildings[target]["alarm"] and not Ownership.is_debt_target(sim, target):
				Heists.trip_alarm(sim, player, target, owner, false)
				return
			Ownership.set_owner(sim, target, 0)
			sim.emit(&"owner_alert", {"building": target, "pos": player.pos}, owner)


static func price_of(sim: MatchSim, building: String) -> float:
	return Ownership.deed_value(sim, building) * n("buyout.price_factor")


static func _door_reason(sim: MatchSim, player: SimPlayer, id: String, target: String) -> String:
	var owner: int = Ownership.owner_of(sim, target)
	if FITTINGS.has(id):
		if owner != player.id:
			return "not your building"
		return "already has a fitting" if has_fitting(sim, target) else ""
	match id:
		"open_title":
			return "already owned" if sim.buildings[target]["owner"] != 0 or sim.deeds.has(target) else ""
		"quick_sale":
			return "" if owner == player.id else "not your building"
		"buyout", "condemned":
			if owner == 0 or owner == player.id or not sim.players.has(owner):
				return "needs a rival building"
			if sim.streets[sim.layout.buildings[target]["street"]]["owner"] != 0:
				return "that street is complete"
			if id == "buyout" and player.carried + player.vault < price_of(sim, target):
				return "not enough cash"
			return ""
	return "unknown card"


static func _tow(sim: MatchSim, player: SimPlayer, rival: SimPlayer) -> String:
	if CityLayout.flat_distance(player.pos, rival.pos) > n("tow_line.range_m"):
		return "out of range"
	if rival.is_down(sim.now) or not rival.ride.is_empty() or rival.swimming \
			or sim.now < rival.slip_until or sim.in_own_vault(rival):
		return "cannot reach them"
	var away: Vector3 = Vector3(rival.pos.x - player.pos.x, 0, rival.pos.z - player.pos.z)
	var to: Vector3 = Vector3(player.pos.x, 0, player.pos.z) + away.normalized() * n("tow_line.stop_m")
	if not Rides.can_land(sim, rival, to):
		return "cannot land there"
	CardActions.cancel(sim, rival)
	rival.lunge = {}
	Rides.start(sim, rival, "tow", to, n("tow_line.speed_mps"))
	return ""


static func _rivals_within(sim: MatchSim, player: SimPlayer, radius: float) -> Array[SimPlayer]:
	var found: Array[SimPlayer] = []
	for peer: int in sim.players:
		var other: SimPlayer = sim.players[peer]
		if other != player and other.connected and CityLayout.flat_distance(player.pos, other.pos) <= radius:
			found.append(other)
	return found
