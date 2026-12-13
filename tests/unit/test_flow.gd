# Phases, drops, Vault Rush, winning, ties, results, leaving players.
extends SimCase


func test_phases_and_time_win() -> void:
	sim = MatchSim.new()
	sim.start({1: {}, 2: {}}, 3)
	equal(sim.phase, MatchSim.Phase.WARMUP, "warmup first")
	equal(sim.request(1, "tackle", {}), "match not running", "no actions yet")
	run(5.1)
	equal(sim.phase, MatchSim.Phase.MAIN, "main")
	sim.players[1].vault = 10.0
	run(450.0)
	equal(sim.phase, MatchSim.Phase.RUSH, "rush after 7:30")
	run(90.1)
	equal(sim.phase, MatchSim.Phase.OVER, "over at 9:00")
	equal(sim.results[0]["id"], 1, "richest wins")
	for row: Dictionary in sim.results:
		check(not row["awards"].is_empty(), "everyone gets a callout")
	check(sim.match_log.summary().contains("ended by time"), "summary")


func test_three_streets_wins_at_once() -> void:
	begin(3)
	for street: String in ["mint", "gold_bar", "royalty"]:
		own(2, street)
	run(0.1)
	equal(sim.phase, MatchSim.Phase.OVER, "instant")
	equal(sim.results[0]["id"], 2, "winner listed first")
	equal(sim.match_log.how, "streets", "how")


func test_tie_goes_to_sudden_death() -> void:
	begin(2)
	sim.phase = MatchSim.Phase.RUSH
	sim.phase_ends = sim.now
	sim.players[1].vault = 0.0
	sim.players[2].vault = 0.0
	run(0.1)
	equal(sim.phase, MatchSim.Phase.SUDDEN, "tied")
	p(2).carried = 1.0
	place(2, sim.vault_of(p(2)))
	run(0.1)
	equal(sim.results[0]["id"], 2, "next deposit wins")


func test_vault_rush_doubles_tolls_and_speeds_draws() -> void:
	begin(2)
	own(1, "mint")
	near(Tolls.amount(sim, "mint"), 1.0, 0.001, "normal")
	sim.phase_ends = sim.now
	run(0.1)
	equal(sim.phase, MatchSim.Phase.RUSH, "rush")
	near(Tolls.amount(sim, "mint"), 2.0, 0.001, "doubled")
	check(not sim.crate.is_empty(), "a drop at once")
	p(1).next_draw_at = sim.now
	run(0.1)
	near(p(1).next_draw_at - sim.now, 10.0, 0.2, "draws twice as fast")


func test_drop_is_announced_then_taken_by_holding() -> void:
	begin(2)
	sim.next_drop_at = sim.now
	run(0.1)
	equal(count_events("drop_incoming"), 1, "announced")
	place(1, Drops.SPOT)
	equal(sim.request(1, "crate", {}), "nothing to take", "still falling")
	run(5.0)
	equal(sim.request(1, "crate", {}), "", "take")
	run(0.6)
	equal(p(1).hand.size(), 1, "got a rare card")
	check(sim.crate.is_empty(), "crate gone")


func test_leaving_frees_buildings_after_30_seconds() -> void:
	begin(3)
	Ownership.set_owner(sim, "mint:0", 2)
	p(2).connected = false
	p(2).remove_at = sim.now + 30.0
	run(29.0)
	equal(sim.buildings["mint:0"]["owner"], 2, "held during the reconnect window")
	run(1.5)
	equal(sim.buildings["mint:0"]["owner"], 0, "released")
	equal(sim.players.size(), 2, "removed")
