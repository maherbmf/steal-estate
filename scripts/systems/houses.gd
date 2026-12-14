# Houses: where each one is, picking up, uprooting, carrying, throwing, dropping and putting down.
# Host only, except the static helpers marked "both", which clients use on their copy.
class_name Houses
extends RefCounted

const KINDS: Array[String] = ["donut", "pizza", "fish", "cactus"]
## Where a house is.
const LOT: String = "lot"
const HELD: String = "held"
const GROUND: String = "ground"
const FLYING: String = "flying"
const WATER: String = "water"
## Hanging from the clock tower, about to land.
const FALLING: String = "falling"


static func add(sim: MatchSim, kind: String, floors: int, at: Vector3) -> int:
	var id: int = sim.new_id()
	sim.houses[id] = {"kind": kind, "floors": floors, "at": GROUND, "pos": at, "yaw": sim.rng.randf() * TAU}
	sim.house_notes[id] = {"moved_in": {}, "robbery": {}}
	return id


## A random kind, with every kind coming round before one repeats.
static func next_kind(sim: MatchSim) -> String:
	if sim.kind_bag.is_empty():
		var kinds: int = Rules.i(&"houses.kinds_two_players") if sim.players.size() <= 2 else Rules.i(&"houses.kinds")
		for index: int in kinds:
			sim.kind_bag.append(KINDS[index])
		for index: int in range(sim.kind_bag.size() - 1, 0, -1):
			var other: int = sim.rng.randi() % (index + 1)
			var swap: String = sim.kind_bag[index]
			sim.kind_bag[index] = sim.kind_bag[other]
			sim.kind_bag[other] = swap
	return sim.kind_bag.pop_back()


## Houses on one street as [id, house] in lot order. Both.
static func on_street(houses: Dictionary, slot: int) -> Array:
	var found: Array = []
	for id: int in houses:
		if houses[id]["at"] == LOT and houses[id]["slot"] == slot:
			found.append([id, houses[id]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1]["lot"] < b[1]["lot"])
	return found


## Ids that count double: the tallest full threes of each kind. Both.
static func in_sets(street: Array) -> Dictionary:
	var golden: Dictionary = {}
	var size: int = Rules.i(&"houses.set_size")
	for kind: String in KINDS:
		var same: Array = street.filter(func(entry: Array) -> bool:
			return entry[1]["kind"] == kind and not entry[1].get("fake", false))
		same.sort_custom(func(a: Array, b: Array) -> bool:
			return a[1]["floors"] > b[1]["floors"] if a[1]["floors"] != b[1]["floors"] else a[0] < b[0])
		for index: int in floori(same.size() / float(size)) * size:
			golden[same[index][0]] = true
	return golden


## Coins a street pays at rent x1. Both.
static func rent(street: Array) -> int:
	var golden: Dictionary = in_sets(street)
	var total: int = 0
	for entry: Array in street:
		if not entry[1].get("fake", false):
			total += int(entry[1]["floors"]) * (Rules.i(&"houses.set_factor") if golden.has(entry[0]) else 1)
	return total


static func free_lot(sim: MatchSim, slot: int, near: Vector3) -> int:
	var taken: Dictionary = {}
	for entry: Array in on_street(sim.houses, slot):
		taken[entry[1]["lot"]] = true
	var best: int = -1
	var close: float = INF
	for index: int in Rules.i(&"houses.lots"):
		var distance: float = TownLayout.flat_distance(near, sim.layout.lot(slot, index)["pos"])
		if not taken.has(index) and distance < close:
			close = distance
			best = index
	return best


static func speed(floors: int) -> float:
	return float((Rules.value(&"houses.speed") as Array)[clampi(floors, 1, 3) - 1])


