extends SimCase


func test_tackle_hits() -> void:
	begin()
	place(1, Vector3(8, 0, 8))
	place(2, Vector3(8, 0, 10.5))
	var id: int = carry(2, "pizza", 2)
	equal(sim.request(1, "tackle", {"dir": Vector3(0, 0, 1)}), "", "dive")
	for tick: int in 15:
		p(1).pos += Vector3(0, 0, 3.0 / 15.0)
		sim.step(DT)
	check(p(2).is_down(sim.now), "over they go")
	equal(sim.houses[id]["at"], Houses.GROUND, "house on the road")
	check(p(1).flop_until < sim.now, "a hit does not floor the tackler")


func test_tackle_miss() -> void:
	begin()
	place(1, Vector3(8, 0, 8))
	place(2, Vector3(-8, 0, 8))
	sim.request(1, "tackle", {"dir": Vector3(0, 0, 1)})
	run(0.3)
	check(sim.now < p(1).flop_until, "flat on the floor")
	run(0.8)
	equal(sim.request(1, "tackle", {"dir": Vector3(0, 0, 1)}), "ignored", "cooling down")
	run(0.6)
	equal(sim.request(1, "tackle", {"dir": Vector3(0, 0, 1)}), "", "ready again")


func test_safe_after_getting_up() -> void:
	begin()
	Tackle.knock_down(sim, p(2), p(1))
	run(Rules.f(&"tackle.down_s") + 0.1)
	check(not p(2).is_down(sim.now), "up again")
	check(not Tackle.can_fall(sim, p(2)), "but safe for a moment")
	run(Rules.f(&"tackle.immune_s"))
	check(Tackle.can_fall(sim, p(2)), "and then not")


func test_carriers_cannot_tackle_or_shoot() -> void:
	begin()
	carry(1)
	equal(sim.request(1, "tackle", {"dir": Vector3.RIGHT}), "ignored", "hands full")
	equal(sim.request(1, "fire", {"dir": Vector3.RIGHT}), "ignored", "hands full")


func test_every_blaster_takes_seconds() -> void:
	for character: String in ["oinkers", "vaultie", "ching", "sackett"]:
		begin(2, [character, "ching"])
		clear_houses()
		place(1, Vector3(8, 0, 4))
		place(2, Vector3(8, 0, 10))
		var start: float = sim.now
		while not p(2).is_down(sim.now) and sim.now - start < 20.0:
			sim.request(1, "fire", {"dir": Vector3(0, 0.0, 1), "aim": true})
			sim.step(DT)
		var took: float = sim.now - start
		check(took > 1.8 and took < 9.0, "%s floors a still target in %.1f s" % [character, took])


func test_wobble_drops_the_house_and_fades() -> void:
	begin()
	var id: int = carry(2)
	Combat.shake(sim, p(2), 100.0, 1)
	equal(p(2).carrying, 0, "dropped")
	check(sim.houses.has(id), "house survives")
	run(4.0)
	Combat.shake(sim, p(2), 50.0, 1)
	run(Rules.f(&"wobble.fade_delay_s") + 2.0)
	equal(p(2).wobble, 0.0, "fades away")


func test_mailbox() -> void:
	begin()
	place(1, sim.layout.mailboxes[0] + Vector3(0.5, 0, 0))
	equal(sim.request(1, "mail", {"box": 0}), "", "opened")
	check(Cards.ids().has(p(1).card), "a real card")
	equal(sim.request(1, "mail", {"box": 0}), "TOAST_MAIL_EMPTY", "empty now")
	run(Rules.f(&"cards.mailbox_refill_s") + 0.1)
	equal(sim.request(1, "mail", {"box": 0}), "TOAST_HAVE_CARD", "one card at a time")


func test_glue_and_skates() -> void:
	begin()
	clear_houses()
	p(2).card = "glue"
	place(2, Vector3(17, 0, 17))
	sim.request(2, "card", {})
	run(0.1)
	check(p(2).stuck_until < sim.now, "not my own glue")
	p(1).card = "skates"
	place(1, Vector3(17, 0.9, 17))
	sim.request(1, "card", {})
	run(0.1)
	check(p(1).skates_until > sim.now and p(1).stuck_until < sim.now, "jumped it")
	place(1, Vector3(17, 0, 17))
	run(0.1)
	check(p(1).stuck_until > sim.now and p(1).skates_until < sim.now, "stuck")
	equal(sim.glue.size(), 0, "used up")


func test_shutters_and_deal_breaker() -> void:
	begin()
	clear_houses()
	var id: int = stand(1, 0, "pizza", 3)
	visit(1, id)
	p(2).card = "shutters"
	sim.request(2, "card", {})
	equal(sim.request(1, "grab", {"house": id}), "TOAST_SHUTTERS", "locked")
	p(1).card = "deal_breaker"
	equal(sim.request(1, "card", {"house": id}), "TOAST_SHUTTERS", "even for this card")
	equal(p(1).card, "deal_breaker", "and the card is kept")
	run(Rules.f(&"cards.shutters_s"))
	equal(sim.request(1, "card", {"house": id}), "", "now")
	equal(p(1).carrying, id, "instantly")


func test_hook() -> void:
	begin()
	clear_houses()
	place(1, Vector3(8, 0, 2))
	place(2, Vector3(8, 0, 10))
	var id: int = carry(2, "fish", 3)
	p(1).card = "hook"
	equal(sim.request(1, "card", {"dir": Vector3(0, 0, 1)}), "", "yank")
	equal(p(1).carrying, id, "mine now")
	equal(p(2).carrying, 0, "not theirs")
	p(1).card = "hook"
	equal(sim.request(1, "card", {"dir": Vector3(0, 0, 1)}), "", "with full hands it pulls me")
	check(not p(1).ride.is_empty(), "riding")
	run(1.0)
	check(p(1).ride.is_empty() and p(1).pos.z > 8.0, "further on")


func test_nope() -> void:
	begin()
	place(1, Vector3(8, 0, 8))
	place(2, Vector3(8, 0, 9.5))
	p(2).card = "nope"
	sim.request(2, "card", {})
	sim.request(1, "tackle", {"dir": Vector3(0, 0, 1)})
	run(0.3)
	check(p(1).is_down(sim.now) and not p(2).is_down(sim.now), "bounced back")


func test_move_check() -> void:
	begin()
	var player: SimPlayer = p(1)
	place(1, Vector3(8, 0, 8))
	check(MoveCheck.allowed(sim, player, Vector3(8.4, 0, 8), 0.05), "a step")
	check(not MoveCheck.allowed(sim, player, Vector3(20, 0, 8), 0.05), "a jump across town")
	check(not MoveCheck.allowed(sim, player, Vector3(NAN, 0, 8), 0.05), "not a number")
	place(1, Vector3(2, 0, 2))
	check(not MoveCheck.allowed(sim, player, Vector3(3.9, 0, 3.9), 0.2), "inside a pillar")
