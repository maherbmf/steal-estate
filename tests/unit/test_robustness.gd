# Malformed client messages and playtest edge cases.
extends SimCase


func test_wrong_typed_request_args_are_ignored() -> void:
	begin()
	var junk: Array = [null, [1], {"a": 1}, "x", Vector2.ONE, INF, NAN, Vector3(NAN, 0, INF)]
	for value: Variant in junk:
		for kind: String in ["use", "cash", "discard", "tackle", "press", "job", "zip", "crate"]:
			sim.request(1, kind, {"uid": value, "rival": value, "view_age": value, "t": value,
					"rtt": value, "dir": value, "point": value, "target": value, "own": value})
			p(1).lunge = {}
			p(1).tackle_ready_at = 0.0
		for card: String in ["stun_dart", "smoke_bomb", "grapple", "collector"]:
			use(1, give(1, card), {"dir": value, "point": value, "rival": value})
	for id: int in sim.smokes:
		check((sim.smokes[id]["pos"] as Vector3).is_finite(), "smoke position stays finite")
	for id: int in sim.darts:
		check((sim.darts[id]["pos"] as Vector3).is_finite(), "dart position stays finite")


func test_host_survives_junk_hello_choose_and_pos() -> void:
	var host: HostSession = HostSession.new()
	host._on_message(2, "hello", {"name": [], "token": {}, "character": 5, "pocket": 7})
	host._on_message(2, "choose", {"character": [1], "pocket": {"a": 1}})
	check(host.roster.has(2), "joined with defaults")
	check(host.roster[2]["pocket"] == "crowbar", "bad pocket ignored")
	begin()
	host.sim = sim
	var before: float = p(1).yaw
	for value: Variant in [null, [1], {}, "x", NAN]:
		host._on_message(1, "pos", {"pos": p(1).pos, "yaw": value})
	check(p(1).yaw == before, "bad yaw ignored")
	host.free()


func test_crack_never_leaves_two_deeds_in_hand() -> void:
	begin()
	own(2, sim.streets.keys()[0])
	var street: String = sim.streets.keys()[0]
	Heists._succeed(sim, p(1), street + ":0")
	Heists._succeed(sim, p(1), street + ":1")
	check(sim.deeds[street + ":0"]["carrier"] == 0, "first deed dropped")
	check(sim.deeds[street + ":1"]["carrier"] == 1, "new deed carried")


func test_sudden_death_ends_when_the_tied_rival_leaves() -> void:
	begin()
	sim.phase = MatchSim.Phase.SUDDEN
	sim.phase_ends = sim.now + 100.0
	sim.tied = [1, 2]
	Flow.remove_player(sim, 2)
	check(sim.phase == MatchSim.Phase.OVER, "match over")
	check(sim.results[0]["id"] == 1, "remaining tied player wins")


func test_glue_holds_against_zip_and_grapple() -> void:
	begin()
	p(1).rooted_until = sim.now + 3.0
	place(1, sim.layout.ziplines[0]["from"])
	check(sim.request(1, "zip", {}) != "", "no zip while rooted")
	check(use(1, give(1, "grapple"), {"point": p(1).pos}) != "", "no grapple while rooted")
	check(p(1).ride.is_empty(), "not riding")


func test_grapple_cannot_land_in_a_rival_vault() -> void:
	begin()
	var vault: Vector3 = sim.vault_of(p(2))
	place(1, vault.move_toward(Vector3.ZERO, 10.0))
	check(use(1, give(1, "grapple"), {"point": vault}) != "", "refused")
	check(p(1).ride.is_empty(), "not riding")


func test_a_new_grapple_has_full_charges() -> void:
	begin()
	var uid: int = give(1, "grapple")
	p(1).grapple_left = 1
	sim.request(1, "discard", {"uid": uid})
	give(1, "grapple")
	check(p(1).grapple_left == Rules.i(&"grapple.charges"), "full charges")


func test_host_ignores_a_pong_from_a_client() -> void:
	var before: float = Net.rtt
	Net._deliver(2, "pong", {"at": [1]})
	Net._deliver(2, "pong", {"at": 0})
	check(Net.rtt == before, "host round trip unchanged")
