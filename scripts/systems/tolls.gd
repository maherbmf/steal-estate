# Tolls on complete streets: once on entry (with a cooldown), or every 2 s under a Toll Booth.
class_name Tolls
extends RefCounted


static func amount(sim: MatchSim, street: String) -> float:
	var toll: float = Rules.f(StringName("tiers.%s.toll_k" % sim.layout.streets[street]["tier"]))
	if sim.streets[street]["penthouse"]:
		toll *= 1.0 + Rules.f(&"toll.penthouse_bonus")
	if sim.phase == MatchSim.Phase.RUSH:
		toll *= Rules.f(&"toll.rush_multiplier")
	return toll


static func tick(sim: MatchSim, player: SimPlayer) -> void:
	# The dead owe nothing for where they fell.
	if Combat.is_dead(player):
		return
	for street: String in sim.streets:
		var state: Dictionary = sim.streets[street]
		var inside: bool = sim.layout.on_street(player.pos, street)
		var entered: bool = inside and not player.inside.get(street, false)
		player.inside[street] = inside
		var owner: int = state["owner"]
		if not inside or owner == 0 or owner == player.id or not sim.players.has(owner) \
				or sim.now < player.exempt_until or sim.now < float(state.get("party_until", 0.0)):
			continue
		if sim.now < state["booth_until"]:
			if sim.now >= player.booth_next.get(street, 0.0):
				player.booth_next[street] = sim.now + Rules.f(&"toll.booth_interval_s")
				_pay(sim, player, sim.players[owner], street)
		elif entered and sim.now >= player.toll_ready.get(street, 0.0):
			player.toll_ready[street] = sim.now + Rules.f(&"toll.passive_cooldown_s")
			_pay(sim, player, sim.players[owner], street)


## Toll income goes straight to the owner's vault.
static func _pay(sim: MatchSim, payer: SimPlayer, owner: SimPlayer, street: String) -> void:
	var paid: float = Economy.charge(sim, payer, Economy.hiked(owner, amount(sim, street)))
	owner.vault += paid
	owner.stats["tolls"] += paid
	sim.emit(&"toll_paid", {"from": payer.id, "to": owner.id, "amount": paid,
			"street": street, "pos": payer.pos})
