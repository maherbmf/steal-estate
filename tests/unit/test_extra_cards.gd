# The optional cards: one test each, plus the rules for switching them on.
extends SimCase

const Extra := preload("res://scripts/systems/extra_cards.gd")

var _a: String
var _b: String


func _setup() -> void:
	begin(2)
	var names: Array = sim.layout.streets.keys()
	names.sort()
	_a = names[0] + ":0"
	_b = names[1] + ":0"


func _street(building: String) -> String:
	return sim.layout.buildings[building]["street"]


## Plays a door card and waits out the hold.
func _hold(peer: int, id: String, building: String) -> String:
	place(peer, door(building))
	var reason: String = use(peer, give(peer, id), {"target": building})
	run(Extra.n(id + ".hold_s") + 0.1)
	return reason


func _now(peer: int, id: String, args: Dictionary = {}) -> String:
	return use(peer, give(peer, id), args)


func _steal(building: String) -> void:
	if Ownership.owner_of(sim, building) != 2:
		Ownership.set_owner(sim, building, 2)
	place(1, door(building))
	equal(use(1, give(1, "crowbar"), {"target": building}), "", "crowbar")
	run(Rules.f(&"crack.start_hold_s") + 0.1)


func test_neon_sign_doubles_income_and_blocks_alarm() -> void:
	_setup()
	Ownership.set_owner(sim, _a, 1)
	var base: float = Economy.income_of(sim, 1)
	equal(_hold(1, "neon_sign", _a), "", "fitted")
	near(Economy.income_of(sim, 1), base * 2.0, 0.001, "double")
	equal(use(1, give(1, "alarm"), {"target": _a}), "already has a fitting", "one upgrade each")
	Ownership.set_owner(sim, _a, 2)
	near(Economy.income_of(sim, 2), base, 0.001, "gone with the building")


func test_double_lock_and_stethoscope_change_stops() -> void:
	_setup()
	Ownership.set_owner(sim, _b, 2)
	equal(_hold(2, "double_lock", _b), "", "fitted")
	_steal(_b)
	equal(p(1).lock.zones.size(), Rules.i(&"crack.stops") + 2, "harder")
	CardActions.cancel(sim, p(1))
	equal(_now(1, "stethoscope"), "", "listening")
	_steal(_a)
	equal(p(1).lock.zones.size(), Rules.i(&"crack.stops") - 2, "quicker")
	equal(p(1).stops_off, 0, "used up")


func test_sticky_step_roots_the_thief_and_slip_away_frees() -> void:
	_setup()
	Ownership.set_owner(sim, _b, 2)
	equal(_hold(2, "sticky_step", _b), "", "fitted")
	_steal(_b)
	crack(1)
	check(sim.now < p(1).rooted_until, "stuck with the deed")
	equal(_now(1, "slip_away"), "", "slips")
	check(sim.now >= p(1).rooted_until, "free")
	check(not Tackle.can_be_hit(sim, p(2), p(1)), "cannot be caught")
	run(Extra.n("slip_away.duration_s") + 0.1)
	place(1, Vector3(0, 0, 45))
	check(Tackle.can_be_hit(sim, p(2), p(1)), "wears off")


func test_court_order_returns_a_stolen_deed() -> void:
	_setup()
	equal(_now(2, "court_order"), "nothing of yours is stolen", "kept for later")
	equal(p(2).hand.size(), 1, "not spent")
	_steal(_b)
	crack(1)
	equal(Heists.carried_by(sim, 1), _b, "in hand")
	equal(_now(2, "court_order"), "", "recalled")
	equal(Ownership.owner_of(sim, _b), 2, "home again")


func test_loophole_pays_nothing() -> void:
	_setup()
	p(2).carried = 8.0
	equal(_now(2, "loophole"), "", "on")
	_now(1, "tax_day")
	near(p(2).carried, 8.0, 0.001, "no tax")
	own(1, _street(_a))
	place(2, door(_a))
	run(0.2)
	near(p(2).carried, 8.0, 0.001, "no toll")


