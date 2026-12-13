# Money: carried and vault cash, payments (carried first), debt, deposits, net worth.
class_name Economy
extends RefCounted


## Takes up to amount from the payer. Returns what was actually paid.
static func take(payer: SimPlayer, amount: float) -> float:
	var from_carried: float = minf(payer.carried, amount)
	payer.carried -= from_carried
	var from_vault: float = minf(payer.vault, amount - from_carried)
	payer.vault -= from_vault
	return from_carried + from_vault


## A debt-causing payment: toll, Collector or Tax Day.
static func charge(sim: MatchSim, payer: SimPlayer, amount: float) -> float:
	var paid: float = take(payer, amount)
	if paid < amount:
		payer.debt_until = sim.now + Rules.f(&"economy.debt_s")
		sim.emit(&"debt", {"player": payer.id})
	return paid


## What the payer owes once the receiver's Rent Hike is applied (and used up).
static func hiked(receiver: SimPlayer, amount: float) -> float:
	if not receiver.rent_hike:
		return amount
	receiver.rent_hike = false
	return amount * Rules.f(&"toll.rent_hike_multiplier")


static func deposit(sim: MatchSim, player: SimPlayer) -> void:
	if player.carried <= 0.0:
		return
	player.vault += player.carried
	player.stats["banked"] += player.carried
	sim.emit(&"deposit", {"player": player.id, "amount": player.carried, "pos": player.pos})
	player.carried = 0.0
	Flow.sudden_deposit(sim, player)


## Every owned building pays its owner on a shared timer, straight into the vault.
static func pay_income(sim: MatchSim) -> void:
	if sim.phase == MatchSim.Phase.SUDDEN or sim.now < sim.next_income_at:
		return
	sim.next_income_at = sim.now + Rules.f(&"income.interval_s")
	for peer: int in sim.players:
		var total: float = income_of(sim, peer)
		if total <= 0.0:
			continue
		var player: SimPlayer = sim.players[peer]
		var to: SimPlayer = sim.players.get(player.redirect_to, player)
		player.redirect_to = 0
		to.vault += total
		to.stats["banked"] += total
		if to != player:
			# Mail Redirect: both sides are told where the rent went.
			sim.emit(&"toll_paid", {"from": peer, "to": to.id, "amount": total, "pos": player.pos})
			continue
		sim.emit(&"income", {"player": to.id, "amount": total,
				"buildings": paying(sim, peer)}, to.id)


static func paying(sim: MatchSim, peer: int) -> Array[String]:
	var from: Array[String] = []
	for id: String in sim.buildings:
		if sim.buildings[id]["owner"] == peer and not sim.deeds.has(id):
			from.append(id)
	return from


## One payout for a player, with Neon Signs and Block Parties counted.
static func income_of(sim: MatchSim, peer: int) -> float:
	var total: float = 0.0
	for id: String in paying(sim, peer):
		var street: String = sim.layout.buildings[id]["street"]
		var pay: float = Rules.f(StringName("tiers.%s.income_k" % sim.layout.streets[street]["tier"]))
		if sim.buildings[id].get("fit", "") == "neon_sign":
			pay *= Rules.f(&"extra.neon_sign.income_factor")
		if sim.now < float(sim.streets[street].get("party_until", 0.0)):
			pay *= Rules.f(&"extra.block_party.income_factor")
		total += pay
	return total


static func bag_size(carried: float) -> int:
	var size: int = 0
	for step: Variant in Rules.value(&"economy.bag_steps_k"):
		if carried >= float(step):
			size += 1
	return size


static func net_worth(sim: MatchSim, player: SimPlayer) -> float:
	var total: float = player.vault + player.carried * Rules.f(&"win.carried_cash_factor")
	for id: String in sim.buildings:
		if sim.buildings[id]["owner"] == player.id and not sim.deeds.has(id):
			total += Ownership.deed_value(sim, id)
	total += Ownership.complete_streets(sim, player.id).size() * Rules.f(&"win.street_bonus_k")
	return total
