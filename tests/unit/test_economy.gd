# Money, claims, street completion, tolls, cashing and discarding.
extends SimCase


func test_starting_hand() -> void:
	sim = MatchSim.new()
	sim.start({1: {"pocket": "swap_meet"}, 2: {}}, 7)
	for peer: int in [1, 2]:
		var hand: Array = sim.players[peer].hand
		equal(hand.size(), 4, "four cards, one slot free for the first pick")
		var streets: Dictionary = {}
		for card: Dictionary in hand:
			if card["id"] == "deed":
				streets[card["street"]] = true
		check(streets.size() >= 2, "two deeds of different streets")
		check(hand.any(func(card: Dictionary) -> bool: return card["id"] == "cash_bundle"), "a cash bundle")
	check(sim.players[1].hand.any(func(card: Dictionary) -> bool: return card["id"] == "swap_meet"),
			"pocket card")


func test_timer_offers_two_cards_and_one_is_picked() -> void:
	begin(2)
	p(1).next_draw_at = sim.now + 1.0
	run(1.5)
	equal(p(1).offer.size(), 2, "two to choose from")
	equal(p(1).hand.size(), 0, "nothing until picked")
	var second: int = p(1).offer[1]["uid"]
	equal(sim.request(1, "pick", {"index": 1}), "", "picked")
	equal(p(1).hand[0]["uid"], second, "the chosen one")
	check(p(1).offer.is_empty(), "the other is gone")
	equal(sim.request(1, "pick", {"index": 0}), "nothing to pick", "no second pick")


func test_no_offer_when_the_hand_is_full() -> void:
	begin(2)
	for index: int in 5:
		give(1, "crowbar")
	p(1).next_draw_at = sim.now + 1.0
	run(2.0)
	check(p(1).offer.is_empty(), "no room, no offer")


func test_owned_buildings_pay_income() -> void:
	begin(2)
	Ownership.set_owner(sim, "mint:0", 1)
	sim.next_income_at = sim.now + 1.0
	run(1.5)
	near(p(1).vault, 0.5, 0.001, "low tier pays 0.5K")
	run(20.0)
	near(p(1).vault, 1.0, 0.001, "and again")
	near(p(2).vault, 0.0, 0.001, "nothing without buildings")


func test_claim_takes_time_and_consumes_the_card_on_completion() -> void:
	begin(2)
	var uid: int = give(1, "deed", "mint")
	equal(use(1, uid, {"target": "mint:0"}), "go to the door", "must walk there")
	place(1, door("mint:0"))
	equal(use(1, uid, {"target": "mint:0"}), "", "claim starts")
	run(1.0)
	equal(sim.buildings["mint:0"]["owner"], 0, "not yet")
	equal(p(1).hand.size(), 1, "card kept during the hold")
	run(0.6)
	equal(sim.buildings["mint:0"]["owner"], 1, "claimed after 1.5 s")
	equal(p(1).hand.size(), 0, "card consumed")


func test_wrong_street_and_owned_buildings_are_refused() -> void:
	begin(2)
	var uid: int = give(1, "deed", "mint")
	place(1, door("red_ink:0"))
	equal(use(1, uid, {"target": "red_ink:0"}), "wrong street", "colour must match")
	Ownership.set_owner(sim, "mint:0", 2)
	place(1, door("mint:0"))
	equal(use(1, uid, {"target": "mint:0"}), "already owned", "owned")


func test_walking_away_cancels_and_keeps_the_card() -> void:
	begin(2)
	var uid: int = give(1, "deed", "mint")
	place(1, door("mint:0"))
	use(1, uid, {"target": "mint:0"})
	run(0.5)
	place(1, Vector3(0, 0, 10))
	run(2.0)
	equal(sim.buildings["mint:0"]["owner"], 0, "no claim")
	equal(p(1).hand.size(), 1, "card kept")


func test_completing_a_street_and_passive_toll_with_cooldown() -> void:
	begin(2)
	own(1, "gold_bar")
	equal(sim.streets["gold_bar"]["owner"], 1, "complete")
	equal(count_events("street_complete"), 1, "announced once")
	p(2).carried = 10.0
	place(2, door("gold_bar:0"))
	run(0.1)
	near(p(2).carried, 8.0, 0.001, "high tier toll is 2K")
	near(p(1).vault, 2.0, 0.001, "owner receives it")
	place(2, Vector3(0, 0, 10))
	run(1.0)
	place(2, door("gold_bar:0"))
	run(0.1)
	near(p(2).carried, 8.0, 0.001, "10 s cooldown")
	place(2, Vector3(0, 0, 10))
	run(10.0)
	place(2, door("gold_bar:0"))
	run(0.1)
	near(p(2).carried, 6.0, 0.001, "pays again after the cooldown")