## Holding E at a house: a loose one is picked up at once, one on a street is uprooted.
static func grab(sim: MatchSim, player: SimPlayer, id: int) -> String:
	if not sim.houses.has(id) or not player.can_act(sim.now) or sim.now < player.stuck_until:
		return "ignored"
	if player.carrying != 0 or not player.action.is_empty():
		return "ignored"
	var house: Dictionary = sim.houses[id]
	if not house["at"] in [LOT, GROUND, WATER]:
		return "ignored"
	var at: Vector3 = water_point(house, sim.now) if house["at"] == WATER else house["pos"]
	if TownLayout.flat_distance(player.pos, at) > Rules.f(&"houses.reach_m") + 1.2:
		return "ignored"
	var seconds: float = Rules.f(&"houses.grab_s")
	var robbing: bool = false
	if house["at"] == LOT:
		if house["slot"] == player.slot:
			seconds = Rules.f(&"houses.own_grab_s")
		else:
			if sim.now < sim.shutters.get(house["slot"], 0.0):
				return "TOAST_SHUTTERS"
			robbing = true
			seconds = float((Rules.value(&"houses.uproot_s") as Array)[int(house["floors"]) - 1])
	player.action = {"house": id, "start": sim.now, "end": sim.now + seconds, "rob": robbing}
	if robbing:
		var early: float = Rules.f(&"houses.gold_early_s") \
				+ sim.rng.randf_range(-1.0, 1.0) * Rules.f(&"houses.gold_jitter_s")
		player.action["gold_from"] = seconds - early
		player.action["gold_to"] = seconds - early + Rules.f(&"houses.gold_width_s")
		var owner: SimPlayer = sim.on_slot(house["slot"])
		sim.house_notes[id]["robbery"] = {"thief": player.id, "owner": house["slot"], "start": sim.now}
		sim.log.count("robberies", "started")
		sim.emit(&"uproot_start", {"player": player.id, "owner": owner.id if owner != null else 0,
				"house": id, "kind": house["kind"], "pos": player.pos})
	return ""


## Letting go of E. `held` is how long the button was down on the thief's own machine.
static func release(sim: MatchSim, player: SimPlayer, held: float) -> String:
	var action: Dictionary = player.action
	if action.is_empty():
		return ""
	var real: float = sim.now - float(action["start"])
	var slack: float = Rules.f(&"houses.gold_slack_s")
	if action["rob"] and is_finite(held) and absf(held - real) < 0.5 \
			and held >= float(action["gold_from"]) - slack and held <= float(action["gold_to"]) + slack:
		player.stats["gold"] += 1
		sim.log.count("robberies", "golden")
		lift(sim, player, int(action["house"]), {"rob": true, "golden": true})
		return ""
	cancel(sim, player)
	return ""


static func cancel(sim: MatchSim, player: SimPlayer) -> void:
	if player.action.is_empty():
		return
	if player.action["rob"]:
		sim.emit(&"uproot_stop", {"player": player.id, "house": player.action["house"], "pos": player.pos})
		sim.log.count("robberies", "given_up")
		var id: int = player.action["house"]
		if sim.house_notes.has(id):
			sim.house_notes[id]["robbery"] = {}
	player.action = {}


static func tick_player(sim: MatchSim, player: SimPlayer) -> void:
	if not player.action.is_empty():
		var id: int = player.action["house"]
		var house: Dictionary = sim.houses.get(id, {})
		if house.is_empty() or not house["at"] in [LOT, GROUND, WATER]:
			player.action = {}
			return
		var at: Vector3 = water_point(house, sim.now) if house["at"] == WATER else house["pos"]
		if TownLayout.flat_distance(player.pos, at) > Rules.f(&"houses.reach_m") + 1.6:
			cancel(sim, player)
		elif sim.now >= float(player.action["end"]):
			lift(sim, player, id, player.action)
	if player.carrying == 0 or player.is_down(sim.now):
		return
	var house: Dictionary = sim.houses[player.carrying]
	house["pos"] = TownLayout.flat(player.pos)
	if sim.layout.in_water(player.pos) and player.pos.y < -0.5:
		player.stats["splashes"] += 1
		_to_water(sim, player.carrying, player.pos)
		player.carrying = 0
		return
	# Bringing it home: it snaps onto the nearest free lot by itself.
	if not house.get("lifted_here", false):
		var lot: int = free_lot(sim, player.slot, player.pos)
		if lot >= 0 and TownLayout.flat_distance(player.pos, sim.layout.lot(player.slot, lot)["pos"]) \
				<= Rules.f(&"houses.snap_m"):
			settle(sim, player, lot)
	elif sim.layout.street_at(player.pos) != player.slot:
		house.erase("lifted_here")


