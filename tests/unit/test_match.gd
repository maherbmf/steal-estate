extends SimCase


func test_start() -> void:
	begin(4)
	equal(sim.phase, MatchSim.Phase.DAY, "day one")
	for slot: int in 4:
		equal(Houses.on_street(sim.houses, slot).size(), 1, "one house each")
	equal(sim.houses.size(), 4 + 4 + 1, "a delivery per player and one more")


func test_tower() -> void:
	begin()
	run(Rules.f(&"match.tower_at_s"))
	equal(count_events("tower_warning"), 1, "warning")
	var id: int = events_of("tower_warning")[0]["data"]["house"]
	equal(sim.houses[id]["floors"], 3, "three floors")
	equal(sim.request(1, "grab", {"house": id}), "ignored", "not while it hangs")
	run(Rules.f(&"match.tower_warning_s") + 0.1)
	equal(sim.houses[id]["at"], Houses.GROUND, "landed")


func test_payday_and_rent() -> void:
	begin(2)
	clear_houses()
	stand(0, 0, "donut", 3)
	var loose: int = carry(2, "fish", 3)
	place(2, Vector3(9, 0, 9))
	run(sim.time_left() + 0.05)
	equal(sim.phase, MatchSim.Phase.PAYDAY, "payday")
	equal(p(1).coins, 3, "three floors at x1")
	equal(p(2).coins, 0, "a house in hand pays nobody")
	equal(sim.request(2, "put", {}), "ignored", "frozen")
	run(sim.time_left() + 0.05)
	equal(sim.day, 2, "next day")
	equal(sim.rent_factor(), 2, "rent doubled")
	equal(sim.houses[loose]["at"], Houses.GROUND, "back in the Square")
	equal(p(2).carrying, 0, "empty hands")
	equal(count_events("gift"), 1, "last place gets a tower")
	equal(events_of("gift")[0]["data"]["player"], 2, "the right one")


func test_no_gift_when_level() -> void:
	begin(3)
	clear_houses()
	run(sim.time_left() + 0.05)
	run(sim.time_left() + 0.05)
	equal(count_events("gift"), 0, "nobody is last")


func test_full_match() -> void:
	begin(3)
	run((Rules.f(&"match.day_s") + 20.0) * 3.0)
	equal(sim.phase, MatchSim.Phase.OVER, "over after three days")
	equal(sim.results["rows"].size(), 3, "everyone is listed")
	for row: Dictionary in sim.results["rows"]:
		check(str(row["line"]["key"]).begins_with("LINE_"), "a line for everyone")


func test_tie_is_split_by_floors() -> void:
	begin(2)
	clear_houses()
	stand(1, 0, "donut", 2)
	equal(sim.standings()[0]["id"], 2, "more floors first")


func test_trailing() -> void:
	begin(4)
	clear_houses()
	p(1).coins = 10
	p(2).coins = 8
	p(3).coins = 4
	check(not sim.is_trailing(p(1)), "leader")
	check(not sim.is_trailing(p(2)), "second")
	check(sim.is_trailing(p(3)) and sim.is_trailing(p(4)), "last two")


func test_warmup_people_come_and_go() -> void:
	sim = MatchSim.new()
	sim.start_warmup(5, 6)
	sim.add_player(1, {"name": "A", "character": "ching"})
	sim.add_player(7, {"name": "B", "character": "oinkers"})
	equal(p(7).slot, 1, "own street")
	var id: int = carry(7)
	place(7, sim.layout.lot(1, 0)["pos"])
	run(0.1)
	equal(sim.houses[id]["at"], Houses.LOT, "houses work")
	equal(p(7).coins, 0, "but pay nothing")
	carry(7)
	sim.remove_player(7)
	check(sim.on_slot(1) == null, "gone")
	sim.add_player(9, {"name": "C"})
	equal(p(9).slot, 1, "seat reused")


func test_bad_requests() -> void:
	begin()
	for kind: String in ["grab", "release", "put", "throw", "tackle", "fire", "reload", "mail", "card", "x"]:
		for args: Dictionary in [{}, {"house": "x", "dir": 4, "held": "q", "box": 999, "swap": -1},
				{"dir": Vector3.INF, "held": NAN, "house": Vector3.ONE, "origin": Vector3.INF},
				{"dir": Vector3.ONE * NAN, "view_age": INF, "aim": "yes"}]:
			sim.request(1, kind, args)
			sim.request(55, kind, args)
	run(0.5)
	check(sim.players.size() == 4, "survived")


func test_rejoin() -> void:
	begin()
	var id: int = carry(2)
	p(2).coins = 7
	Rejoin.move(sim, 2, 44)
	equal(p(44).coins, 7, "kept coins")
	equal(sim.houses[id]["by"], 44, "kept the house")
	equal(p(44).slot, 1, "kept the street")


func test_test_players_finish_a_match() -> void:
	var home: int = 0
	for count: int in [2, 4, 6]:
		var group: TestPlayers = TestPlayers.create(count, 9)
		sim = MatchSim.new()
		sim.start(group.roster(), 77)
		for tick: int in 60 * 540:
			group.think(sim, DT)
			sim.step(DT)
			if sim.phase == MatchSim.Phase.OVER:
				break
		equal(sim.phase, MatchSim.Phase.OVER, "%d: finished" % count)
		check(sim.log.of("robberies", "started") > 0, "%d: somebody tried to steal" % count)
		home += sim.log.of("robberies", "home")
		check(sim.standings()[0]["coins"] > 10, "%d: somebody got rich" % count)
	check(home > 0, "some thefts get home")
