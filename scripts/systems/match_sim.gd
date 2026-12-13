# The whole match, run by the host only. Pure logic: no scenes, no network, so tests drive it directly.
# Positions come from the players; everything else is decided here.
class_name MatchSim
extends RefCounted

enum Phase { LOBBY, WARMUP, MAIN, RUSH, SUDDEN, OVER }

const Modifiers := preload("res://scripts/systems/modifiers.gd")

var layout: CityLayout
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var now: float = 0.0
var phase: Phase = Phase.LOBBY
var phase_ends: float = 0.0
var players: Dictionary = {}
## Building id -> {owner: int, alarm: bool}.
var buildings: Dictionary = {}
## Street id -> {owner: int (complete), booth_until, penthouse}.
var streets: Dictionary = {}
## Building id -> {carrier, pos, return_at, floating}. Present while the deed is off its building.
var deeds: Dictionary = {}
var cash: Dictionary = {}
var traps: Dictionary = {}
var smokes: Dictionary = {}
## Lobbed projectiles in flight: id -> {owner, character, pos, vel, until}.
var shots: Dictionary = {}
## A trial's practice target: {pos, health}, or empty.
var dummy: Dictionary = {}
## Spread has its own numbers, so shooting never changes what the deck deals.
var shot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var darts: Dictionary = {}
var drones: Dictionary = {}
var crate: Dictionary = {}
var big_job: Dictionary = {}
var next_drop_at: float = 0.0
var next_income_at: float = 0.0
var results: Array = []
## Optional cards in this match's deck (spec 4.14).
var optional_cards: Array = []
## This match's modifier id (spec 4.13), or "".
var modifier: String = ""
## When the modifier's next timed happening is due.
var next_event_at: float = 0.0
## Tied player ids during sudden death.
var tied: Array = []
var match_log: MatchLog = MatchLog.new()
## Outgoing notices: {type, data, to (0 = everyone)}. The session drains this.
var events: Array[Dictionary] = []

var _next_id: int = 0


func new_id() -> int:
	_next_id += 1
	return _next_id


func emit(type: StringName, data: Dictionary = {}, to: int = 0) -> void:
	events.append({"type": String(type), "data": data, "to": to})


func running() -> bool:
	return phase == Phase.MAIN or phase == Phase.RUSH or phase == Phase.SUDDEN


## roster: peer id -> {name, token, character, pocket}.
## options: {"cards": [ids]} lists the optional cards; without it rules deck.optional_default.
## {"city": id} picks the city. {"modifier": "random" | "off" | id}; without it rules lobby.modifiers.
func start(roster: Dictionary, seed_value: int, options: Dictionary = {}) -> void:
	rng.seed = seed_value
	shot_rng.seed = seed_value + 1
	# Before anything reads a number, so nothing is left over from the last match.
	Rules.clear_modifier()
	modifier = Modifiers.choose(str(options.get("modifier", Rules.value(&"lobby.modifiers"))), seed_value)
	Rules.apply_modifier(modifier)
	var wanted: Variant = options.get("cards", Rules.value(&"deck.optional_default"))
	optional_cards = []
	for id: Variant in (wanted as Array if wanted is Array else []):
		if CardDB.get_card(str(id)).get("optional", false) and not optional_cards.has(str(id)):
			optional_cards.append(str(id))
	layout = CityLayout.create(roster.size(), str(options.get("city", CityLayout.DEFAULT_CITY)))
	players.clear()
	for store: Dictionary in [buildings, streets, deeds, cash, traps, smokes, darts, drones, shots, dummy]:
		store.clear()
	crate = {}
	big_job = {}
	results = []
	tied = []
	events.clear()
	match_log = MatchLog.new()
	now = 0.0
	for id: String in layout.buildings:
		buildings[id] = {"owner": 0, "alarm": false, "fit": ""}
	for id: String in layout.streets:
		streets[id] = {"owner": 0, "booth_until": 0.0, "penthouse": false}
	var index: int = 0
	for peer: int in roster:
		var player: SimPlayer = SimPlayer.new()
		var entry: Dictionary = roster[peer]
		player.id = peer
		player.name = entry.get("name", "Player")
		player.token = entry.get("token", "")
		player.character = entry.get("character", "oinkers")
		player.pocket = entry.get("pocket", "crowbar")
		var look: Variant = entry.get("look", {})
		player.look = (look as Dictionary).duplicate(true) if look is Dictionary else {}
		player.vault_index = index % layout.vaults.size()
		player.pos = layout.vaults[player.vault_index]
		Combat.arm(player)
		players[peer] = player
		index += 1
	for peer: int in players:
		Deck.deal_start(self, players[peer])
	phase = Phase.WARMUP
	phase_ends = Rules.f(&"match.warmup_s")
	next_income_at = phase_ends + Rules.f(&"income.interval_s")
	next_event_at = phase_ends + Modifiers.first_wait(modifier)