## The house comes out of the ground. how: {rob, golden, silent}.
static func lift(sim: MatchSim, player: SimPlayer, id: int, how: Dictionary) -> void:
	var house: Dictionary = sim.houses[id]
	var robbed: bool = how.get("rob", false)
	player.action = {}
	if house.get("fake", false) and house["slot"] != player.slot:
		# A fake blows up in the thief's face.
		var at: Vector3 = house["pos"]
		sim.remove_house(id)
		sim.emit(&"fake_burst", {"player": player.id, "pos": at})
		sim.log.count("robberies", "fake")
		Tackle.knock_down(sim, player, null, true)
		return
	var from: String = house["at"]
	var was_mine: bool = from == LOT and house["slot"] == player.slot
	if from == LOT:
		sim.check_sets(house["slot"], id)
	if robbed:
		var owner: SimPlayer = sim.on_slot(house["slot"])
		if owner != null:
			owner.stats["robbed"] += 1
			player.victims[owner.id] = int(player.victims.get(owner.id, 0)) + 1
		player.stolen_kinds[house["kind"]] = int(player.stolen_kinds.get(house["kind"], 0)) + 1
		sim.emit(&"uprooted", {"player": player.id, "owner": owner.id if owner != null else 0, "house": id,
				"kind": house["kind"], "floors": house["floors"], "golden": how.get("golden", false),
				"silent": how.get("silent", false), "pos": house["pos"]})
		house["quiet"] = how.get("silent", false)
	else:
		sim.emit(&"picked_up", {"player": player.id, "house": id, "pos": player.pos})
	hold(sim, player, id)
	if was_mine:
		house["lifted_here"] = true


static func hold(sim: MatchSim, player: SimPlayer, id: int) -> void:
	var house: Dictionary = sim.houses[id]
	for key: String in ["slot", "lot", "lifted_here", "turn", "since", "flight"]:
		house.erase(key)
	house["at"] = HELD
	house["by"] = player.id
	house["pos"] = TownLayout.flat(player.pos)
	player.carrying = id
	player.action = {}


## Puts the carried house on a lot of the carrier's own street.
static func settle(sim: MatchSim, player: SimPlayer, lot: int) -> void:
	var id: int = player.carrying
	var house: Dictionary = sim.houses[id]
	player.carrying = 0
	for key: String in ["by", "lifted_here", "quiet"]:
		house.erase(key)
	var place: Dictionary = sim.layout.lot(player.slot, lot)
	house["at"] = LOT
	house["slot"] = player.slot
	house["lot"] = lot
	house["pos"] = place["pos"]
	house["yaw"] = place["yaw"]
	var notes: Dictionary = sim.house_notes[id]
	var robbery: Dictionary = notes["robbery"]
	notes["robbery"] = {}
	var stolen: bool = false
	if not robbery.is_empty():
		if robbery["owner"] == player.slot:
			player.stats["saved"] += 1
			sim.log.count("robberies", "saved")
		else:
			stolen = true
			player.stats["stolen"] += 1
			sim.log.count("robberies", "home" if robbery["thief"] == player.id else "third")
	var first: bool = not notes["moved_in"].has(player.slot)
	var coins: int = 0
	# The practice street before a match pays nothing.
	if first and sim.phase == MatchSim.Phase.DAY:
		notes["moved_in"][player.slot] = true
		coins = Rules.i(&"houses.move_in_coin")
		player.coins += coins
		player.stats["brought"] += 1
		sim.log.first_home(sim.now - sim.started_at)
	sim.emit(&"settled", {"player": player.id, "house": id, "kind": house["kind"], "floors": house["floors"],
			"coins": coins, "stolen": stolen, "pos": house["pos"]})
	sim.check_sets(player.slot)


