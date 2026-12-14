# The whole match, on the host: days, deliveries, paydays, and every request a player makes.
# No nodes and no drawing, so tests and the balance runs use exactly the same code.
class_name MatchSim
extends RefCounted

## WARMUP is the playable waiting room: the same town without clock or coins.
enum Phase { LOBBY, WARMUP, READY, DAY, PAYDAY, OVER }

var phase: Phase = Phase.LOBBY
var day: int = 0
var days: int = 3
var now: float = 0.0
var phase_ends: float = 0.0
var started_at: float = 0.0
var layout: TownLayout
## Peer id -> SimPlayer.
var players: Dictionary = {}
## House id -> what everybody may see. Keys: kind, floors, at, pos, yaw and by/slot/lot/flight...
var houses: Dictionary = {}
## House id -> what only the host needs: who was paid the move-in coin, the robbery in progress.
var house_notes: Dictionary = {}
var mail_ready: Array[float] = []
var glue: Dictionary = {}
var smokes: Dictionary = {}
var shots: Dictionary = {}
## Street -> time until which nothing on it can be uprooted.
var shutters: Dictionary = {}
## Street -> how many houses there count double, to notice a new set.
var golden: Dictionary = {}
var payday: Dictionary = {}
var results: Dictionary = {}
var events: Array[Dictionary] = []
var log: MatchLog = MatchLog.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var shot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var kind_bag: Array[String] = []

var _next_id: int = 1
var _called: bool = false
var _tower: int = 0


## roster: peer id -> {name, token, character, look}.
func start(roster: Dictionary, seed_value: int, options: Dictionary = {}) -> void:
	_setup(roster, seed_value, roster.size())
	days = clampi(int(options.get("days", Rules.i(&"match.days"))), 1, 5)
	day = 1
	phase = Phase.READY
	phase_ends = now + Rules.f(&"match.ready_s")
	for peer: int in players:
		var slot: int = players[peer].slot
		var place: Dictionary = layout.lot(slot, 0)
		var id: int = Houses.add(self, Houses.next_kind(self), Rules.i(&"houses.start_floors"), place["pos"])
		houses[id].merge({"at": Houses.LOT, "slot": slot, "lot": 0, "yaw": place["yaw"]}, true)
		house_notes[id]["moved_in"][slot] = true
	_morning()
	emit(&"match_start", {"day": day})


## The waiting room: a full-size town that people can join and leave, with a few houses to throw.
func start_warmup(seed_value: int, size: int) -> void:
	_setup({}, seed_value, size)
	phase = Phase.WARMUP
	phase_ends = INF
	for index: int in 6:
		Houses.add(self, Houses.KINDS[index % 4], 1 + index % 3, square_spot())


func _setup(roster: Dictionary, seed_value: int, size: int) -> void:
	rng.seed = seed_value
	shot_rng.seed = seed_value + 1
	layout = TownLayout.create(size)
	mail_ready.clear()
	for box: Vector3 in layout.mailboxes:
		mail_ready.append(0.0)
	for peer: int in roster:
		add_player(peer, roster[peer])


func add_player(peer: int, entry: Dictionary) -> void:
	var slot: int = 0
	while on_slot(slot) != null:
		slot += 1
	if slot >= layout.count:
		return
	var player: SimPlayer = SimPlayer.new()
	player.id = peer
	player.slot = slot
	player.name = str(entry.get("name", "?"))
	player.token = str(entry.get("token", ""))
	player.character = str(entry.get("character", "oinkers"))
	player.look = entry.get("look", {})
	players[peer] = player
	Combat.arm(player)
	_send_home(player)


func remove_player(peer: int) -> void:
	if not players.has(peer):
		return
	Houses.cancel(self, players[peer])
	Houses.drop(self, players[peer])
	players.erase(peer)


func new_id() -> int:
	_next_id += 1
	return _next_id - 1


func on_slot(slot: int) -> SimPlayer:
	for peer: int in players:
		if players[peer].slot == slot:
			return players[peer]
	return null


func emit(type: StringName, data: Dictionary = {}) -> void:
	events.append({"type": String(type), "data": data, "to": 0})


func tell(peer: int, type: StringName, data: Dictionary = {}) -> void:
	events.append({"type": String(type), "data": data, "to": peer})


