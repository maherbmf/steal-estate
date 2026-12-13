# Tackle, traps, smoke, dart, grapple, zip line, drone, tax day and the canal.
extends SimCase


func _facing(peer: int, other: int, distance: float) -> void:
	place(peer, Vector3(0, 0, 45))
	place(other, Vector3(0, 0, 45 - distance))


func test_tackle_hit_drops_half_and_gives_immunity() -> void:
	begin(2)
	_facing(1, 2, 3.0)
	p(2).carried = 7.0
	equal(sim.request(1, "tackle", {"dir": Vector3.FORWARD}), "", "lunge")
	run(0.3)
	check(p(2).is_down(sim.now), "knocked down")
	near(p(2).carried, 3.0, 0.001, "half, rounded up")
	equal(sim.cash.size(), 1, "as a pickup")
	run(2.9)
	equal(sim.request(1, "tackle", {"dir": Vector3.FORWARD}), "", "cooldown over")
	run(0.3)
	check(p(2).is_down(sim.now), "immunity over by now (1.5 s down + 1 s)")


func test_tackle_miss_recovery_cooldown_and_vault_safety() -> void:
	begin(2)
	_facing(1, 2, 9.0)
	sim.request(1, "tackle", {"dir": Vector3.FORWARD})
	run(0.3)
	check(sim.now < p(1).recovery_until, "recovering after a miss")
	equal(sim.request(1, "tackle", {"dir": Vector3.FORWARD}), "busy", "cannot act")
	run(1.0)
	equal(sim.request(1, "tackle", {"dir": Vector3.FORWARD}), "cooling down", "3 s cooldown")
	run(3.0)
	place(2, sim.vault_of(p(2)))
	place(1, sim.vault_of(p(2)) + Vector3(0, 0, 2))
	sim.request(1, "tackle", {"dir": Vector3.FORWARD})
	run(0.3)
	check(not p(2).is_down(sim.now), "safe in own vault")


func test_tackle_rewinds_to_what_the_attacker_saw() -> void:
	for rewind: float in [0.0, 0.15]:
		begin(2)
		_facing(1, 2, 2.0)
		run(0.3)
		p(2).pos = Vector3(8, 0, 45) # stepped away a moment ago
		sim.request(1, "tackle", {"dir": Vector3.FORWARD, "view_age": rewind})
		run(0.1)
		equal(p(2).is_down(sim.now), rewind > 0.0, "rewind %s" % rewind)


func test_character_perks() -> void:
	begin(3, ["oinkers", "vaultie", "sackett"])
	p(2).carried = 10.0
	sim.knock_down(p(2), p(1))
	near(p(2).knocked_until - sim.now, 1.0, 0.001, "Vaultie gets up sooner")
	p(3).carried = 10.0
	sim.knock_down(p(3), p(1))
	near(p(3).carried, 7.0, 0.001, "Sackett keeps 70%")
	near(p(1).perk_value("speed_bonus_when_empty", 0.0), 0.06, 0.001, "Oinkers speed")


func test_glue_trap() -> void:
	begin(2)
	place(1, Vector3(0, 0, 45))
	for index: int in 3:
		equal(use(1, give(1, "glue_trap")), "", "place")
	equal(sim.traps.size(), 2, "max 2 active")
	run(0.2)
	check(sim.now >= p(1).rooted_until, "owner is not caught")
	place(2, Vector3(0, 0, 45))
	run(0.1)
	near(p(2).rooted_until - sim.now, 3.0, 0.15, "rooted 3 s")
	equal(sim.traps.size(), 1, "used up")


func test_smoke_silences_the_alarm() -> void:
	begin(2)
	Ownership.set_owner(sim, "mint:0", 2)
	sim.buildings["mint:0"]["alarm"] = true
	place(1, door("mint:0"))
	use(1, give(1, "smoke_bomb"), {"point": door("mint:0")})
	use(1, give(1, "crowbar"), {"target": "mint:0"})
	sim.events.clear()
	run(1.05)
	equal(count_events("owner_alert") + count_events("alarm_trip"), 0, "silent")
	check(sim.now >= p(1).marked_until, "not marked")
	run(8.0)
	check(sim.smokes.is_empty(), "smoke clears")


func test_stun_dart_hits_and_walls_stop_it() -> void:
	begin(2)
	_facing(1, 2, 20.0)
	equal(use(1, give(1, "stun_dart"), {"dir": Vector3.FORWARD}), "", "fire")
	run(1.0)
	check(p(2).stats["knocked"] == 1, "hit at 20 m")
	begin(2)
	var wall: Vector3 = sim.layout.buildings["mint:0"]["center"]
	place(1, Vector3(wall.x - 9, 0, wall.z))
	place(2, Vector3(wall.x + 9, 0, wall.z))
	use(1, give(1, "stun_dart"), {"dir": Vector3.RIGHT})
	run(1.0)
	equal(p(2).stats["knocked"], 0, "stopped by the building")