## E while carrying: on your own street a full one swaps, a free lot takes it; anywhere else it is
## simply put down.
static func put_down(sim: MatchSim, player: SimPlayer, swap_with: int) -> String:
	if player.carrying == 0 or not player.can_act(sim.now):
		return "ignored"
	if sim.layout.street_at(player.pos) == player.slot:
		var lot: int = free_lot(sim, player.slot, player.pos)
		if lot >= 0:
			if TownLayout.flat_distance(player.pos, sim.layout.lot(player.slot, lot)["pos"]) <= 7.5:
				settle(sim, player, lot)
				return ""
		elif sim.houses.has(swap_with) and sim.houses[swap_with]["at"] == LOT \
				and sim.houses[swap_with]["slot"] == player.slot \
				and TownLayout.flat_distance(player.pos, sim.houses[swap_with]["pos"]) <= 5.0:
			lot = sim.houses[swap_with]["lot"]
			send_to_square(sim, swap_with)
			settle(sim, player, lot)
			return ""
		else:
			return "TOAST_FULL"
	var ahead: Vector3 = Basis(Vector3.UP, player.yaw) * Vector3.FORWARD
	var id: int = player.carrying
	player.carrying = 0
	lay(sim, id, sim.layout.slide_to(player.pos, player.pos + ahead * 1.7))
	sim.emit(&"put_down", {"player": player.id, "pos": sim.houses[id]["pos"]})
	return ""


## A house hops away to a free spot in the Square.
static func send_to_square(sim: MatchSim, id: int) -> void:
	var house: Dictionary = sim.houses[id]
	var from: Vector3 = house["pos"]
	if house.get("fake", false):
		sim.remove_house(id)
		return
	var slot: int = house.get("slot", -1)
	for key: String in ["slot", "lot", "by", "turn", "since", "flight", "lifted_here"]:
		house.erase(key)
	sim.house_notes[id]["robbery"] = {}
	house["at"] = GROUND
	house["pos"] = sim.square_spot()
	if slot >= 0:
		sim.check_sets(slot)
	sim.emit(&"hopped", {"house": id, "from": from, "to": house["pos"], "pos": from})


static func lay(sim: MatchSim, id: int, at: Vector3) -> void:
	if sim.layout.in_water(at):
		_to_water(sim, id, at)
		return
	var house: Dictionary = sim.houses[id]
	for key: String in ["by", "flight", "slot", "lot", "lifted_here", "turn", "since", "quiet", "lands"]:
		house.erase(key)
	house["at"] = GROUND
	house["pos"] = TownLayout.flat(at)
	house["yaw"] = sim.rng.randf() * TAU


static func drop(sim: MatchSim, player: SimPlayer) -> void:
	if player.carrying == 0:
		return
	var id: int = player.carrying
	player.carrying = 0
	var aside: Vector3 = Basis(Vector3.UP, player.yaw + 0.9) * Vector3.FORWARD * 1.5
	lay(sim, id, sim.layout.slide_to(player.pos, player.pos + aside))
	sim.emit(&"house_dropped", {"player": player.id, "house": id, "pos": sim.houses[id]["pos"]})