func rent_factor() -> int:
	var table: Array = Rules.value(&"match.rent")
	return int(table[clampi(day, 1, table.size()) - 1])


func time_left() -> float:
	return maxf(phase_ends - now, 0.0)


func step(delta: float) -> void:
	if phase == Phase.LOBBY or phase == Phase.OVER:
		return
	now += delta
	for peer: int in players:
		_tick_player(players[peer], delta)
	if phase == Phase.DAY or phase == Phase.WARMUP:
		Cards.tick(self)
	Houses.tick(self)
	Combat.tick_shots(self, delta)
	match phase:
		Phase.READY:
			if now >= phase_ends:
				_start_day()
		Phase.DAY:
			_tick_day()
		Phase.PAYDAY:
			if now >= phase_ends:
				_after_payday()


func _tick_player(player: SimPlayer, delta: float) -> void:
	if not player.connected and not player.token.is_empty() and now >= player.remove_at:
		# Gone for good: they stay on the scoreboard and their street stays open to everyone.
		player.token = ""
		emit(&"player_left", {"name": player.name})
	if not player.ride.is_empty():
		player.pos = ride_point(player.ride, now)
		if now >= float(player.ride["end"]):
			player.ride = {}
	player.history.append([now, player.pos])
	while player.history.size() > 40:
		player.history.remove_at(0)
	if phase != Phase.DAY and phase != Phase.WARMUP:
		return
	Combat.tick(self, player, delta)
	Tackle.tick(self, player)
	Houses.tick_player(self, player)


## Where a hook ride is at a given time: a straight line with a small hop.
static func ride_point(ride: Dictionary, time: float) -> Vector3:
	var length: float = maxf(float(ride["end"]) - float(ride["start"]), 0.01)
	var part: float = clampf((time - float(ride["start"])) / length, 0.0, 1.0)
	var at: Vector3 = (ride["from"] as Vector3).lerp(ride["to"], part)
	at.y = sin(part * PI) * 1.4
	return at


## A player's request. Returns "" when done, "ignored" when nothing should be said, or the key of
## a short message for them.
func request(peer: int, kind: String, args: Dictionary) -> String:
	if not players.has(peer) or (phase != Phase.DAY and phase != Phase.WARMUP):
		return "ignored"
	var player: SimPlayer = players[peer]
	match kind:
		"grab":
			return Houses.grab(self, player, int_of(args, "house"))
		"release":
			return Houses.release(self, player, float_of(args, "held"))
		"put":
			return Houses.put_down(self, player, int_of(args, "swap"))
		"throw":
			return Houses.throw(self, player, vector_of(args, "dir"))
		"tackle":
			return Tackle.start(self, player, vector_of(args, "dir"), float_of(args, "view_age"))
		"fire":
			return Combat.fire(self, player, args)
		"reload":
			return Combat.refill(self, player)
		"mail":
			return Cards.open_mailbox(self, player, int_of(args, "box", -1))
		"card":
			return Cards.use(self, player, args)
	return "ignored"


# Arguments come from other machines, so every one is checked before use.
static func int_of(args: Dictionary, key: String, fallback: int = 0) -> int:
	return args[key] if args.get(key) is int else fallback


static func float_of(args: Dictionary, key: String) -> float:
	var value: Variant = args.get(key)
	return float(value) if (value is float or value is int) and is_finite(value) else 0.0


static func vector_of(args: Dictionary, key: String) -> Vector3:
	return args[key] if args.get(key) is Vector3 and (args[key] as Vector3).is_finite() else Vector3.ZERO


func remove_house(id: int) -> void:
	houses.erase(id)
	house_notes.erase(id)


## Last place, and second to last from four players on.
func is_trailing(player: SimPlayer) -> bool:
	if phase != Phase.DAY:
		return false
	var behind: int = 0
	var ahead: int = 0
	for peer: int in players:
		behind += int(worth(players[peer]) < worth(player))
		ahead += int(worth(players[peer]) > worth(player))
	return ahead > 0 and behind < (2 if players.size() >= 4 else 1)


## Coins plus what the street would pay now, to tell who is ahead during a day.
func worth(player: SimPlayer) -> int:
	return player.coins + Houses.rent(Houses.on_street(houses, player.slot)) * rent_factor()


