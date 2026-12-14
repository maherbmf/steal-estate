# Computer test players: they let one person try the game alone, and play the balance runs. A testing
# tool only: started with --test-players=N, never offered in the menus (the game has no bots).
# Host only. They see what a person could see and act through the same requests.
class_name TestPlayers
extends RefCounted

const FIRST_ID: int = 900001
const NAMES: Array[String] = ["Test Mona", "Test Bilal", "Test Cleo", "Test Dodo", "Test Edda", "Test Faye"]
const CHARACTERS: Array[String] = ["vaultie", "sackett", "ching", "oinkers", "vaultie", "ching"]
const LOOK_S: float = 0.25
const BODY: float = 0.45

## Peer id -> {goal, house, who, path, next, repath, fire, stuck, skill}.
var minds: Dictionary = {}
var count: int = 0
var _paths: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func is_one(peer: int) -> bool:
	return peer >= FIRST_ID and peer < FIRST_ID + 10


static func create(how_many: int, seed_value: int = 0) -> TestPlayers:
	var group: TestPlayers = TestPlayers.new()
	group.count = clampi(how_many, 0, NAMES.size())
	group._rng.seed = seed_value if seed_value != 0 else int(randi())
	return group


func roster() -> Dictionary:
	var found: Dictionary = {}
	for index: int in count:
		found[FIRST_ID + index] = {"name": NAMES[index], "token": "", "character": CHARACTERS[index], "look": {}}
	return found


func think(sim: MatchSim, delta: float) -> void:
	if sim.phase != MatchSim.Phase.DAY:
		minds.clear()
		return
	for peer: int in sim.players:
		if is_one(peer):
			_think(sim, sim.players[peer], delta)


func _think(sim: MatchSim, me: SimPlayer, delta: float) -> void:
	if not minds.has(me.id):
		minds[me.id] = {"goal": "", "house": 0, "who": 0, "next": _rng.randf() * 0.6, "path": PackedVector3Array(),
				"skill": _rng.randf_range(0.5, 0.95), "repath": 0.0, "fire": 0.0, "stuck": 0.0,
				"avoid": {}}
	var mind: Dictionary = minds[me.id]
	for key: String in ["next", "repath", "fire"]:
		mind[key] -= delta
	if not me.lunge.is_empty():
		_step(sim, me, me.lunge["dir"], Rules.f(&"tackle.lunge_m") / Rules.f(&"tackle.lunge_s"), delta, 0)
		return
	if not me.can_act(sim.now) or sim.now < me.stuck_until:
		return
	if mind["next"] <= 0.0:
		mind["next"] = LOOK_S * _rng.randf_range(0.7, 1.5)
		_decide(sim, me, mind)
	_act(sim, me, mind, delta)


# --- choosing ---

func _decide(sim: MatchSim, me: SimPlayer, mind: Dictionary) -> void:
	var before: Array = [mind["goal"], mind["house"]]
	if me.carrying != 0:
		mind["goal"] = "home"
		mind["house"] = 0
	elif not me.action.is_empty():
		# Give up when somebody is about to land on us, unless it is nearly out.
		if me.action["rob"] and float(me.action["end"]) - sim.now > 0.9 and _danger(sim, me) < 3.5 \
				and _rng.randf() < 0.35:
			# Spotted: try elsewhere for a while.
			mind["avoid"][int(me.action["house"])] = sim.now + _rng.randf_range(8.0, 16.0)
			sim.request(me.id, "release", {"held": 0.0})
		return
	else:
		_choose_goal(sim, me, mind)
	if before != [mind["goal"], mind["house"]]:
		mind["path"] = PackedVector3Array()
		mind["repath"] = 0.0
	_consider_card(sim, me, mind)


