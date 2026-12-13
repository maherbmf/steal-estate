# Crowbar and the dial lock, Deed items, alarms, debt, Big Job, Swap Meet.
extends SimCase


func _rob(peer: int, building: String) -> String:
	place(peer, door(building))
	var reason: String = use(peer, give(peer, "crowbar"), {"target": building})
	if reason.is_empty():
		run(1.05)
	return reason


func test_full_heist() -> void:
	begin(3)
	own(2, "mint")
	equal(_rob(1, "mint:0"), "", "start")
	check(p(1).lock != null, "safe open")
	equal(p(1).hand.size(), 0, "crowbar consumed when the safe opens")
	run(2.1)
	equal(count_events("owner_alert"), 1, "owner warned after 2 s")
	p(1).crack["start"] = sim.now
	crack(1)
	equal(Heists.carried_by(sim, 1), "mint:0", "deed in hand")
	equal(sim.streets["mint"]["owner"], 0, "street no longer complete while in transit")
	place(1, sim.vault_of(p(1)))
	run(0.1)
	equal(sim.buildings["mint:0"]["owner"], 1, "banked: ownership moved")
	check(sim.deeds.is_empty(), "no longer in transit")


func test_cannot_rob_unowned_or_own_building_or_from_afar() -> void:
	begin(2)
	equal(_rob(1, "mint:0"), "needs a rival building", "unowned")
	Ownership.set_owner(sim, "mint:0", 1)
	equal(_rob(1, "mint:0"), "needs a rival building", "own")
	place(1, Vector3(0, 0, 10))
	equal(use(1, give(1, "crowbar"), {"target": "mint:0"}), "go to the door", "too far")


func test_alarm_blocks_marks_and_consumes() -> void:
	begin(2)
	Ownership.set_owner(sim, "mint:0", 2)
	place(2, door("mint:0"))
	equal(use(2, give(2, "alarm"), {"target": "mint:0"}), "", "install")
	run(1.05)
	check(sim.buildings["mint:0"]["alarm"], "installed")
	place(2, Vector3(0, 0, 10))
	_rob(1, "mint:0")
	check(p(1).lock == null, "no safe")
	equal(p(1).hand.size(), 0, "crowbar lost")
	check(not sim.buildings["mint:0"]["alarm"], "alarm used up")
	check(p(1).marked_until > sim.now + 7.0, "thief marked for 8 s")


func test_interrupted_start_keeps_the_crowbar() -> void:
	begin(2)
	Ownership.set_owner(sim, "mint:0", 2)
	place(1, door("mint:0"))
	use(1, give(1, "crowbar"), {"target": "mint:0"})
	run(0.3)
	sim.request(1, "cancel", {})
	run(1.0)
	equal(p(1).hand.size(), 1, "kept")


func test_lock_miss_penalty_and_latency_tolerance() -> void:
	var lock: DialLock = DialLock.new()
	lock.begin(5, {"stops": 3, "zone_deg": 40, "zone_shrink_deg": 6, "miss_penalty_s": 1.5,
			"needle_dps": 200, "speed_step": 0.25})
	equal(lock.widths, [40.0, 34.0, 28.0] as Array[float], "zones shrink")
	check(lock.speeds[2] > lock.speeds[0], "needle speeds up")
	equal(lock.on_press(0.01), "miss", "top of the dial is never a zone")
	equal(lock.on_press(1.0), "ignored", "frozen for 1.5 s")
	equal(lock.on_press(1.51 + lock.zones[0] / lock.speeds[0]), "hit", "hit after the freeze")
	begin(2)
	Ownership.set_owner(sim, "mint:0", 2)
	_rob(1, "mint:0")
	run(3.0)
	equal(sim.request(1, "press", {"t": 0.5, "rtt": 0.1}), "too late", "a stale press is refused")
	equal(sim.request(1, "press", {"t": 9.0, "rtt": 0.1}), "too late", "a press from the future is refused")


