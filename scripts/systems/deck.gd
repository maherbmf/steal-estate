# The shared weighted deck: starting hands, the draw timer, Deed colours, cash values.
class_name Deck
extends RefCounted


static func make(sim: MatchSim, card_id: String, street: String = "") -> Dictionary:
	var value: float = float(CardDB.get_card(card_id).get("cash_value", 0))
	if card_id == "cash_bundle":
		value = float(_weighted(sim, Rules.value(&"cash_bundle.values"), Rules.value(&"cash_bundle.weights")))
	if card_id == "deed" and street.is_empty():
		street = roll_street(sim, [])
	return {"uid": sim.new_id(), "id": card_id, "value": value, "street": street}


static func deal_start(sim: MatchSim, player: SimPlayer) -> void:
	player.hand.clear()
	player.offer.clear()
	var used: Array[String] = []
	for index: int in Rules.i(&"hand.start_deeds"):
		var street: String = roll_street(sim, used)
		used.append(street)
		player.hand.append(make(sim, "deed", street))
	for index: int in Rules.i(&"hand.start_cash_bundles"):
		player.hand.append(make(sim, "cash_bundle"))
	var pocket: String = player.pocket
	if CardDB.get_card(pocket).get("optional", false) and not sim.optional_cards.has(pocket):
		pocket = "crowbar"
	_give(sim, player, make(sim, pocket))
	while player.hand.size() < Rules.i(&"hand.start_size"):
		_give(sim, player, make(sim, roll_card(sim, player)))
	player.next_draw_at = Rules.f(&"match.warmup_s") + Rules.f(&"draw.interval_s")


static func tick(sim: MatchSim, player: SimPlayer) -> void:
	if sim.now < player.next_draw_at:
		return
	var interval: float = Rules.f(&"draw.interval_s")
	if sim.phase == MatchSim.Phase.RUSH:
		interval *= Rules.f(&"draw.rush_interval_factor")
	player.next_draw_at = sim.now + interval
	if player.offer.is_empty() and player.hand.size() < Rules.i(&"hand.limit"):
		make_offer(sim, player)


## Cards to choose between; they join the hand only when picked.
static func make_offer(sim: MatchSim, player: SimPlayer) -> void:
	var seen: Array[String] = []
	for attempt: int in 20:
		if player.offer.size() >= Rules.i(&"draw.choices"):
			break
		var id: String = roll_card(sim, player)
		var street: String = roll_street(sim, [], player) if id == "deed" else ""
		if seen.has(id + street) and attempt < 19:
			continue
		seen.append(id + street)
		player.offer.append(make(sim, id, street))
	sim.emit(&"card_offer", {}, player.id)


static func pick(sim: MatchSim, player: SimPlayer, index: int) -> String:
	if index < 0 or index >= player.offer.size():
		return "nothing to pick"
	if player.hand.size() >= Rules.i(&"hand.limit"):
		return "hand full"
	var card: Dictionary = player.offer[index]
	player.offer.clear()
	_give(sim, player, card)
	sim.emit(&"card_draw", {"card": card["id"]}, player.id)
	return ""


static func draw(sim: MatchSim, player: SimPlayer) -> void:
	var card: Dictionary = make(sim, roll_card(sim, player))
	_give(sim, player, card)
	sim.emit(&"card_draw", {"card": card["id"]}, player.id)


static func weights(sim: MatchSim, player: SimPlayer) -> Dictionary:
	var table: Dictionary = (Rules.value(&"deck.weights") as Dictionary).duplicate()
	for id: String in table.keys():
		if CardDB.get_card(id).get("optional", false) and not sim.optional_cards.has(id):
			table.erase(id)
	var bonus: float = Rules.f(&"comeback.last_place_crowbar")
	if bonus > 0.0 and _is_last(sim, player):
		table["crowbar"] = float(table["crowbar"]) * (1.0 + bonus)
	return table


static func roll_card(sim: MatchSim, player: SimPlayer) -> String:
	var table: Dictionary = weights(sim, player)
	return _weighted(sim, table.keys(), table.values())


## A street in this match, favouring ones that still have unowned buildings.
static func roll_street(sim: MatchSim, exclude: Array[String], player: SimPlayer = null) -> String:
	var names: Array = []
	var odds: Array = []
	for street: String in sim.streets:
		if exclude.has(street):
			continue
		var unowned: int = 0
		var mine: int = 0
		for index: int in 3:
			var owner: int = sim.buildings[street + ":" + str(index)]["owner"]
			unowned += 1 if owner == 0 else 0
			mine += 1 if player != null and owner == player.id else 0
		var weight: float = 0.25 + unowned * 2.0
		if Rules.b(&"comeback.deed_finish_weight") and mine > 0:
			weight *= 1.0 + mine
		names.append(street)
		odds.append(weight)
	return _weighted(sim, names, odds)


static func _give(sim: MatchSim, player: SimPlayer, card: Dictionary) -> void:
	if card["id"] == "deed" and card["street"].is_empty():
		card["street"] = roll_street(sim, [], player)
	# A new grapple starts full, even if the last one was thrown away half used.
	if card["id"] == "grapple" and (player.grapple_left <= 0
			or not player.hand.any(func(held: Dictionary) -> bool: return held["id"] == "grapple")):
		player.grapple_left = Rules.i(&"grapple.charges")
	player.hand.append(card)
	sim.match_log.count("drawn", card["id"])


static func _is_last(sim: MatchSim, player: SimPlayer) -> bool:
	var mine: float = Economy.net_worth(sim, player)
	for peer: int in sim.players:
		if peer != player.id and Economy.net_worth(sim, sim.players[peer]) <= mine:
			return false
	return true


static func _weighted(sim: MatchSim, values: Array, odds: Array) -> Variant:
	var total: float = 0.0
	for weight: Variant in odds:
		total += float(weight)
	var roll: float = sim.rng.randf() * total
	for index: int in values.size():
		roll -= float(odds[index])
		if roll <= 0.0:
			return values[index]
	return values[values.size() - 1]