func test_toll_booth_penthouse_and_rent_hike() -> void:
	begin(2)
	own(1, "mint")
	place(1, door("mint:0"))
	p(2).vault = 30.0
	equal(use(1, give(1, "penthouse")), "", "penthouse on own street")
	equal(use(1, give(1, "toll_booth")), "", "booth")
	equal(use(1, give(1, "rent_hike")), "", "rent hike")
	place(1, Vector3(0, 0, 10))
	place(2, door("mint:0"))
	run(0.1)
	near(p(2).vault, 27.0, 0.001, "1K x 1.5 penthouse x 2 hike")
	run(2.0)
	near(p(2).vault, 25.5, 0.001, "booth charges again after 2 s, hike used up")


func test_street_cards_need_you_on_your_street() -> void:
	begin(2)
	equal(use(1, give(1, "toll_booth")), "stand on a street you have completed", "no street")


func test_debt_when_you_cannot_pay() -> void:
	begin(2)
	own(1, "gold_bar")
	Ownership.set_owner(sim, "mint:1", 2)
	p(2).carried = 0.5
	place(2, door("gold_bar:0"))
	run(0.1)
	near(p(1).vault, 0.5, 0.001, "pays what they have")
	check(sim.now < p(2).debt_until, "in debt")
	check(Ownership.is_debt_target(sim, "mint:1"), "cheapest building is exposed")


func test_deposit_carried_first_payment_and_net_worth() -> void:
	begin(2)
	p(1).carried = 4.0
	place(1, sim.vault_of(p(1)))
	run(0.1)
	near(p(1).vault, 4.0, 0.001, "deposited")
	near(p(1).carried, 0.0, 0.001, "empty handed")
	p(1).carried = 3.0
	near(Economy.take(p(1), 5.0), 5.0, 0.001, "paid in full")
	near(p(1).vault, 2.0, 0.001, "carried first, then vault")
	p(1).carried = 6.0
	own(1, "mint")
	near(Economy.net_worth(sim, p(1)), 2.0 + 3.0 + 6.0 + 5.0, 0.001, "vault + half carried + deeds + street")


func test_cashing_cards_and_ching_bonus() -> void:
	begin(2, ["ching", "oinkers"])
	for peer: int in [1, 2]:
		var uid: int = give(peer, "cash_bundle")
		p(peer).card(uid)["value"] = 2.0
		equal(sim.request(peer, "cash", {"uid": uid}), "only at your own vault", "not here")
		place(peer, sim.vault_of(p(peer)))
		equal(sim.request(peer, "cash", {"uid": give(peer, "crowbar")}), "only cash bundles", "no free money")
		equal(sim.request(peer, "cash", {"uid": uid}), "", "cashed")
	near(p(1).vault, 3.0, 0.001, "Ching gets +1K")
	near(p(2).vault, 2.0, 0.001, "others get card value")


func test_cash_bundle_values_and_discard() -> void:
	begin(2)
	var uid: int = give(1, "cash_bundle")
	var value: float = p(1).card(uid)["value"]
	check(value in [1.0, 2.0, 5.0], "face value %s" % value)
	equal(use(1, uid), "", "played")
	near(p(1).carried, value, 0.001, "now carried")
	equal(sim.request(1, "discard", {"uid": give(1, "smoke_bomb")}), "", "discard")
	equal(p(1).hand.size(), 0, "gone")


func test_payday_draws_two_with_one_overflow() -> void:
	begin(2)
	for index: int in 4:
		give(1, "crowbar")
	equal(use(1, give(1, "payday")), "", "play payday with a full hand")
	equal(p(1).hand.size(), 6, "4 + 2, capped at 6")


func test_deck_only_rolls_enabled_streets_and_weights() -> void:
	begin(2)
	for index: int in 300:
		check(sim.streets.has(Deck.roll_street(sim, [])), "street not in this match")
		check(Deck.roll_card(sim, p(1)) != "big_job", "Big Job is drop only")
	near(float(Deck.weights(sim, p(1))["crowbar"]), 9.0, 0.001, "comeback off by default")
	Rules.set_value(&"comeback.last_place_crowbar", 0.5)
	p(2).vault = 10.0
	near(float(Deck.weights(sim, p(1))["crowbar"]), 13.5, 0.001, "last place gets more when on")
	near(float(Deck.weights(sim, p(2))["crowbar"]), 9.0, 0.001, "leader does not")
	Rules.set_value(&"comeback.last_place_crowbar", 0)


func test_pocket_cards() -> void:
	var eligible: Array = CardDB.pocket_cards()
	check(not eligible.has("big_job"), "drop-only excluded")
	equal(eligible.size(), 15, "all the others")
