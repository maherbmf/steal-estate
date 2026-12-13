# A client plays all 16 cards, one every five seconds, and the host checks each one took
# effect. Player 1 plays, player 2 is the rival.
extends "res://tests/net/scenario.gd"

const CARDS: Array[String] = ["deed", "alarm", "toll_booth", "penthouse", "rent_hike",
		"cash_bundle", "payday", "tax_day", "glue_trap", "smoke_bomb", "stun_dart", "collector",
		"grapple", "crowbar", "big_job", "swap_meet"]
const FIRST_S: float = 6.0
const STEP_S: float = 5.0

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
	rival.carried = 5.0
	give(me.id, card, _mine if card == "deed" else "")
	_move(2, Vector3(6, 0, 40))
	match card:
		"deed", "alarm":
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
		_:
			_move(1, Vector3(-6, 0, 40))
	_before = me.carried
	_seen.clear()


func _play(card: String) -> void:
	var args: Dictionary = {"uid": card_uid(card)}
	var at: Vector3 = view.player.global_position
	match card:
		"deed", "alarm":
			args["target"] = _mine + ":0"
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
	return false


func verdict() -> String:
	if role == "host" and not _failed.is_empty():
		return "no effect: " + ", ".join(_failed)
	if index == 1 and not _rejected.is_empty():
		return "refused: " + "; ".join(_rejected)
	return ""
