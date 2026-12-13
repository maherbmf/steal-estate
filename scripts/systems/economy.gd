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
		var player: SimPlayer = sim.players[peer]
		var total: float = 0.0
		var from: Array[String] = []
		for id: String in sim.buildings:
			if sim.buildings[id]["owner"] != peer or sim.deeds.has(id):
				continue
			var street: String = sim.layout.buildings[id]["street"]
			total += Rules.f(StringName("tiers.%s.income_k" % sim.layout.streets[street]["tier"]))
			from.append(id)
		if total <= 0.0:
			continue
		player.vault += total
		player.stats["banked"] += total
		sim.emit(&"income", {"player": peer, "amount": total, "buildings": from}, peer)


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
