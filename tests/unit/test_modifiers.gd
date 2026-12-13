# Match modifiers: partial rule overrides that are chosen, applied and put back (spec 4.13).
extends SimCase

const Icons := preload("res://scripts/art/modifier_icons.gd")


func _start(options: Dictionary, seed_value: int = 5) -> void:
	sim = MatchSim.new()
	sim.start({1: {"look": {"hat": "cap"}}, 2: {}}, seed_value, options)


func test_every_modifier_is_complete() -> void:
	var ids: Array[String] = Rules.modifier_ids()
	equal(ids.size(), 12, "about twelve")
	for id: String in ids:
		var data: Dictionary = Rules.modifier_data(id)
		equal(data.get("id"), id, id + " id matches its file")
		check(tr(data["name"]) != data["name"], id + " has a name")
		check(tr(data["desc"]) != data["desc"], id + " has a description")
		check(Icons.ICONS.has(id), id + " has an icon")
		# An override of a rule that does not exist raises an error here.
		Rules.apply_modifier(id)
		equal(Rules.modifier(), id, id + " applies")
	Rules.clear_modifier()


func test_override_is_partial_and_undone() -> void:
	var run_mps: float = Rules.f(&"move.run_mps")
	var gravity: float = Rules.f(&"move.gravity_mps2")
	Rules.apply_modifier("sugar_rush")
	near(Rules.f(&"move.run_mps"), 7.5, 0.001, "overridden")
	near(Rules.f(&"move.gravity_mps2"), gravity, 0.001, "neighbours untouched")
	Rules.clear_modifier()
	near(Rules.f(&"move.run_mps"), run_mps, 0.001, "restored")


func test_off_and_random() -> void:
	_start({"modifier": "off"})
	equal(sim.modifier, "", "off")
	_start({"modifier": "random"})
	var first: String = sim.modifier
	check(Rules.modifier_ids().has(first), "random picks one")
	_start({"modifier": "random"})
	equal(sim.modifier, first, "same seed, same pick")
	_start({})
	equal(Rules.modifier(), "", "nothing carries into the next match")


func test_published_with_look_and_city() -> void:
	_start({"modifier": "double_deeds", "city": "tabletop_town"})
	var state: Dictionary = StateBuilder.public_state(sim)
	equal(state["match"]["modifier"], "double_deeds", "id")
	equal(state["match"]["city"], "tabletop_town", "city")
	equal(state["players"][1]["look"], {"hat": "cap"}, "look")
	equal(state["players"][2]["look"], {}, "no look")
	Rules.clear_modifier()


func test_restored_when_the_match_ends() -> void:
	_start({"modifier": "double_deeds"})
	near(Rules.f(&"claim.hold_s"), 0.75, 0.001, "half")
	run(Rules.f(&"match.warmup_s") + 0.1)
	for street: String in ["mint", "gold_bar", "royalty"]:
		own(1, street)
	run(0.1)
	equal(sim.phase, MatchSim.Phase.OVER, "over")
	equal(Rules.modifier(), "", "cleared")


func test_tax_season_collects_from_everyone() -> void:
	_start({"modifier": "tax_season"})
	run(Rules.f(&"match.warmup_s") + 0.1)
	p(1).carried = 5.0
	p(2).carried = 5.0
	place(1, Vector3(-4, 0, 10))
	place(2, Vector3(4, 0, 10))
	sim.next_event_at = sim.now
	run(DT)
	near(p(1).carried, 3.0, 0.001, "first pays")
	near(p(2).carried, 3.0, 0.001, "second pays")
	near(sim.next_event_at - sim.now, 90.0, 0.1, "again later")
	Rules.clear_modifier()


func test_sticky_streets_drops_puddles() -> void:
	_start({"modifier": "sticky_streets"})
	run(Rules.f(&"match.warmup_s") + 0.1)
	sim.next_event_at = sim.now
	run(DT)
	equal(sim.traps.size(), 1, "a puddle")
	Rules.clear_modifier()
