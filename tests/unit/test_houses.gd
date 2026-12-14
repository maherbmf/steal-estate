extends SimCase


func test_rent_and_sets() -> void:
	begin()
	clear_houses()
	for entry: Array in [[0, "donut", 1], [1, "donut", 2], [2, "donut", 1], [3, "fish", 3]]:
		stand(0, entry[0], entry[1], entry[2])
	equal(Houses.rent(Houses.on_street(sim.houses, 0)), 11, "the example in the rules pays 11")
	stand(0, 4, "donut", 3)
	equal(Houses.rent(Houses.on_street(sim.houses, 0)), 16, "the tallest three make the set")
	stand(0, 5, "donut", 1)
	equal(Houses.in_sets(Houses.on_street(sim.houses, 0)).size(), 3, "five of a kind is one set")


func test_six_is_two_sets() -> void:
	begin()
	clear_houses()
	for lot: int in 6:
		stand(1, lot, "cactus", 1)
	equal(Houses.rent(Houses.on_street(sim.houses, 1)), 12, "two sets")


func test_fetch_and_settle_pays_once() -> void:
	begin()
	clear_houses()
	var id: int = Houses.add(sim, "pizza", 2, Vector3(9, 0, 0))
	place(1, Vector3(9, 0, 2))
	equal(sim.request(1, "grab", {"house": id}), "", "grab accepted")
	run(0.4)
	equal(p(1).carrying, id, "in hand")
	equal(p(1).coins, 0, "nothing yet")
	place(1, sim.layout.lot(0, 2)["pos"] + Vector3(2, 0, 0))
	run(0.1)
	equal(sim.houses[id]["at"], Houses.LOT, "snapped home")
	equal(p(1).coins, 1, "move-in coin")
	# Out and back in again is not a second coin.
	visit(1, id)
	sim.request(1, "grab", {"house": id})
	run(0.8)
	equal(p(1).carrying, id, "own house stays in hand on own street")
	equal(sim.request(1, "put", {}), "", "put down")
	equal(sim.houses[id]["at"], Houses.LOT, "home again")
	equal(p(1).coins, 1, "still one coin")


func test_uproot_times_and_alarm() -> void:
	begin()
	clear_houses()
	var id: int = stand(1, 0, "fish", 2)
	visit(1, id)
	equal(sim.request(1, "grab", {"house": id}), "", "hold")
	equal(count_events("uproot_start"), 1, "everyone is told at once")
	equal(events_of("uproot_start")[0]["data"]["owner"], 2, "owner named")
	run(2.8)
	equal(p(1).carrying, 0, "not out yet")
	run(0.3)
	equal(p(1).carrying, id, "out after 3 s")
	equal(StateBuilder.private_state(sim, 2)["stolen"], [id], "the owner sees an arrow")


func test_golden_release() -> void:
	begin()
	clear_houses()
	var id: int = stand(1, 0, "fish", 2)
	visit(1, id)
	sim.request(1, "grab", {"house": id})
	var gold: float = p(1).action["gold_from"]
	check(gold > 1.5 and gold < 2.5, "gold part about a second early")
	run(gold + 0.15)
	sim.request(1, "release", {"held": sim.now - p(1).action["start"]})
	equal(p(1).carrying, id, "popped out early")


func test_early_release_loses_nothing() -> void:
	begin()
	clear_houses()
	var id: int = stand(1, 0, "fish", 1)
	visit(1, id)
	sim.request(1, "grab", {"house": id})
	run(0.4)
	sim.request(1, "release", {"held": 0.4})
	equal(p(1).carrying, 0, "still standing")
	check(p(1).action.is_empty(), "hands free")
	equal(sim.request(1, "grab", {"house": id}), "", "try again at once")


func test_lying_about_the_hold() -> void:
	begin()
	clear_houses()
	var id: int = stand(1, 0, "fish", 3)
	visit(1, id)
	sim.request(1, "grab", {"house": id})
	run(0.5)
	sim.request(1, "release", {"held": p(1).action["gold_from"] + 0.1})
	equal(p(1).carrying, 0, "the host does not believe a hold that did not happen")


func test_full_street_swaps() -> void:
	begin()
	clear_houses()
	var first: int = stand(0, 0, "fish", 1)
	for lot: int in range(1, 6):
		stand(0, lot, "pizza", 1)
	visit(1, first)
	var id: int = carry(1, "donut", 3)
	run(0.2)
	equal(p(1).carrying, id, "no free lot")
	equal(sim.request(1, "put", {}), "TOAST_FULL", "told why")
	equal(sim.request(1, "put", {"swap": first}), "", "swap")
	equal(sim.houses[id]["lot"], 0, "new one stands there")
	equal(sim.houses[first]["at"], Houses.GROUND, "old one went to the Square")
	check((sim.houses[first]["pos"] as Vector3).length() < 14.0, "in the Square")


func test_third_player_takes_a_dropped_house() -> void:
	begin()
	clear_houses()
	var id: int = carry(1, "cactus", 2)
	place(1, Vector3(0, 0, 24))
	Tackle.knock_down(sim, p(1), p(2))
	equal(p(1).carrying, 0, "dropped")
	equal(sim.houses[id]["at"], Houses.GROUND, "on the road")
	place(3, sim.houses[id]["pos"] + Vector3(0, 0, 1))
	sim.request(3, "grab", {"house": id})
	run(0.4)
	equal(p(3).carrying, id, "picked up at once")


func test_throw_flattens() -> void:
	begin()
	clear_houses()
	place(1, Vector3(8, 0, 2))
	place(2, Vector3(8, 0, 5))
	var id: int = carry(1)
	equal(sim.request(1, "throw", {"dir": Vector3(0, 0, 1)}), "", "thrown")
	run(0.6)
	check(p(2).is_down(sim.now), "flattened")
	equal(sim.houses[id]["at"], Houses.GROUND, "landed")


func test_throw_into_water_floats() -> void:
	begin()
	clear_houses()
	# Between two bridges.
	var way: Vector3 = Vector3(1, 0, 1).normalized()
	place(1, way * 13.5)
	var id: int = carry(1)
	sim.request(1, "throw", {"dir": way})
	run(0.8)
	equal(sim.houses[id]["at"], Houses.WATER, "splash")
	var before: Vector3 = Houses.water_point(sim.houses[id], sim.now)
	run(3.0)
	var after: Vector3 = Houses.water_point(sim.houses[id], sim.now)
	check(before.distance_to(after) > 1.0, "drifts")
	place(2, after.normalized() * 14.5)
	equal(sim.request(2, "grab", {"house": id}), "", "fished out from the bank")


func test_fake_house() -> void:
	begin()
	clear_houses()
	p(2).card = "fake_house"
	place(2, sim.layout.on_street(1, sim.layout.gate_r + 5.0, 0.0))
	equal(sim.request(2, "card", {}), "", "placed")
	var fake: int = sim.houses.keys()[0]
	equal(Houses.rent(Houses.on_street(sim.houses, 1)), 0, "a fake pays nothing")
	var seen: Dictionary = StateBuilder.public_state(sim)["houses"][fake]
	check(not seen.has("fake"), "rivals cannot tell")
	equal(StateBuilder.private_state(sim, 2)["fakes"], [fake], "the owner can")
	visit(1, fake)
	sim.request(1, "grab", {"house": fake})
	run(3.1)
	check(p(1).is_down(sim.now), "glitter")
	equal(p(1).carrying, 0, "nothing in hand")
	check(not sim.houses.has(fake), "gone")
