# Playing, cashing and discarding cards, and the hold-to-interact actions they start.
# Every request is validated here before anything changes.
class_name CardActions
extends RefCounted

const Extra := preload("res://scripts/systems/extra_cards.gd")


static func use(sim: MatchSim, player: SimPlayer, args: Dictionary) -> String:
	var card: Dictionary = player.card(int(args.get("uid", 0)))
	if card.is_empty():
		return "not your card"
	if not player.can_act(sim.now):
		return "busy"
	if not player.action.is_empty():
		return "already interacting"
	var target: String = str(args.get("target", ""))
	match str(card["id"]):
		"deed":
			return _claim(sim, player, card, target)
		"alarm":
			return _install(sim, player, card, target)
		"crowbar", "big_job":
			return Heists.begin(sim, player, card, target)
		"swap_meet":
			return Heists.begin_swap(sim, player, card, target, str(args.get("own", "")))
		"cash_bundle":
			player.carried += float(card["value"])
		"payday":
			player.remove_card(card["uid"])
			for index: int in Rules.i(&"payday.draw"):
				if player.hand.size() < Rules.i(&"hand.limit") + Rules.i(&"payday.overflow"):
					Deck.draw(sim, player)
		"rent_hike":
			player.rent_hike = true
		"penthouse", "toll_booth":
			var reason: String = _street_card(sim, player, str(card["id"]))
			if not reason.is_empty():
				return reason
		"tax_day":
			Gadgets.tax_day(sim, player)
		"collector":
			var rival: int = int(args.get("rival", 0))
			if rival == player.id or not sim.players.has(rival):
				return "pick a rival"
			Gadgets.send_drone(sim, player, sim.players[rival])
		"glue_trap":
			Gadgets.place_trap(sim, player)
		"smoke_bomb":
			Gadgets.throw_smoke(sim, player, args.get("point", player.pos))
		"stun_dart":
			Gadgets.fire_dart(sim, player, args.get("dir", Vector3.FORWARD))
		"grapple":
			return Rides.grapple(sim, player, card, args.get("point", player.pos))
		_:
			var id: String = card["id"]
			if Extra.DOOR_CARDS.has(id):
				return Extra.hold(sim, player, card, target)
			var refused: String = Extra.use(sim, player, id, args)
			if not refused.is_empty():
				return refused
			if id == "clean_slate":
				spend(sim, player, card)
				var count: int = player.hand.size()
				player.hand.clear()
				for index: int in count:
					Deck.draw(sim, player)
				return ""
	spend(sim, player, card)
	return ""


## Removes a card that has taken effect.
static func spend(sim: MatchSim, player: SimPlayer, card: Dictionary) -> void:
	player.remove_card(card["uid"])
	player.stats["cards"] += 1
	sim.match_log.count("played", card["id"])
	sim.emit(&"card_play", {"player": player.id, "card": card["id"], "pos": player.pos})


static func cash_card(sim: MatchSim, player: SimPlayer, uid: int) -> String:
	var card: Dictionary = player.card(uid)
	if card.is_empty():
		return "not your card"
	if not sim.in_own_vault(player) or not player.can_act(sim.now):
		return "only at your own vault"
	if card["id"] != "cash_bundle":
		return "only cash bundles"
	cancel(sim, player)
	var value: float = float(card["value"]) + player.perk_value("cash_card_bonus_k", 0.0)
	player.vault += value
	player.stats["banked"] += value
	player.remove_card(uid)
	sim.match_log.count("cashed", card["id"])
	sim.emit(&"deposit", {"player": player.id, "amount": value, "pos": player.pos})
	Flow.sudden_deposit(sim, player)
	return ""


static func discard(sim: MatchSim, player: SimPlayer, uid: int) -> String:
	var card: Dictionary = player.card(uid)
	if card.is_empty():
		return "not your card"
	if not player.action.is_empty() and player.action["uid"] == uid:
		cancel(sim, player)
	player.remove_card(uid)
	sim.match_log.count("discarded", card["id"])
	sim.emit(&"discard", {"player": player.id}, player.id)
	return ""