func _choose_goal(sim: MatchSim, me: SimPlayer, mind: Dictionary) -> void:
	var best: float = 0.2
	var held: int = mind["house"]
	var idle: bool = mind["goal"] == "wander"
	mind["goal"] = "wander"
	var full: bool = Houses.free_lot(sim, me.slot, me.pos) < 0
	var weakest: int = 9
	for entry: Array in Houses.on_street(sim.houses, me.slot):
		weakest = mini(weakest, int(entry[1]["floors"]))
	var first: int = _richest(sim)
	# Standing around gets boring: after a while even a guarded street looks tempting.
	if not idle:
		mind["idle_since"] = sim.now
	var bold: float = lerpf(0.22, 0.9, clampf((sim.now - float(mind.get("idle_since", sim.now))) / 12.0, 0.0, 1.0))
	for id: int in sim.houses:
		if sim.now < float(mind["avoid"].get(id, 0.0)):
			continue
		var house: Dictionary = sim.houses[id]
		var at: Vector3 = _where(sim, house)
		var gap: float = TownLayout.flat_distance(me.pos, at)
		var back: float = TownLayout.flat_distance(at, sim.layout.streets[me.slot]["middle"])
		var worth: float = _worth(sim, me, house) * sim.rent_factor()
		if full:
			worth = maxf(worth - weakest * sim.rent_factor(), 0.0)
		var run: float = Rules.f(&"move.run_mps")
		var seconds: float = gap / run + back / (run * Houses.speed(house["floors"]))
		var score: float = 0.0
		var goal: String = "fetch"
		match house["at"]:
			Houses.GROUND, Houses.WATER:
				score = (worth + 1.0) / (seconds + 1.5)
			Houses.LOT:
				if house["slot"] == me.slot or sim.now < float(sim.shutters.get(house["slot"], 0.0)):
					continue
				seconds += float((Rules.value(&"houses.uproot_s") as Array)[int(house["floors"]) - 1])
				var owner: SimPlayer = sim.on_slot(house["slot"])
				var guarded: bool = owner != null and owner.connected \
						and TownLayout.flat_distance(owner.pos, at) < 14.0
				score = (worth + 1.0) / (seconds + 3.0) * (bold if guarded else 0.75)
				# People like to rob whoever is ahead.
				if owner != null and owner.id == first:
					score *= 1.25
			Houses.HELD:
				if house["by"] == me.id:
					continue
				var stolen: bool = sim.house_notes[id]["robbery"].get("owner", -1) == me.slot
				goal = "chase"
				score = worth * (1.6 if stolen else 0.7) / (gap / 2.5 + 3.0)
				if gap > (45.0 if stolen else 12.0):
					score = 0.0
		# Sticking to a plan beats running back and forth.
		if goal == "fetch" and id == held:
			score *= 1.35
		score *= _rng.randf_range(0.85, 1.15)
		if sim.time_left() < seconds:
			score *= 0.15
		if score > best:
			best = score
			mind["goal"] = goal
			mind["house"] = id
	best = maxf(best, _guard(sim, me, mind, best))
	# A walk to a mailbox now and then, not all day.
	if me.card.is_empty() and mind["goal"] != "guard" and best < 1.6 and sim.now >= float(mind.get("mail_after", 0.0)):
		for index: int in sim.layout.mailboxes.size():
			if sim.now >= sim.mail_ready[index] \
					and TownLayout.flat_distance(me.pos, sim.layout.mailboxes[index]) < 17.0:
				mind["goal"] = "mail"
				mind["house"] = -1 - index
				return


func _richest(sim: MatchSim) -> int:
	var best: int = 0
	var most: int = 0
	for peer: int in sim.players:
		if sim.players[peer].coins > most:
			most = sim.players[peer].coins
			best = peer
	return best


## Somebody at my own door usually comes first.
func _guard(sim: MatchSim, me: SimPlayer, mind: Dictionary, best: float) -> float:
	for peer: int in sim.players:
		var other: SimPlayer = sim.players[peer]
		if other.action.is_empty() or not other.action["rob"] or not sim.houses.has(other.action["house"]):
			continue
		var target: Dictionary = sim.houses[other.action["house"]]
		var gap: float = TownLayout.flat_distance(me.pos, other.pos)
		if target.get("slot", -1) != me.slot or gap > 55.0:
			continue
		var score: float = _worth(sim, me, target) * sim.rent_factor() * 2.2 / (gap / 8.0 + 2.0)
		if score > best:
			best = score
			mind["goal"] = "guard"
			mind["house"] = other.action["house"]
			mind["who"] = peer
	return best