func vault_of(player: SimPlayer) -> Vector3:
	return layout.vaults[player.vault_index]


func in_own_vault(player: SimPlayer) -> bool:
	return CityLayout.flat_distance(player.pos, vault_of(player)) <= layout.n("vault_zone_m")


func step(delta: float) -> void:
	if phase == Phase.LOBBY or phase == Phase.OVER:
		return
	# The rules are shared by the whole program; make sure they are still this match's.
	Rules.apply_modifier(modifier)
	now += delta
	Flow.tick(self)
	if not running():
		return
	for peer: int in players.keys():
		var player: SimPlayer = players[peer]
		if not player.connected:
			if now >= player.remove_at:
				Flow.remove_player(self, peer)
			continue
		_record(player)
		Combat.tick(self, player, delta)
		Rides.tick(self, player)
		Pickups.player_tick(self, player)
		Deck.tick(self, player)
		CardActions.tick(self, player)
		Heists.tick(self, player)
		Tackle.tick(self, player)
		Tolls.tick(self, player)
	Gadgets.tick(self, delta)
	Combat.tick_shots(self, delta)
	Pickups.world_tick(self, delta)
	Drops.tick(self)
	Modifiers.tick(self)
	Economy.pay_income(self)
	Flow.check_win(self)


## A client's request. Returns "" on success or the reason it was refused.
func request(peer: int, kind: String, args: Dictionary) -> String:
	if not players.has(peer):
		return "not playing"
	if not running():
		return "match not running"
	var player: SimPlayer = players[peer]
	args = _clean(args)
	match kind:
		"use":
			return CardActions.use(self, player, args)
		"cancel":
			player.action = {} # releasing E never shuts a safe that is already open
			return ""
		"leave":
			CardActions.cancel(self, player)
			return ""
		"cash":
			return CardActions.cash_card(self, player, int(args.get("uid", 0)))
		"discard":
			return CardActions.discard(self, player, int(args.get("uid", 0)))
		"tackle":
			return Tackle.start(self, player, args.get("dir", Vector3.FORWARD),
					float(args.get("view_age", 0.0)))
		"fire":
			return Combat.fire(self, player, args)
		"reload":
			return Combat.reload(self, player)
		"press":
			return Heists.press(self, player, float(args.get("t", 0.0)), float(args.get("rtt", 0.0)))
		"pick":
			return Deck.pick(self, player, int(args.get("index", -1)))
		"crate":
			return Drops.begin_pickup(self, player)
		"zip":
			return Rides.zip(self, player)
		"job":
			return Heists.continue_job(self, player, str(args.get("target", "")))
	return "unknown request"


## Client arguments of the wrong type or not finite are dropped, so each falls back to its default.
static func _clean(args: Dictionary) -> Dictionary:
	var good: Dictionary = {}
	for key: Variant in args:
		var value: Variant = args[key]
		var ok: bool = false
		match str(key):
			"uid", "rival", "view_age", "t", "rtt", "index":
				ok = (value is int or value is float) and is_finite(value)
			"dir", "point", "origin":
				ok = value is Vector3 and (value as Vector3).is_finite()
			"aim":
				ok = value is bool
			"target", "own":
				ok = value is String or value is StringName
		if ok:
			good[key] = value
	return good


## Knockdowns come from tackles and darts alike.
func knock_down(target: SimPlayer, attacker: SimPlayer) -> void:
	Tackle.knock_down(self, target, attacker)


func _record(player: SimPlayer) -> void:
	player.history.append([now, player.pos])
	while player.history.size() > 1 and player.history[0][0] < now - 0.3:
		player.history.remove_at(0)