func test_air_horn_interrupts() -> void:
	_setup()
	equal(_now(1, "air_horn"), "nobody close enough", "kept")
	Ownership.set_owner(sim, _a, 2)
	place(1, door(_a))
	use(1, give(1, "crowbar"), {"target": _a})
	place(2, door(_a) + Vector3(5, 0, 0))
	equal(_now(2, "air_horn"), "", "honk")
	check(p(1).action.is_empty(), "stopped")


func test_sticky_fingers_takes_carried_cash() -> void:
	_setup()
	p(2).carried = 6.0
	place(1, Vector3(0, 0, 45))
	place(2, Vector3(0, 0, 36))
	equal(_now(1, "sticky_fingers"), "nobody close enough", "too far")
	place(2, Vector3(0, 0, 43))
	equal(_now(1, "sticky_fingers"), "", "lifted")
	near(p(1).carried, 4.0, 0.001, "thief")
	near(p(2).carried, 2.0, 0.001, "victim")


func test_soft_shoes_leaves_no_mark() -> void:
	_setup()
	_now(1, "soft_shoes")
	Ownership.set_owner(sim, _b, 2)
	sim.buildings[_b]["alarm"] = true
	sim.events.clear()
	_steal(_b)
	check(p(1).lock == null, "alarm still blocks")
	equal(count_events("owner_alert"), 0, "no alert")
	check(sim.now >= p(1).marked_until, "no mark")


func test_buyout_pays_the_owner() -> void:
	_setup()
	Ownership.set_owner(sim, _b, 2)
	p(1).vault = 0.0
	equal(_hold(1, "buyout", _b), "not enough cash", "poor")
	p(1).vault = 20.0
	var before: float = p(2).vault
	var price: float = Extra.price_of(sim, _b)
	equal(_hold(1, "buyout", _b), "", "bought")
	equal(Ownership.owner_of(sim, _b), 1, "mine")
	near(p(2).vault, before + price, 0.001, "seller paid")
	own(2, _street(_a))
	equal(_hold(1, "buyout", _a), "that street is complete", "protected")


func test_condemned_notice_and_alarm() -> void:
	_setup()
	Ownership.set_owner(sim, _b, 2)
	sim.buildings[_b]["alarm"] = true
	_hold(1, "condemned", _b)
	equal(Ownership.owner_of(sim, _b), 2, "alarm blocked it")
	_hold(1, "condemned", _b)
	equal(Ownership.owner_of(sim, _b), 0, "evicted")


func test_open_title_claims_any_street() -> void:
	_setup()
	equal(_hold(1, "open_title", _b), "", "claiming")
	equal(Ownership.owner_of(sim, _b), 1, "mine")


func test_quick_sale_turns_a_building_into_cash() -> void:
	_setup()
	Ownership.set_owner(sim, _a, 1)
	p(1).carried = 0.0
	var value: float = Ownership.deed_value(sim, _a)
	equal(_hold(1, "quick_sale", _a), "", "selling")
	equal(Ownership.owner_of(sim, _a), 0, "gone")
	near(p(1).carried, value * 1.5, 0.001, "cash")


func test_clean_slate_swaps_the_hand() -> void:
	_setup()
	var old: int = give(1, "alarm")
	give(1, "crowbar")
	equal(_now(1, "clean_slate"), "", "swapped")
	equal(p(1).hand.size(), 2, "as many as before")
	check(p(1).card(old).is_empty(), "old ones gone")


func test_early_rent_and_block_party() -> void:
	_setup()
	equal(_now(1, "early_rent"), "you have no building", "kept")
	own(1, _street(_a))
	place(1, door(_a))
	var base: float = Economy.income_of(sim, 1)
	p(1).carried = 0.0
	equal(_now(1, "early_rent"), "", "paid")
	near(p(1).carried, base * 2.0, 0.001, "two paydays")
	equal(_now(1, "block_party"), "", "party")
	near(Economy.income_of(sim, 1), base * 3.0, 0.001, "triple")
	p(2).carried = 8.0
	place(2, door(_a))
	run(0.2)
	near(p(2).carried, 8.0, 0.001, "no toll during the party")


func test_courier_banks_from_anywhere_for_a_fee() -> void:
	_setup()
	p(1).carried = 10.0
	var before: float = p(1).vault
	equal(_now(1, "courier"), "", "sent")
	near(p(1).vault, before + 7.0, 0.001, "less the fee")
	near(p(1).carried, 0.0, 0.001, "gone")


