# Every card in the game used by player 1, with the event heard on every machine.
extends "res://tests/net/scenario.gd"

var _step: int = -1
var _used: int = -1
var _cards: Array = Cards.ids()


func duration() -> float:
	return 8.0 + 3.0 * _cards.size()


func tick(time: float) -> void:
	if not playing():
		return
	var step: int = int((time - 4.0) / 3.0)
	var part: float = fposmod(time - 4.0, 3.0)
	if time < 4.0 or step >= _cards.size():
		return
	if role == "host" and step != _step:
		_step = step
		var player: SimPlayer = sim.players[peer_of(1)]
		if sim.houses.values().filter(func(house: Dictionary) -> bool: return house.get("slot", -1) == slot_of(0)).size() < 2:
			build(0, "pizza", 1, 2)
		place(1, view.layout.on_street(slot_of(0), view.layout.gate_r + 3.0, 0.0))
		if _cards[step] == "deal_breaker":
			var target: Dictionary = {}
			for house: Dictionary in sim.houses.values():
				if house.get("slot", -1) == slot_of(0) and house["at"] == Houses.LOT:
					target = house
			place(1, target["pos"] + Basis(Vector3.UP, target["yaw"]) * Vector3.BACK * 2.4)
			sim.shutters.clear()
		elif player.carrying != 0:
			Houses.drop(sim, player)
		player.card = _cards[step]
	if index == 1 and part > 1.4 and _used != step and not str(session.mine.get("card", "")).is_empty():
		_used = step
		var house: int = 0
		for id: int in session.state["houses"]:
			var info: Dictionary = session.state["houses"][id]
			if info.get("slot", -1) == slot_of(0) and info["at"] == Houses.LOT \
					and TownLayout.flat_distance(info["pos"], view.player.global_position) < 3.5:
				house = id
		session.request("card", {"dir": view.layout.streets[slot_of(0)]["out"], "house": house})


func verdict() -> String:
	var missing: Array = _cards.filter(func(card: String) -> bool: return not heard.has("card_" + card))
	return "" if missing.is_empty() else "never used: %s" % ", ".join(missing)