## Announces a set that was just completed or broken. `without` is a house about to leave.
func check_sets(slot: int, without: int = 0) -> void:
	var street: Array = Houses.on_street(houses, slot).filter(
			func(entry: Array) -> bool: return entry[0] != without)
	var count: int = Houses.in_sets(street).size()
	var before: int = golden.get(slot, 0)
	golden[slot] = count
	var owner: SimPlayer = on_slot(slot)
	if owner == null or count == before:
		return
	if count > before:
		owner.stats["sets"] += 1
		log.count("sets", "made")
	emit(&"set_complete" if count > before else &"set_broken",
			{"player": owner.id, "slot": slot, "pos": layout.streets[slot]["middle"]})


## A spot in the Square clear of other houses, the pillars and the drop in the middle.
func square_spot() -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var room: float = -1.0
	for attempt: int in 14:
		var angle: float = rng.randf() * TAU
		var at: Vector3 = Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(7.5, 12.0)
		var near: float = INF
		for id: int in houses:
			if houses[id]["at"] == Houses.GROUND:
				near = minf(near, TownLayout.flat_distance(houses[id]["pos"], at))
		if near > room:
			room = near
			best = at
	return best


func _send_home(player: SimPlayer) -> void:
	player.pos = layout.start_point(player.slot)
	player.yaw = atan2(player.pos.x, player.pos.z)
	player.history.clear()
	for field: StringName in [&"down_until", &"immune_until", &"flop_until", &"stuck_until",
			&"skates_until", &"nope_until", &"tackle_ready_at", &"shoved_until"]:
		player.set(field, 0.0)
	player.lunge = {}
	player.ride = {}
	player.action = {}


## Clears the roads, sends everyone to their gate and delivers today's houses.
func _morning() -> void:
	_called = false
	_tower = 0
	for store: Dictionary in [glue, smokes, shots, shutters]:
		store.clear()
	for peer: int in players:
		var player: SimPlayer = players[peer]
		if player.carrying != 0:
			houses[player.carrying]["at"] = Houses.FLYING # swept up below
			player.carrying = 0
		_send_home(player)
		Combat.arm(player)
	for id: int in houses:
		house_notes[id]["robbery"] = {}
		var house: Dictionary = houses[id]
		if house["at"] == Houses.LOT:
			continue
		if house["at"] != Houses.GROUND or (house["pos"] as Vector3).length() > TownLayout.SQUARE_R - 1.5:
			Houses.lay(self, id, Vector3.ZERO)
			house["pos"] = square_spot()
	for slot: int in layout.count:
		Houses.add(self, Houses.next_kind(self), _todays_floors(), layout.on_street(slot, 10.8, 0.0))
	for extra: int in Rules.i(&"houses.extra_deliveries_two_players" if players.size() <= 2 else &"houses.extra_deliveries"):
		Houses.add(self, Houses.next_kind(self), _todays_floors(), square_spot())
	if day > 1:
		_gift()


func _todays_floors() -> int:
	return 1 if day <= 1 or rng.randf() >= Rules.f(&"houses.two_floor_chance") else 2


## From day 2 the last-placed player finds a tower at their gate (the last two in a big town), beside where they start so that it
## does not stand in the camera. Nobody does when all are level.
func _gift() -> void:
	var order: Array = standings()
	var gifts: int = 2 if order.size() >= Rules.i(&"houses.two_gifts_from") else 1
	for index: int in gifts:
		var behind: SimPlayer = players[order[-1 - index]["id"]]
		if int(order[0]["coins"]) > behind.coins:
			_give_tower(behind)


func _give_tower(last: SimPlayer) -> void:
	var gift: int = Houses.add(self, favourite_kind(last), Rules.i(&"houses.gift_floors"),
			layout.on_street(last.slot, layout.gate_r - 6.5, 4.6))
	log.count("houses", "gifts")
	emit(&"gift", {"player": last.id, "house": gift, "pos": houses[gift]["pos"]})


## The kind a player has most of, or a random one on an empty street.
func favourite_kind(player: SimPlayer) -> String:
	var street: Array = Houses.on_street(houses, player.slot)
	var best: String = ""
	var most: int = 0
	for kind: String in Houses.KINDS:
		var same: int = street.filter(func(entry: Array) -> bool:
			return entry[1]["kind"] == kind and not entry[1].get("fake", false)).size()
		if same > most:
			most = same
			best = kind
	return best if most > 0 else Houses.next_kind(self)


