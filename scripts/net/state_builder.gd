# Turns the host's match into what clients are allowed to see: public sections that are sent
# when they change, and one private section per player (hand, own alarms, open safe).
class_name StateBuilder
extends RefCounted

const SECTIONS: Array[String] = ["match", "players", "board", "items"]


static func public_state(sim: MatchSim) -> Dictionary:
	var players: Dictionary = {}
	for peer: int in sim.players:
		players[peer] = _player(sim, sim.players[peer])
	var owners: Dictionary = {}
	for id: String in sim.buildings:
		owners[id] = sim.buildings[id]["owner"]
	var deeds: Dictionary = {}
	for id: String in sim.deeds:
		var deed: Dictionary = sim.deeds[id]
		deeds[id] = {"carrier": deed["carrier"], "floating": deed["floating"],
				"pos": Vector3.ZERO if deed["carrier"] != 0 else _coarse(deed["pos"])}
	var cash: Dictionary = {}
	for id: int in sim.cash:
		cash[id] = {"pos": _coarse(sim.cash[id]["pos"]), "amount": sim.cash[id]["amount"],
				"floating": sim.cash[id]["floating"]}
	var traps: Dictionary = {}
	for id: int in sim.traps:
		traps[id] = {"pos": sim.traps[id]["pos"], "owner": sim.traps[id]["owner"],
				"kind": sim.traps[id].get("kind", "glue")}
	var smokes: Dictionary = {}
	for id: int in sim.smokes:
		smokes[id] = {"pos": sim.smokes[id]["pos"]}
	return {
		"match": {"phase": sim.phase, "ends": sim.phase_ends, "count": sim.layout.player_count,
				"results": sim.results, "modifier": sim.modifier, "city": sim.layout.city_id},
		"players": players,
		"board": {"owners": owners, "streets": sim.streets.duplicate(true), "deeds": deeds,
				"crate": sim.crate.duplicate(), "job": sim.big_job.duplicate(true)},
		"items": {"cash": cash, "traps": traps, "smokes": smokes, "dummy": sim.dummy.duplicate()},
	}


static func private_state(sim: MatchSim, peer: int) -> Dictionary:
	var player: SimPlayer = sim.players[peer]
	var alarms: Array[String] = []
	var fits: Dictionary = {}
	for id: String in sim.buildings:
		if sim.buildings[id]["owner"] != peer:
			continue
		if sim.buildings[id]["alarm"]:
			alarms.append(id)
		elif not str(sim.buildings[id].get("fit", "")).is_empty():
			fits[id] = sim.buildings[id]["fit"]
	var safe: Dictionary = {}
	if player.lock != null:
		safe = player.lock.view()
		safe["start"] = player.crack["start"]
		safe["building"] = player.crack["building"]
	return {"hand": player.hand.duplicate(true), "alarms": alarms, "fits": fits, "safe": safe,
			"grapple": player.grapple_left, "pocket": player.pocket,
			"offer": player.offer.duplicate(true), "next_draw": player.next_draw_at,
			"ammo": player.ammo, "reload": player.reload_until}


## Things that move every tick, sent with the movement packets.
static func movers(sim: MatchSim) -> Dictionary:
	var darts: Array = []
	for id: int in sim.darts:
		darts.append(sim.darts[id]["pos"])
	var drones: Array = []
	for id: int in sim.drones:
		drones.append(sim.drones[id]["pos"])
	var shots: Array = []
	for id: int in sim.shots:
		shots.append(sim.shots[id]["pos"])
	return {"darts": darts, "drones": drones, "shots": shots}


static func _coarse(at: Vector3) -> Vector3:
	return at.snapped(Vector3(0.5, 0.5, 0.5))


static func _player(sim: MatchSim, player: SimPlayer) -> Dictionary:
	return {"name": player.name, "character": player.character, "vault_at": player.vault_index,
			"look": player.look.duplicate(true),
			"carried": player.carried, "vault": player.vault, "cards": player.hand.size(),
			"down": player.knocked_until, "root": player.rooted_until,
			"recover": player.recovery_until, "ready": player.tackle_ready_at,
			"debt": player.debt_until, "marked": player.marked_until,
			"lunge": player.lunge.duplicate(), "ride": player.ride.duplicate(),
			"action": player.action.duplicate(), "cracking": player.lock != null,
			"deed": Heists.carried_by(sim, player.id), "hike": player.rent_hike,
			"connected": player.connected,
			"hp": ceili(player.health), "dead": player.dead_until, "shield": player.protected_until,
			"kills": player.stats["kills"], "deaths": player.stats["deaths"]}