func test_penthouse_adds_a_stop_and_debt_halves() -> void:
	begin(2)
	own(2, "mint")
	sim.streets["mint"]["penthouse"] = true
	_rob(1, "mint:0")
	equal((p(1).lock as DialLock).stops, 4, "penthouse")
	begin(2)
	Ownership.set_owner(sim, "mint:0", 2)
	sim.buildings["mint:0"]["alarm"] = true
	p(2).debt_until = sim.now + 20.0
	_rob(1, "mint:0")
	check(p(1).lock != null, "alarm disabled by debt")
	equal((p(1).lock as DialLock).stops, 2, "half the stops")


func test_dropped_deed_returns_is_stolen_or_touched_by_owner() -> void:
	for case: String in ["timeout", "owner", "rival"]:
		begin(3)
		Ownership.set_owner(sim, "mint:0", 2)
		_rob(1, "mint:0")
		crack(1)
		var spot: Vector3 = Vector3(0, 0, 45)
		place(1, spot)
		run(0.1)
		sim.knock_down(p(1), p(3))
		check(sim.deeds.has("mint:0"), "on the ground")
		place(1, Vector3(0, 0, 60))
		if case == "timeout":
			run(10.1)
			check(not sim.deeds.has("mint:0"), "returned after 10 s")
		elif case == "owner":
			place(2, spot)
			run(0.1)
			check(not sim.deeds.has("mint:0"), "owner touch returns it")
		else:
			place(3, spot)
			run(0.1)
			equal(Heists.carried_by(sim, 3), "mint:0", "rival is now the thief")


func test_swap_meet() -> void:
	begin(2)
	Ownership.set_owner(sim, "gold_bar:0", 2)
	Ownership.set_owner(sim, "mint:0", 1)
	place(1, door("gold_bar:0"))
	equal(use(1, give(1, "swap_meet"), {"target": "gold_bar:0", "own": "mint:0"}), "", "start")
	run(2.05)
	equal(sim.buildings["gold_bar:0"]["owner"], 1, "got theirs")
	equal(sim.buildings["mint:0"]["owner"], 2, "gave mine")


func test_big_job_three_stages() -> void:
	begin(2)
	own(2, "mint")
	place(1, door("mint:0"))
	equal(use(1, give(1, "big_job"), {"target": "mint:0"}), "", "announce")
	equal(count_events("big_job"), 1, "told everyone")
	for index: int in 3:
		var building: String = "mint:%d" % index
		if index > 0:
			place(1, door(building))
			equal(sim.request(1, "job", {"target": building}), "", "stage %d" % index)
		run(1.05)
		equal((p(1).lock as DialLock).stops, 2, "two stops per stage")
		crack(1)
		place(1, sim.vault_of(p(1)))
		run(0.1)
	equal(sim.phase, MatchSim.Phase.OVER if Ownership.complete_streets(sim, 1).size() >= 3
			else MatchSim.Phase.MAIN, "phase")
	equal(sim.streets["mint"]["owner"], 1, "whole street taken")
	check(sim.big_job.is_empty(), "job finished")


func test_big_job_resume_window() -> void:
	begin(3)
	own(2, "mint")
	place(1, door("mint:0"))
	use(1, give(1, "big_job"), {"target": "mint:0"})
	run(0.3)
	sim.knock_down(p(1), p(3))
	run(14.0)
	check(not sim.big_job.is_empty(), "still open")
	run(1.5)
	check(sim.big_job.is_empty(), "expired after 15 s")


func test_big_job_expires_when_the_thief_walks_off() -> void:
	begin(3)
	own(2, "mint")
	place(1, door("mint:0"))
	use(1, give(1, "big_job"), {"target": "mint:0"})
	run(3.0)
	check(not sim.big_job.is_empty(), "running while at the safe")
	place(1, sim.layout.vaults[p(1).vault_index])
	run(14.0)
	check(not sim.big_job.is_empty(), "still open")
	run(1.5)
	check(sim.big_job.is_empty(), "abandoned job expired")


func test_big_job_gives_longer_between_stages() -> void:
	begin(3)
	own(2, "mint")
	sim.big_job = {"thief": 1, "street": "mint", "done": ["mint:0"], "resume_until": 0.0, "between": true}
	run(44.0)
	check(not sim.big_job.is_empty(), "time to walk to the next door")
	run(1.5)
	check(sim.big_job.is_empty(), "expired in the end")