## Rent a house would add at x1 on this player's street.
func _worth(sim: MatchSim, me: SimPlayer, house: Dictionary) -> float:
	var street: Array = Houses.on_street(sim.houses, me.slot).filter(
			func(entry: Array) -> bool: return not is_same(entry[1], house))
	var before: int = Houses.rent(street)
	street.append([0, {"kind": house["kind"], "floors": house["floors"], "lot": 9}])
	var same: int = street.filter(func(entry: Array) -> bool: return entry[1]["kind"] == house["kind"]).size()
	return float(Houses.rent(street) - before) + (0.6 if same % 3 == 2 else 0.0)


func _where(sim: MatchSim, house: Dictionary) -> Vector3:
	if house["at"] == Houses.HELD and sim.players.has(house["by"]):
		return sim.players[house["by"]].pos
	return Houses.water_point(house, sim.now) if house["at"] == Houses.WATER else house["pos"]


## Distance to the nearest person who could knock us over.
func _danger(sim: MatchSim, me: SimPlayer) -> float:
	var near: float = INF
	for peer: int in sim.players:
		var other: SimPlayer = sim.players[peer]
		if peer != me.id and other.connected and other.carrying == 0 and not other.is_down(sim.now):
			near = minf(near, TownLayout.flat_distance(me.pos, other.pos))
	return near


func _consider_card(sim: MatchSim, me: SimPlayer, mind: Dictionary) -> void:
	if me.card.is_empty() or _rng.randf() > 0.6:
		return
	var danger: float = _danger(sim, me)
	var at_home: bool = sim.layout.street_at(me.pos) == me.slot
	var args: Dictionary = {"dir": Basis(Vector3.UP, me.yaw) * Vector3.FORWARD, "house": 0}
	var use: bool = false
	match me.card:
		"skates":
			use = me.carrying != 0 and not at_home
		"nope", "smoke":
			use = me.carrying != 0 and danger < 6.0
		"glue":
			use = (me.carrying != 0 and danger < 7.0) or at_home
		"shutters":
			use = not at_home and Houses.on_street(sim.houses, me.slot).size() >= 3
		"fake_house":
			use = Houses.free_lot(sim, me.slot, me.pos) >= 0
		"hook":
			if mind["goal"] == "chase" and sim.houses.has(mind["house"]):
				var at: Vector3 = _where(sim, sim.houses[mind["house"]])
				use = TownLayout.flat_distance(at, me.pos) < Rules.f(&"cards.hook_m") - 1.0
				args["dir"] = (at - me.pos).normalized()
		"deal_breaker":
			if mind["goal"] == "fetch" and sim.houses.has(mind["house"]):
				var house: Dictionary = sim.houses[mind["house"]]
				use = house["at"] == Houses.LOT and TownLayout.flat_distance(house["pos"], me.pos) < 3.0
				args["house"] = mind["house"]
	if use:
		sim.request(me.id, "card", args)


# --- doing ---

func _act(sim: MatchSim, me: SimPlayer, mind: Dictionary, delta: float) -> void:
	if not me.action.is_empty():
		_hold(sim, me, mind)
		return
	var to: Vector3 = me.pos
	var stop: float = 0.4
	match mind["goal"]:
		"home":
			to = sim.layout.on_street(me.slot, sim.layout.gate_r + 4.0, 0.0)
			if sim.layout.street_at(me.pos) == me.slot:
				var lot: int = Houses.free_lot(sim, me.slot, me.pos)
				to = sim.layout.lot(me.slot, lot)["pos"] if lot >= 0 else _swap(sim, me)
				stop = 2.6
			_defend_load(sim, me, mind)
		"fetch":
			if not sim.houses.has(mind["house"]):
				return
			var house: Dictionary = sim.houses[mind["house"]]
			to = _where(sim, house)
			if TownLayout.flat_distance(me.pos, to) < 2.8 and mind["fire"] <= 0.0:
				mind["fire"] = 0.4
				sim.request(me.id, "grab", {"house": mind["house"]})
			stop = 2.3
			if house["at"] == Houses.WATER:
				# Reach it from the bank.
				var inside: bool = me.pos.length() < 17.0
				to = to.normalized() * (TownLayout.SQUARE_R - 0.5 if inside else TownLayout.MOAT_R + 0.5)
				stop = 0.4
		"guard", "chase":
			var target: SimPlayer = _quarry(sim, mind)
			if target == null:
				mind["next"] = 0.0
				return
			_attack(sim, me, mind, target)
			# Run to where they are going, not to where they are.
			to = target.pos + _heading(target) * minf(TownLayout.flat_distance(me.pos, target.pos) * 0.35, 5.0)
		"mail":
			var index: int = -1 - int(mind["house"])
			to = sim.layout.mailboxes[index]
			stop = 1.8
			if TownLayout.flat_distance(me.pos, to) < 2.4:
				sim.request(me.id, "mail", {"box": index})
				mind["mail_after"] = sim.now + 30.0
				mind["goal"] = ""
		"wander":
			to = sim.layout.on_street(me.slot, 13.0, 0.0)
	_walk(sim, me, mind, to, stop, delta)