func test_grapple_uses_three_charges_and_crosses_the_canal() -> void:
	begin(2)
	var uid: int = give(1, "grapple")
	place(1, Vector3(10, 0, 30))
	equal(use(1, uid, {"point": Vector3(10, 0, 20)}), "cannot land there", "no landing in water")
	equal(use(1, uid, {"point": Vector3(10, 0, -20)}), "out of range", "18 m")
	equal(use(1, uid, {"point": Vector3(10, 0, 13)}), "", "over the moat")
	run(1.0)
	near(p(1).pos.z, 13.0, 0.01, "arrived")
	equal(p(1).hand.size(), 1, "card stays while charges remain")
	use(1, uid, {"point": Vector3(8, 0, 13)})
	run(1.0)
	use(1, uid, {"point": Vector3(6, 0, 13)})
	run(1.0)
	equal(p(1).hand.size(), 0, "used up after 3")


func test_zip_line() -> void:
	begin(2)
	var line: Dictionary = sim.layout.ziplines[0]
	place(1, line["from"])
	equal(sim.request(1, "zip", {}), "", "ride")
	run(3.0)
	near(CityLayout.flat_distance(p(1).pos, line["to"]), 0.0, 0.1, "at the far end")


func test_collector() -> void:
	begin(2)
	p(2).carried = 8.0
	place(2, Vector3(0, 0, 45))
	equal(use(1, give(1, "collector"), {"rival": 2}), "", "send")
	run(14.0)
	near(p(2).carried, 3.0, 0.001, "paid 5K")
	near(p(1).carried + p(1).vault, 5.0, 0.001, "delivered to the sender")
	begin(2)
	p(2).carried = 8.0
	use(1, give(1, "collector"), {"rival": 2})
	place(2, sim.vault_of(p(2)))
	run(3.0)
	near(p(2).carried + p(2).vault, 8.0, 0.001, "escaped into the vault")
	check(sim.drones.is_empty(), "drone gave up")


func test_tax_day() -> void:
	begin(3)
	p(2).carried = 1.0
	p(2).vault = 4.0
	equal(use(1, give(1, "tax_day")), "", "play")
	near(p(2).vault, 3.0, 0.001, "carried first, then vault")
	equal(sim.cash.size(), 1, "only rivals who had money drop it")


func test_canal_floats_cash_and_deeds_and_swimmers_cannot_act() -> void:
	begin(2)
	Ownership.set_owner(sim, "mint:0", 2)
	p(1).carried = 6.0
	Heists.drop(sim, "mint:0", Vector3(0, 0, 45))
	sim.deeds["mint:0"]["carrier"] = 1
	place(1, Vector3(20, -1.5, 10))
	run(0.1)
	check(p(1).swimming, "swimming")
	near(p(1).carried, 0.0, 0.001, "cash lost to the water")
	check(sim.cash.values()[0]["floating"] and sim.deeds["mint:0"]["floating"], "both float")
	check(not p(1).can_act(sim.now), "no cards while swimming")
	var before: Vector3 = sim.cash.values()[0]["pos"]
	place(1, Vector3(0, 0, 45))
	run(2.0)
	check(before.distance_to(sim.cash.values()[0]["pos"]) > 0.5, "drifts")
	run(13.2)
	check(not sim.deeds.has("mint:0"), "deed returns after 15 s")
	run(5.0)
	check(sim.cash.is_empty(), "cash gone after 20 s")


func test_tax_day_cash_is_not_picked_straight_back_up() -> void:
	begin(2)
	var spot: Vector3 = Vector3(0, 0, 40)
	place(2, spot)
	p(2).carried = 5.0
	p(1).pos = sim.vault_of(p(1))
	use(1, give(1, "tax_day"))
	run(3.0)
	near(p(2).carried, 3.0, 0.01, "the victim got the money back without moving")


func test_big_job_ends_when_nothing_is_left_to_rob() -> void:
	begin(2)
	var streets: Array = sim.layout.streets.keys()
	sim.big_job = {"thief": 1, "street": streets[0], "done": [], "resume_until": 0.0}
	own(2, streets[0])
	run(0.2)
	check(not sim.big_job.is_empty(), "a job with safes left was cancelled")
	for index: int in 3:
		Ownership.set_owner(sim, "%s:%d" % [streets[0], index], 0)
	run(0.2)
	check(sim.big_job.is_empty(), "the job should be over")
