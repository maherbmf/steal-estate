# Lock types 2 and 3 and their assignment by street tier (spec 4.8).
extends SimCase

const Combo := preload("res://scripts/systems/combo_lock.gd")
const KINDS: Dictionary = {"low": "dial", "mid": "combo", "high": "listen"}


func test_street_tier_picks_the_lock_and_every_lock_opens() -> void:
	var seen: Dictionary = {}
	for index: int in 24:
		begin(6)
		var building: String = sim.buildings.keys()[index % sim.buildings.size()]
		var tier: String = sim.layout.streets[sim.layout.buildings[building]["street"]]["tier"]
		if seen.has(tier):
			continue
		seen[tier] = true
		Ownership.set_owner(sim, building, 2)
		_rob(building)
		var lock: DialLock = p(1).lock as DialLock
		equal(lock.kind, KINDS[tier], tier + " lock")
		equal(lock.view()["kind"], KINDS[tier], "client is told")
		crack(1)
		equal(Heists.carried_by(sim, 1), building, tier + " lock opens")
	equal(seen.size(), 3, "all tiers tried")


func test_combo_ignores_presses_while_shown_and_shows_again_after_a_miss() -> void:
	var lock: Combo = Combo.new()
	lock.begin(7, {"stops": 6, "miss_penalty_s": 1.5, "show_s": 2.5, "step_s": 0.6})
	equal(lock.on_press(1.0), "ignored", "still being shown")
	var wrong: float = fposmod(lock.zones[0] + 180.0, 360.0) / lock.speeds[0]
	equal(lock.on_press(2.5 + wrong), "miss", "wrong arrow")
	equal(lock.on_press(2.5 + wrong + 1.0), "ignored", "shown again")
	for index: int in 6:
		var at: float = lock.stop_start + lock.zones[lock.stop] / lock.speeds[lock.stop]
		equal(lock.on_press(at), "done" if index == 5 else "hit", "arrow %d" % index)


func _rob(building: String) -> void:
	place(1, door(building))
	use(1, give(1, "crowbar"), {"target": building})
	run(1.05)