## Lets go in the gold part, as often as this player's skill allows.
func _hold(sim: MatchSim, me: SimPlayer, mind: Dictionary) -> void:
	if not me.action.has("gold_from"):
		return
	if not me.action.has("plan"):
		var tries: bool = _rng.randf() < mind["skill"] * 0.8
		me.action["plan"] = float(me.action["gold_from"]) + 0.15 + _rng.randfn(0.0, 0.13) if tries else INF
	var held: float = sim.now - float(me.action["start"])
	if held >= me.action["plan"]:
		sim.request(me.id, "release", {"held": held})


func _quarry(sim: MatchSim, mind: Dictionary) -> SimPlayer:
	if mind["goal"] == "guard":
		var thief: SimPlayer = sim.players.get(mind["who"])
		return thief if thief != null and (not thief.action.is_empty() or thief.carrying != 0) else null
	var house: Dictionary = sim.houses.get(mind["house"], {})
	return sim.players.get(house["by"]) if house.get("at", "") == Houses.HELD else null


func _attack(sim: MatchSim, me: SimPlayer, mind: Dictionary, target: SimPlayer) -> void:
	var gap: float = TownLayout.flat_distance(me.pos, target.pos)
	if not Tackle.can_fall(sim, target):
		return
	if gap < 3.3 and sim.now >= me.tackle_ready_at and _rng.randf() < 0.12 * mind["skill"]:
		var aim: Vector3 = target.pos + _heading(target) * 0.9 - me.pos
		sim.request(me.id, "tackle", {"dir": aim.rotated(Vector3.UP, _rng.randfn(0.0, 0.22)), "view_age": 0.0})
	elif gap < 14.0 and gap > 3.0 and mind["fire"] <= 0.0 and sim.layout.clear_between(me.pos, target.pos):
		mind["fire"] = float(Combat.weapon(me.character)["interval_s"]) + _rng.randf() * 0.25
		var wild: float = (1.0 - float(mind["skill"])) * 0.12 + 0.05
		var up: float = 0.2 * gap / 14.0 if me.character == "sackett" else 0.0
		var aim: Vector3 = (target.pos - me.pos).normalized() + Vector3(_rng.randfn(0.0, wild),
				_rng.randfn(up, wild * 0.5), _rng.randfn(0.0, wild))
		me.yaw = atan2(-aim.x, -aim.z)
		sim.request(me.id, "fire", {"dir": aim, "view_age": 0.0, "aim": true})


func _heading(target: SimPlayer) -> Vector3:
	if target.history.size() < 10:
		return Vector3.ZERO
	var moved: Vector3 = TownLayout.flat(target.pos - (target.history[-10][1] as Vector3))
	return moved.normalized() if moved.length() > 0.2 else Vector3.ZERO


## A chaser right behind sometimes gets the house in the face.
func _defend_load(sim: MatchSim, me: SimPlayer, mind: Dictionary) -> void:
	if me.carrying == 0 or sim.houses[me.carrying]["floors"] > 2:
		return
	for peer: int in sim.players:
		var other: SimPlayer = sim.players[peer]
		if peer == me.id or not Tackle.can_fall(sim, other) or other.carrying != 0:
			continue
		var gap: float = TownLayout.flat_distance(me.pos, other.pos)
		if gap < 3.6 and gap > 1.2 and _rng.randf() < 0.012 * mind["skill"]:
			sim.request(me.id, "throw", {"dir": other.pos - me.pos})
			return