static func start_action(sim: MatchSim, player: SimPlayer, kind: String, uid: int,
		target: String, hold_s: float, extra: Dictionary = {}) -> void:
	player.action = {"kind": kind, "uid": uid, "target": target,
			"start": sim.now, "end": sim.now + hold_s}
	player.action.merge(extra)
	sim.emit(&"action_start", {"player": player.id, "kind": kind, "pos": player.pos})


static func cancel(_sim: MatchSim, player: SimPlayer) -> void:
	player.action = {}
	player.lock = null
	player.crack = {}


static func tick(sim: MatchSim, player: SimPlayer) -> void:
	if player.action.is_empty():
		return
	if player.is_down(sim.now) or not _in_reach(sim, player):
		player.action = {}
		return
	if sim.now < player.action["end"]:
		return
	var action: Dictionary = player.action
	player.action = {}
	var card: Dictionary = player.card(action["uid"])
	var target: String = action["target"]
	match str(action["kind"]):
		"claim":
			if not card.is_empty() and sim.buildings[target]["owner"] == 0:
				spend(sim, player, card)
				player.stats["claims"] += 1
				Ownership.set_owner(sim, target, player.id)
				sim.match_log.note(sim.now, player.id, "claimed " + target)
				sim.emit(&"claim_done", {"player": player.id, "building": target, "pos": player.pos})
		"install":
			if not card.is_empty() and Ownership.owner_of(sim, target) == player.id \
					and not Extra.has_fitting(sim, target):
				spend(sim, player, card)
				sim.buildings[target]["alarm"] = true
		"crack_start":
			Heists.open_safe(sim, player, card, target)
		"swap":
			Heists.finish_swap(sim, player, card, target, action["own"])
		"crate":
			Drops.take(sim, player)
		_:
			Extra.finish(sim, player, card, str(action["kind"]), target)


static func _in_reach(sim: MatchSim, player: SimPlayer) -> bool:
	var target: String = player.action["target"]
	var at: Vector3 = Drops.position(sim) if target.is_empty() \
			else sim.layout.buildings[target]["door"]
	return CityLayout.flat_distance(player.pos, at) <= Rules.f(&"interact.range_m")


static func at_door(sim: MatchSim, player: SimPlayer, building: String) -> bool:
	return sim.layout.buildings.has(building) and CityLayout.flat_distance(player.pos,
			sim.layout.buildings[building]["door"]) <= Rules.f(&"interact.range_m")


static func _claim(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String) -> String:
	if not at_door(sim, player, target):
		return "go to the door"
	if sim.layout.buildings[target]["street"] != card["street"]:
		return "wrong street"
	if sim.buildings[target]["owner"] != 0 or sim.deeds.has(target):
		return "already owned"
	start_action(sim, player, "claim", card["uid"], target, Rules.f(&"claim.hold_s"))
	return ""


static func _install(sim: MatchSim, player: SimPlayer, card: Dictionary, target: String) -> String:
	if not at_door(sim, player, target):
		return "go to the door"
	if Ownership.owner_of(sim, target) != player.id:
		return "not your building"
	if sim.buildings[target]["alarm"]:
		return "already has an alarm"
	if Extra.has_fitting(sim, target):
		return "already has a fitting"
	start_action(sim, player, "install", card["uid"], target, Rules.f(&"alarm.install_hold_s"))
	return ""


## Toll Booth and Penthouse are played while standing on your own complete street.
static func _street_card(sim: MatchSim, player: SimPlayer, card_id: String) -> String:
	for street: String in Ownership.complete_streets(sim, player.id):
		if not sim.layout.on_street(player.pos, street):
			continue
		if card_id == "toll_booth":
			sim.streets[street]["booth_until"] = sim.now + Rules.f(&"toll.booth_duration_s")
		elif sim.streets[street]["penthouse"]:
			return "already has a penthouse"
		else:
			sim.streets[street]["penthouse"] = true
		return ""
	return "stand on a street you have completed"