func test_mail_redirect_takes_one_payout() -> void:
	_setup()
	Ownership.set_owner(sim, _b, 2)
	equal(_now(1, "mail_redirect", {"rival": 1}), "pick a rival", "not yourself")
	equal(_now(1, "mail_redirect", {"rival": 2}), "", "redirected")
	var mine: float = p(1).vault
	var theirs: float = p(2).vault
	sim.next_income_at = sim.now
	run(0.1)
	check(p(1).vault > mine, "to me")
	near(p(2).vault, theirs, 0.001, "not to them")
	equal(p(2).redirect_to, 0, "once")


func test_cab_home_rides_to_the_vault() -> void:
	_setup()
	equal(_now(1, "cab_home"), "", "hailed")
	run(12.0)
	check(sim.in_own_vault(p(1)), "home")


func test_tow_line_drags_a_rival() -> void:
	_setup()
	place(1, Vector3(-4, 0, 10))
	place(2, Vector3(-4, 0, 35))
	equal(_now(1, "tow_line", {"rival": 2}), "out of range", "too far")
	place(2, Vector3(4, 0, 10))
	equal(_now(1, "tow_line", {"rival": 2}), "", "hooked")
	run(1.5)
	check(CityLayout.flat_distance(p(2).pos, p(1).pos) < 2.0, "beside me")


func test_marbles_trip_even_their_owner() -> void:
	_setup()
	place(1, Vector3(0, 0, 45))
	equal(_now(1, "marbles"), "", "spilt")
	run(0.2)
	check(not p(1).is_down(sim.now), "time to step off")
	run(Extra.n("marbles.arm_s"))
	check(p(1).is_down(sim.now), "tripped")
	check(sim.traps.is_empty(), "used up")


func test_cash_magnet_pulls_loose_cash() -> void:
	_setup()
	equal(_now(1, "cash_magnet"), "no loose cash near", "kept")
	place(1, Vector3(0, 0, 45))
	Pickups.spill(sim, Vector3(8, 0, 45), 5.0)
	p(1).carried = 0.0
	equal(_now(1, "cash_magnet"), "", "pulled")
	near(p(1).carried, 5.0, 0.001, "mine")


func test_bad_arguments_never_crash() -> void:
	_setup()
	for id: String in CardDB.optional_ids():
		p(1).hand.clear()
		var uid: int = give(1, id)
		use(1, uid, {"target": "nowhere:9", "rival": 999, "point": "x", "dir": 3})
		p(1).hand.clear()
		use(1, give(1, id), {"rival": "bob", "target": 5})
		CardActions.cancel(sim, p(1))
		p(1).ride = {}
	check(sim.players.has(1), "still running")


func test_optional_cards_follow_the_host_list() -> void:
	begin(2)
	var roster: Dictionary = {1: {"name": "A", "pocket": "tow_line"}, 2: {"name": "B"}}
	sim.start(roster, 7, {"cards": []})
	check(sim.optional_cards.is_empty(), "none")
	check(not Deck.weights(sim, p(1)).has("tow_line"), "not drawn")
	check(not p(1).hand.any(func(card: Dictionary) -> bool: return card["id"] == "tow_line"), "pocket swapped")
	sim.start(roster, 7, {"cards": ["tow_line", "crowbar", "nonsense"]})
	equal(sim.optional_cards, ["tow_line"], "only optional cards count")
	check(Deck.weights(sim, p(1)).has("tow_line"), "drawn")
	sim.start(roster, 7)
	equal(sim.optional_cards.size(), (Rules.value(&"deck.optional_default") as Array).size(), "default set")


func test_every_card_has_text_picture_and_icon() -> void:
	var picto: GDScript = load("res://scripts/ui/picto.gd")
	var art: GDScript = load("res://scripts/art/card_icons.gd")
	for id: String in CardDB.card_ids():
		check(picto.get("CARDS").has(id), "picto " + id)
		check(art.get("ICONS").has(id), "icon " + id)
		art.call("icon", id)
		for part: String in ["NAME", "DESC", "SHORT"]:
			var key: String = "CARD_%s_%s" % [id.to_upper(), part]
			check(TranslationServer.translate(key) != StringName(key), "text " + key)
