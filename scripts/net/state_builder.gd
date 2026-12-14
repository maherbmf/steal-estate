# Turns the host's match into what clients are allowed to see: public sections that are sent when
# they change, and one private section per player (card, ammo, fakes, the gold part of the ring).
class_name StateBuilder
extends RefCounted

const SECTIONS: Array[String] = ["match", "players", "houses", "items"]
## Sections that are lists by id: only the entries and fields that changed are sent.
const LISTS: Array[String] = ["players", "houses"]


## What turns `old` into `new`, or an empty dictionary: "full" sections, changed "fields" of list
## entries, "whole" new entries and the ids that are "gone".
static func difference(old: Dictionary, new: Dictionary) -> Dictionary:
	var found: Dictionary = {}
	for section: String in SECTIONS:
		if not old.has(section):
			_put(found, "full", section, new[section])
		elif not LISTS.has(section):
			if old[section] != new[section]:
				_put(found, "full", section, new[section])
		else:
			var before: Dictionary = old[section]
			var after: Dictionary = new[section]
			var gone: Array = before.keys().filter(func(id: int) -> bool: return not after.has(id))
			if not gone.is_empty():
				_put(found, "gone", section, gone)
			var fields: Dictionary = {}
			var whole: Dictionary = {}
			for id: int in after:
				var entry: Dictionary = after[id]
				if not before.has(id) or not entry.has_all((before[id] as Dictionary).keys()):
					whole[id] = entry
					continue
				var changed: Dictionary = {}
				for field: String in entry:
					if not before[id].has(field) or not is_same_value(before[id][field], entry[field]):
						changed[field] = entry[field]
				if not changed.is_empty():
					fields[id] = changed
			if not whole.is_empty():
				_put(found, "whole", section, whole)
			if not fields.is_empty():
				_put(found, "fields", section, fields)
	return found


static func is_same_value(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


static func _put(into: Dictionary, part: String, section: String, value: Variant) -> void:
	if not into.has(part):
		into[part] = {}
	into[part][section] = value


## Applies what difference() found to a client's copy. Never keeps a reference to the packet: on the
## host that would be the host's own state.
static func apply(state: Dictionary, found: Dictionary) -> void:
	for section: String in found.get("full", {}):
		state[section] = (found["full"][section] as Dictionary).duplicate(true)
	for section: String in found.get("gone", {}):
		for id: int in found["gone"][section]:
			(state[section] as Dictionary).erase(id)
	for section: String in found.get("whole", {}):
		for id: int in found["whole"][section]:
			state[section][id] = (found["whole"][section][id] as Dictionary).duplicate(true)
	for section: String in found.get("fields", {}):
		for id: int in found["fields"][section]:
			if (state[section] as Dictionary).has(id):
				(state[section][id] as Dictionary).merge((found["fields"][section][id] as Dictionary).duplicate(true), true)


static func public_state(sim: MatchSim) -> Dictionary:
	var players: Dictionary = {}
	for peer: int in sim.players:
		players[peer] = _player(sim.players[peer])
	var houses: Dictionary = {}
	for id: int in sim.houses:
		houses[id] = _house(sim.houses[id])
	return {
		"match": {"phase": sim.phase, "ends": sim.phase_ends, "count": sim.layout.count, "day": sim.day,
				"days": sim.days, "rent": sim.rent_factor(), "payday": sim.payday.duplicate(true),
				"results": sim.results},
		"players": players,
		"houses": houses,
		"items": {"mail": sim.mail_ready.duplicate(), "glue": sim.glue.duplicate(true),
				"smokes": sim.smokes.duplicate(true), "shutters": sim.shutters.duplicate()},
	}


static func private_state(sim: MatchSim, peer: int) -> Dictionary:
	var player: SimPlayer = sim.players[peer]
	var fakes: Array = []
	var stolen: Array = []
	for id: int in sim.houses:
		var house: Dictionary = sim.houses[id]
		if house.get("fake", false) and house.get("slot", -1) == player.slot:
			fakes.append(id)
		var robbery: Dictionary = sim.house_notes[id]["robbery"]
		if robbery.get("owner", -1) == player.slot and house["at"] != Houses.LOT:
			stolen.append(id)
	return {"card": player.card, "ammo": player.ammo, "reload": player.reload_until, "fakes": fakes,
			"stolen": stolen, "gold": [player.action["gold_from"], player.action["gold_to"]] \
			if player.action.has("gold_from") else []}


## Things that move every tick: peers, and x y z yaw for each, and the shots in the air.
static func movers(sim: MatchSim) -> Dictionary:
	var peers: PackedInt32Array = []
	var at: PackedFloat32Array = []
	for peer: int in sim.players:
		var player: SimPlayer = sim.players[peer]
		peers.append(peer)
		at.append_array([player.pos.x, player.pos.y, player.pos.z, player.yaw])
	var packet: Dictionary = {"t": sim.now, "p": peers, "a": at}
	if not sim.shots.is_empty():
		var shots: PackedVector3Array = []
		for id: int in sim.shots:
			shots.append(sim.shots[id]["pos"])
		packet["s"] = shots
	return packet


## A fake looks real to everyone but is quiet; its owner learns the rest privately.
static func _house(house: Dictionary) -> Dictionary:
	var seen: Dictionary = house.duplicate(true)
	if seen["at"] == Houses.HELD:
		# It moves with whoever carries it.
		seen.erase("pos")
	seen.erase("lifted_here")
	if seen.has("fake"):
		seen.erase("fake")
		seen["quiet"] = true
	return seen


static func _player(player: SimPlayer) -> Dictionary:
	var action: Dictionary = {}
	if not player.action.is_empty():
		action = {"house": player.action["house"], "start": player.action["start"],
				"end": player.action["end"], "rob": player.action["rob"]}
	return {"name": player.name, "character": player.character, "slot": player.slot,
			"look": player.look, "coins": player.coins, "carrying": player.carrying, "action": action,
			"has_card": not player.card.is_empty(), "down": player.down_until,
			"immune": player.immune_until, "flop": player.flop_until, "stuck": player.stuck_until,
			"skates": player.skates_until, "nope": player.nope_until, "ready": player.tackle_ready_at,
			"lunge": player.lunge.duplicate(), "ride": player.ride.duplicate(),
			"wobble": ceili(player.wobble), "connected": player.connected}