static func throw(sim: MatchSim, player: SimPlayer, direction: Vector3) -> String:
	if player.carrying == 0 or not player.can_act(sim.now):
		return "ignored"
	var flat: Vector3 = TownLayout.flat(direction)
	if not flat.is_finite() or flat.length() < 0.1:
		return "ignored"
	var id: int = player.carrying
	var house: Dictionary = sim.houses[id]
	var reach: float = float((Rules.value(&"houses.throw_m") as Array)[int(house["floors"]) - 1])
	var to: Vector3 = sim.layout.slide_to(player.pos, player.pos + flat.normalized() * reach)
	player.carrying = 0
	for key: String in ["by", "lifted_here"]:
		house.erase(key)
	var from: Vector3 = TownLayout.flat(player.pos)
	var seconds: float = maxf(from.distance_to(to) / Rules.f(&"houses.throw_mps"), 0.25)
	house["at"] = FLYING
	house["pos"] = to
	house["flight"] = {"from": from, "start": sim.now, "end": sim.now + seconds, "by": player.id,
			"gold": false}
	sim.log.count("throws", "thrown")
	sim.emit(&"thrown", {"player": player.id, "house": id, "pos": player.pos})
	return ""


static func tick(sim: MatchSim) -> void:
	for id: int in sim.houses.keys():
		if not sim.houses.has(id):
			continue
		var house: Dictionary = sim.houses[id]
		match house["at"]:
			FLYING:
				_fly(sim, id, house)
			FALLING:
				if sim.now >= float(house["lands"]):
					house.erase("lands")
					house["at"] = GROUND
					sim.emit(&"tower_landed", {"house": id, "pos": house["pos"]})
					for peer: int in sim.players:
						var player: SimPlayer = sim.players[peer]
						if TownLayout.flat_distance(player.pos, house["pos"]) < 1.7:
							Tackle.knock_down(sim, player, null)


static func _fly(sim: MatchSim, id: int, house: Dictionary) -> void:
	var flight: Dictionary = house["flight"]
	var here: Vector3 = flight_point(house, sim.now)
	for peer: int in sim.players:
		var target: SimPlayer = sim.players[peer]
		if peer == flight["by"] or not Tackle.can_fall(sim, target):
			continue
		if TownLayout.flat_distance(target.pos, here) <= Rules.f(&"houses.throw_hit_m") and target.pos.y < 2.5:
			if Cards.bounce(sim, target, sim.players.get(flight["by"])):
				continue
			var thrower: SimPlayer = sim.players.get(flight["by"])
			if thrower != null:
				thrower.stats["throws_hit"] += 1
			sim.log.count("throws", "hit")
			Tackle.knock_down(sim, target, thrower)
	if sim.now >= float(flight["end"]):
		var at: Vector3 = house["pos"]
		lay(sim, id, at)
		sim.emit(&"house_landed", {"house": id, "pos": at})


## Where a thrown house is. Both.
static func flight_point(house: Dictionary, now: float) -> Vector3:
	var flight: Dictionary = house["flight"]
	var length: float = maxf(float(flight["end"]) - float(flight["start"]), 0.01)
	var part: float = clampf((now - float(flight["start"])) / length, 0.0, 1.0)
	var at: Vector3 = (flight["from"] as Vector3).lerp(house["pos"], part)
	at.y = lerpf(1.9, 0.0, part) + sin(part * PI) * 1.1
	return at


static func _to_water(sim: MatchSim, id: int, at: Vector3) -> void:
	var house: Dictionary = sim.houses[id]
	for key: String in ["by", "flight", "slot", "lot", "lifted_here"]:
		house.erase(key)
	house["at"] = WATER
	house["turn"] = atan2(at.z, at.x)
	house["since"] = sim.now
	house["pos"] = water_point(house, sim.now)
	sim.log.count("houses", "in_water")
	sim.emit(&"house_splash", {"house": id, "pos": house["pos"]})


## A floating house drifts round the moat. Both.
static func water_point(house: Dictionary, now: float) -> Vector3:
	var angle: float = float(house["turn"]) + (now - float(house["since"])) * Rules.f(&"houses.float_rad_per_s")
	var radius: float = (TownLayout.SQUARE_R + TownLayout.MOAT_R) * 0.5
	return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
