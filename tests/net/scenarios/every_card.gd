# A client plays every card, one every few seconds, and the host checks each one took
# effect. Player 1 plays, player 2 is the rival.
extends "res://tests/net/scenario.gd"

const CARDS: Array[String] = ["deed", "alarm", "toll_booth", "penthouse", "rent_hike",
		"cash_bundle", "payday", "tax_day", "glue_trap", "smoke_bomb", "stun_dart", "collector",
		"grapple", "crowbar", "big_job", "swap_meet", "neon_sign", "double_lock", "sticky_step",
		"court_order", "loophole", "slip_away", "air_horn", "sticky_fingers", "stethoscope",
		"soft_shoes", "buyout", "condemned", "open_title", "quick_sale", "clean_slate", "early_rent",
		"block_party", "courier", "mail_redirect", "cab_home", "tow_line", "marbles", "cash_magnet"]
const FIRST_S: float = 6.0
const STEP_S: float = 6.0

var _mine: String
var _theirs: String
var _prepared: int = -1
var _acted: int = -1
var _checked: int = -1
var _before: float = 0.0
var _failed: Array[String] = []
var _seen: Dictionary = {}
var _rejected: Array[String] = []


func duration() -> float:
	return FIRST_S + STEP_S * CARDS.size() + 3.0


func tick(time: float) -> void:
	if _mine.is_empty():
		var names: Array = view.layout.streets.keys()
		names.sort()
		_mine = names[0]
		_theirs = names[1]
		session.rejected.connect(func(kind: String, reason: String) -> void:
			_rejected.append("%s: %s" % [kind, reason]))
		session.game_event.connect(func(type: String, _data: Dictionary) -> void: _seen[type] = true)
	var step: int = int((time - FIRST_S) / STEP_S)
	if time < FIRST_S or step >= CARDS.size():
		return
	var into: float = fmod(time - FIRST_S, STEP_S)
	var card: String = CARDS[step]
	if role == "host" and _prepared < step:
		_prepared = step
		_prepare(card)
	if index == 1 and into > 1.5 and _acted < step:
		_acted = step
		_play(card)
	if role == "host" and into > STEP_S - 0.4 and _checked < step:
		_checked = step
		if not _took_effect(card):
			_failed.append(card)


func _move(number: int, to: Vector3) -> void:
	var peer: int = peer_of(number)
	sim.players[peer].pos = to
	sim.players[peer].history.clear()
	Net.send(peer, "correct", {"pos": to + Vector3.UP * 0.1})


func _door(building: String) -> Vector3:
	return view.layout.buildings[building]["door"]


func _prepare(card: String) -> void:
	var me: SimPlayer = sim.players[peer_of(1)]
	var rival: SimPlayer = sim.players[peer_of(2)]
	me.action = {}
	me.lock = null
	me.crack = {}
	me.ride = {}
	me.hand.clear()
	me.rooted_until = 0.0
	me.knocked_until = 0.0
	me.slip_until = 0.0
	me.exempt_until = 0.0
	me.stops_off = 0
	me.quiet = false
	rival.action = {}
	rival.redirect_to = 0
	sim.deeds.clear()
	sim.big_job = {} if card != "swap_meet" else sim.big_job
	sim.cash.clear()
	for id: String in sim.buildings:
		if sim.buildings[id]["owner"] != 0:
			Ownership.set_owner(sim, id, 0)
	rival.carried = 5.0
	give(me.id, card, _mine if card == "deed" else "")
	if card == "clean_slate":
		give(me.id, "alarm")
	_move(2, Vector3(6, 0, 40))
	match card:
		"deed":
			_move(1, _door(_mine + ":0"))
		"alarm":
			Ownership.set_owner(sim, _mine + ":0", me.id)
			_move(1, _door(_mine + ":0"))
		"toll_booth", "penthouse":
			for number: int in 3:
				Ownership.set_owner(sim, "%s:%d" % [_mine, number], me.id)
			_move(1, _door(_mine + ":0"))
		"crowbar":
			Ownership.set_owner(sim, _theirs + ":0", rival.id)
			_move(1, _door(_theirs + ":0"))
		"big_job":
			for number: int in 3:
				Ownership.set_owner(sim, "%s:%d" % [_theirs, number], rival.id)
			_move(1, _door(_theirs + ":0"))
		"swap_meet":
			sim.big_job = {}
			Ownership.set_owner(sim, _theirs + ":1", rival.id)
			Ownership.set_owner(sim, _mine + ":1", me.id)
			_move(1, _door(_theirs + ":1"))
		"neon_sign", "double_lock", "sticky_step", "quick_sale", "early_rent", "block_party":
			for number: int in 3:
				Ownership.set_owner(sim, "%s:%d" % [_mine, number], me.id)
			_move(1, _door(_mine + ":0"))
		"buyout", "condemned", "mail_redirect":
			me.vault = 20.0
			Ownership.set_owner(sim, _theirs + ":0", rival.id)
			_move(1, _door(_theirs + ":0"))
		"open_title":
			_move(1, _door(_mine + ":0"))
		"court_order":
			Ownership.set_owner(sim, _mine + ":0", me.id)
			Heists.drop(sim, _mine + ":0", Vector3(0, 0, 40))
			_move(1, Vector3(-6, 0, 40))
		"air_horn":
			# The rival's hold only lasts while they stand at that door.
			_move(2, _door(_theirs + ":0"))
			_move(1, _door(_theirs + ":0") + Vector3(3, 0, 0))
			CardActions.start_action(sim, rival, "install", 0, _theirs + ":0", 60.0)
		"sticky_fingers":
			_move(1, Vector3(4, 0, 40))
		"cash_magnet":
			Pickups.spill(sim, Vector3(-2, 0, 40), 3.0)
			_move(1, Vector3(-6, 0, 40))
		"courier":
			me.carried = 5.0
			_move(1, Vector3(-6, 0, 40))
		_:
			_move(1, Vector3(-6, 0, 40))
	me.carried = 5.0 if card == "courier" else 0.0
	_before = me.carried
	_seen.clear()