func _start_day() -> void:
	phase = Phase.DAY
	if day == 1:
		started_at = now
	phase_ends = now + Rules.f(&"match.day_s")
	emit(&"day_start", {"day": day, "rent": rent_factor(), "last": day >= days})


func _tick_day() -> void:
	var gone: float = Rules.f(&"match.day_s") - time_left()
	if _tower == 0 and gone >= Rules.f(&"match.tower_at_s"):
		_tower = Houses.add(self, Houses.next_kind(self), Rules.i(&"houses.tower_floors"), Vector3.ZERO)
		var lands: float = now + Rules.f(&"match.tower_warning_s")
		houses[_tower].merge({"at": Houses.FALLING, "yaw": 0.0, "lands": lands}, true)
		emit(&"tower_warning", {"house": _tower, "lands": lands})
	if not _called and time_left() <= Rules.f(&"match.last_call_s"):
		_called = true
		emit(&"last_call", {"day": day, "last": day >= days})
	if now >= phase_ends:
		_pay()


## Rent. Coins are added at once; the show plays on every machine from the "payday" event.
func _pay() -> void:
	phase = Phase.PAYDAY
	for peer: int in players:
		Houses.cancel(self, players[peer])
		players[peer].lunge = {}
		players[peer].ride = {}
	var rows: Array = []
	for slot: int in layout.count:
		var player: SimPlayer = on_slot(slot)
		if player == null:
			continue
		var street: Array = Houses.on_street(houses, slot)
		var doubled: Dictionary = Houses.in_sets(street)
		var paid: Array = []
		for entry: Array in street:
			if not entry[1].get("fake", false):
				var factor: int = Rules.i(&"houses.set_factor") if doubled.has(entry[0]) else 1
				paid.append([entry[0], int(entry[1]["floors"]) * factor * rent_factor()])
		var total: int = Houses.rent(street) * rent_factor()
		rows.append({"id": player.id, "slot": slot, "before": player.coins, "houses": paid, "total": total})
		player.coins += total
		player.stats["rent"] += total
		player.stats["best_day"] = maxi(player.stats["best_day"], total)
	var seconds: float = Rules.f(&"match.payday_base_s") + Rules.f(&"match.payday_per_street_s") * rows.size()
	phase_ends = now + seconds
	payday = {"day": day, "rent": rent_factor(), "rows": rows, "start": now, "seconds": seconds,
			"last": day >= days}
	var order: Array = standings()
	log.day_over(day, order[0]["id"], order)
	emit(&"payday", payday)


func _after_payday() -> void:
	if day >= days:
		_finish()
		return
	day += 1
	phase = Phase.READY
	phase_ends = now + Rules.f(&"match.ready_s")
	_morning()
	emit(&"morning", {"day": day})


## Most coins first; level players are split by floors standing.
func standings() -> Array:
	var rows: Array = []
	for peer: int in players:
		var player: SimPlayer = players[peer]
		var floors: int = 0
		for entry: Array in Houses.on_street(houses, player.slot):
			floors += 0 if entry[1].get("fake", false) else int(entry[1]["floors"])
		rows.append({"id": peer, "name": player.name, "character": player.character, "slot": player.slot,
				"coins": player.coins, "floors": floors, "stats": player.stats.duplicate()})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["coins"] != b["coins"]:
			return a["coins"] > b["coins"]
		return a["floors"] > b["floors"] if a["floors"] != b["floors"] else a["slot"] < b["slot"])
	return rows


func _finish() -> void:
	phase = Phase.OVER
	var rows: Array = standings()
	var winners: Array = []
	var told: Array = []
	for row: Dictionary in rows:
		if row["coins"] == rows[0]["coins"] and row["floors"] == rows[0]["floors"]:
			winners.append(row["id"])
		row["line"] = ClosingLines.pick(players[row["id"]], self, rows, told)
		told.append(row["line"]["key"])
	log.finish(now - started_at, rows[0]["id"], rows)
	results = {"winner": rows[0]["id"], "winners": winners, "rows": rows, "log": log.to_dict()}
	emit(&"match_over", results)
