# Everybody plays and also sends random and broken requests. Nothing may crash or drift apart.
extends "res://tests/net/scenario.gd"

const KINDS: Array[String] = ["grab", "release", "put", "throw", "tackle", "fire", "reload", "mail", "card", "nonsense"]


func rules() -> Dictionary:
	return {"match.ready_s": 2, "match.day_s": 40, "match.tower_at_s": 10, "cards.mailbox_refill_s": 3}


func duration() -> float:
	return 100.0


func tick(_time: float) -> void:
	if not playing():
		pilot.stop()
		return
	pilot.play(index % 2 == 1)
	if role == "host" and randf() < 0.01:
		var player: SimPlayer = sim.players.values().pick_random()
		player.card = Cards.ids().pick_random()
	if randf() < 0.12:
		session.request(KINDS.pick_random(), _junk())


func _junk() -> Dictionary:
	var houses: Array = session.state["houses"].keys()
	var any: Array = [0, -5, 99999999, NAN, INF, "x", null, Vector3.INF, [], {}, houses.pick_random()]
	var args: Dictionary = {}
	for key: String in ["house", "held", "swap", "dir", "view_age", "box", "aim"]:
		if randf() < 0.6:
			args[key] = any.pick_random() if randf() < 0.5 else Vector3(randfn(0, 1), 0, randfn(0, 1))
	if randf() < 0.6:
		args["house"] = houses.pick_random()
		args["box"] = randi() % 4
	return args


func verdict() -> String:
	return "" if int(heard.get("settled", 0)) > 2 else "hardly anything happened: %s" % heard
