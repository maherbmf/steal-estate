# A player who comes back within the window gets a new peer id; this moves everything to it.
class_name Rejoin
extends RefCounted


static func move(sim: MatchSim, old: int, new: int) -> void:
	var player: SimPlayer = sim.players[old]
	sim.players.erase(old)
	player.id = new
	player.connected = true
	sim.players[new] = player
	for id: int in sim.houses:
		var house: Dictionary = sim.houses[id]
		if house.get("by", 0) == old:
			house["by"] = new
		if house.has("flight") and house["flight"]["by"] == old:
			house["flight"]["by"] = new
		var robbery: Dictionary = sim.house_notes[id]["robbery"]
		if robbery.get("thief", 0) == old:
			robbery["thief"] = new
	for store: Dictionary in [sim.glue, sim.shots]:
		for id: int in store:
			if store[id].get("owner", 0) == old:
				store[id]["owner"] = new
	for other: int in sim.players:
		var victims: Dictionary = sim.players[other].victims
		if victims.has(old):
			victims[new] = victims[old]
			victims.erase(old)
