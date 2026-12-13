# Rules loading, getters and the save format.
extends TestCase


func test_spec_numbers_load() -> void:
	var rules: Node = tree.root.get_node("Rules")
	near(rules.f(&"move.run_mps"), 6.0, 0.001, "run speed")
	near(rules.f(&"tackle.knockdown_s"), 1.5, 0.001, "knockdown")
	equal(rules.i(&"hand.limit"), 7, "hand limit")
	equal(rules.b(&"comeback.announce_drops"), true, "announced drops on")
	equal(rules.b(&"controls.smart_play"), false, "smart play off")


func test_file_round_trips_unchanged() -> void:
	var text: String = FileAccess.get_file_as_string("res://data/rules.json").replace("\r", "")
	var again: String = RulesFile.format(RulesFile.read("res://data/rules.json"))
	var first: Dictionary = JSON.parse_string(text)
	var second: Dictionary = JSON.parse_string(again)
	equal(second, first, "saving keeps every value")
	equal(RulesFile.format(second), again, "saving twice gives the same text")


func test_deck_weights_cover_15_drawable_cards() -> void:
	var rules: Node = tree.root.get_node("Rules")
	equal((rules.value(&"deck.weights") as Dictionary).size(), 15, "Big Job is drop-only")
