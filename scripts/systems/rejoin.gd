# A player who comes back within the window gets a new peer id; this moves everything to it.
class_name Rejoin
extends RefCounted


static func move(sim: MatchSim, old: int, new: int) -> void:
	var player: SimPlayer = sim.players[old]
	sim.players.erase(old)
	player.id = new
	player.connected = true
	sim.players[new] = player
	for id: String in sim.buildings:
		if sim.buildings[id]["owner"] == old:
			sim.buildings[id]["owner"] = new
	for street: String in sim.streets:
		if sim.streets[street]["owner"] == old:
			sim.streets[street]["owner"] = new
	for id: String in sim.deeds:
		if sim.deeds[id]["carrier"] == old:
			sim.deeds[id]["carrier"] = new
	for store: Dictionary in [sim.traps, sim.darts, sim.drones, sim.shots]:
		for id: int in store:
			for field: String in ["owner", "target"]:
				if store[id].get(field, 0) == old:
					store[id][field] = new
	if sim.big_job.get("thief", 0) == old:
		sim.big_job["thief"] = new
	if sim.tied.has(old):
		sim.tied[sim.tied.find(old)] = new