func _play(card: String) -> void:
	var args: Dictionary = {"uid": card_uid(card)}
	var at: Vector3 = view.player.global_position
	match card:
		"deed", "alarm", "neon_sign", "double_lock", "sticky_step", "open_title", "quick_sale":
			args["target"] = _mine + ":0"
		"buyout", "condemned":
			args["target"] = _theirs + ":0"
		"mail_redirect", "tow_line":
			args["rival"] = peer_of(2)
		"crowbar", "big_job":
			args["target"] = _theirs + ":0"
		"swap_meet":
			args["target"] = _theirs + ":1"
			args["own"] = _mine + ":1"
		"collector":
			args["rival"] = peer_of(2)
		"smoke_bomb", "grapple":
			args["point"] = at + Vector3(8, 0, 0)
		"stun_dart":
			args["dir"] = Vector3.RIGHT
	session.request("use", args)


func _took_effect(card: String) -> bool:
	var me: SimPlayer = sim.players[peer_of(1)]
	var rival: SimPlayer = sim.players[peer_of(2)]
	match card:
		"deed":
			return sim.buildings[_mine + ":0"]["owner"] == me.id
		"alarm":
			return sim.buildings[_mine + ":0"]["alarm"]
		"toll_booth":
			return sim.streets[_mine]["booth_until"] > sim.now
		"penthouse":
			return sim.streets[_mine]["penthouse"]
		"rent_hike":
			return me.rent_hike
		"cash_bundle":
			return me.carried > _before
		"payday":
			return me.hand.size() >= 2
		"tax_day":
			return rival.carried < 5.0
		"glue_trap":
			return not sim.traps.is_empty()
		"smoke_bomb":
			return not sim.smokes.is_empty() or _seen.has("smoke")
		"stun_dart":
			return _seen.has("dart_fire")
		"collector":
			return _seen.has("collector") or _seen.has("collector_failed") or not sim.drones.is_empty()
		"grapple":
			return _seen.has("grapple")
		"crowbar":
			return me.lock != null
		"big_job":
			return sim.big_job.get("thief", 0) == me.id
		"swap_meet":
			return sim.buildings[_theirs + ":1"]["owner"] == me.id
		"neon_sign", "double_lock", "sticky_step":
			return sim.buildings[_mine + ":0"]["fit"] == card
		"court_order":
			return sim.deeds.is_empty()
		"loophole":
			return me.exempt_until > sim.now
		"slip_away":
			return me.slip_until > 0.0
		"air_horn":
			return rival.action.is_empty()
		"sticky_fingers":
			return me.carried > _before
		"stethoscope":
			return me.stops_off > 0
		"soft_shoes":
			return me.quiet
		"buyout", "open_title":
			var building: String = (_theirs if card == "buyout" else _mine) + ":0"
			return sim.buildings[building]["owner"] == me.id
		"condemned", "quick_sale":
			var lost: String = (_theirs if card == "condemned" else _mine) + ":0"
			return sim.buildings[lost]["owner"] == 0
		"clean_slate":
			return _seen.has("card_play")
		"early_rent":
			return me.carried > _before
		"block_party":
			return float(sim.streets[_mine].get("party_until", 0.0)) > sim.now
		"courier":
			return me.carried == 0.0
		"mail_redirect":
			return rival.redirect_to == me.id or _seen.has("income")
		"cab_home":
			return sim.in_own_vault(me) or not me.ride.is_empty()
		"tow_line":
			return CityLayout.flat_distance(rival.pos, me.pos) < 4.0
		"marbles":
			return _seen.has("knocked_down") or not sim.traps.is_empty()
		"cash_magnet":
			return me.carried > _before
	return false


func verdict() -> String:
	if role == "host" and not _failed.is_empty():
		return "no effect: " + ", ".join(_failed)
	if index == 1 and not _rejected.is_empty():
		return "refused: " + "; ".join(_rejected)
	return ""