## Trades the house being carried for the poorest one on a full street.
func _swap(sim: MatchSim, me: SimPlayer) -> Vector3:
	var street: Array = Houses.on_street(sim.houses, me.slot)
	var golden: Dictionary = Houses.in_sets(street)
	var worst: Array = street[0]
	for entry: Array in street:
		if _rank(entry, golden) < _rank(worst, golden):
			worst = entry
	if TownLayout.flat_distance(me.pos, worst[1]["pos"]) < 3.8:
		sim.request(me.id, "put", {"swap": worst[0]})
	return worst[1]["pos"]


func _rank(entry: Array, golden: Dictionary) -> int:
	return int(entry[1]["floors"]) * (2 if golden.has(entry[0]) else 1)


func _walk(sim: MatchSim, me: SimPlayer, mind: Dictionary, to: Vector3, stop: float, delta: float) -> void:
	if TownLayout.flat_distance(me.pos, to) <= stop:
		return
	var path: PackedVector3Array = mind["path"]
	if path.is_empty() or mind["repath"] <= 0.0:
		mind["repath"] = 0.7
		path = _path(sim, me.pos, to, me.carrying != 0 and sim.houses[me.carrying]["floors"] >= 3)
	while path.size() > 1 and TownLayout.flat_distance(me.pos, path[0]) < 0.8:
		path.remove_at(0)
	mind["path"] = path
	var pace: float = Rules.f(&"move.run_mps")
	if me.carrying != 0 and sim.now >= me.skates_until:
		pace *= Houses.speed(sim.houses[me.carrying]["floors"])
	var before: Vector3 = me.pos
	var target: int = int(mind["house"]) if mind["goal"] == "fetch" else 0
	_step(sim, me, TownLayout.flat(path[0] - me.pos).normalized(), pace, delta, target)
	# Walked into something: a step to one side, then a fresh path.
	mind["stuck"] = mind["stuck"] + delta if before.distance_to(me.pos) < pace * delta * 0.3 else 0.0
	if mind["stuck"] > 0.4:
		mind["stuck"] = 0.0
		mind["path"] = PackedVector3Array()
		_step(sim, me, Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU), pace * 6.0, delta, target)


## Directions are worked out once per pair of places, a pace or so apart.
func _path(sim: MatchSim, from: Vector3, to: Vector3, tall: bool) -> PackedVector3Array:
	var key: Array = [roundi(from.x * 0.7), roundi(from.z * 0.7), roundi(to.x * 0.7), roundi(to.z * 0.7), tall]
	if not _paths.has(key):
		if _paths.size() > 6000:
			_paths.clear()
		_paths[key] = sim.layout.path(from, to, tall)
	var path: PackedVector3Array = _paths[key].duplicate()
	path[-1] = TownLayout.flat(to)
	return path


## One step, sliding round houses and along walls.
func _step(sim: MatchSim, me: SimPlayer, way: Vector3, pace: float, delta: float, ignore: int) -> void:
	if way.length() < 0.1:
		return
	var push: Vector3 = way
	for id: int in sim.houses:
		var house: Dictionary = sim.houses[id]
		if id == ignore or (house["at"] != Houses.LOT and house["at"] != Houses.GROUND):
			continue
		var apart: Vector3 = TownLayout.flat(me.pos - (house["pos"] as Vector3))
		if apart.length() < 2.0:
			var side: Vector3 = Vector3(-apart.z, 0, apart.x)
			push += apart.normalized() * (2.0 - apart.length()) * 1.2 + side.normalized() * signf(side.dot(way)) * 0.5
	push = push.normalized()
	var here: Vector3 = TownLayout.flat(me.pos)
	for turn: float in [0.0, 0.7, -0.7, 1.3, -1.3]:
		var tried: Vector3 = here + push.rotated(Vector3.UP, turn) * pace * delta
		if sim.layout.is_open(tried, BODY) and not sim.layout.in_water(tried):
			here = tried
			break
	me.pos = here
	me.yaw = lerp_angle(me.yaw, atan2(-way.x, -way.z), 0.25)
