# Base for rule tests: a match already in its main phase, with helpers to place players and hand out cards.
class_name SimCase
extends TestCase

const DT: float = 1.0 / 60.0

var sim: MatchSim


func begin(player_count: int = 3, characters: Array = []) -> void:
	sim = MatchSim.new()
	var roster: Dictionary = {}
	for index: int in player_count:
		roster[index + 1] = {"name": "P%d" % (index + 1), "pocket": "crowbar",
				"character": characters[index] if index < characters.size() else "ching"}
	sim.start(roster, 1234)
	run(Rules.f(&"match.warmup_s") + 0.1)
	# Start from a known board: empty hands, nobody inside a vault or each other.
	var index: int = 0
	for peer: int in sim.players:
		sim.players[peer].hand.clear()
		sim.players[peer].next_draw_at = 9999.0
		sim.players[peer].offer.clear()
		place(peer, Vector3(-4 + index * 4, 0, 10))
		index += 1
	sim.next_drop_at = 9999.0
	sim.next_income_at = 9999.0
	sim.events.clear()


func p(peer: int) -> SimPlayer:
	return sim.players[peer]


func run(seconds: float) -> void:
	for tick: int in ceili(seconds / DT - 0.001):
		sim.step(DT)


func place(peer: int, at: Vector3) -> void:
	p(peer).pos = at
	p(peer).history.clear()


func door(building: String) -> Vector3:
	return sim.layout.buildings[building]["door"]


func give(peer: int, card_id: String, street: String = "") -> int:
	var card: Dictionary = Deck.make(sim, card_id, street)
	Deck._give(sim, p(peer), card)
	return card["uid"]


func use(peer: int, uid: int, args: Dictionary = {}) -> String:
	args["uid"] = uid
	return sim.request(peer, "use", args)


func own(peer: int, street: String) -> void:
	for index: int in 3:
		Ownership.set_owner(sim, "%s:%d" % [street, index], peer)


## Opens the safe's stops by pressing at exactly the right moments.
func crack(peer: int) -> void:
	for attempt: int in 6:
		var player: SimPlayer = p(peer)
		if player.lock == null:
			return
		var lock: DialLock = player.lock
		var at: float = lock.stop_start + lock.zones[lock.stop] / lock.speeds[lock.stop]
		while sim.now - player.crack["start"] < at:
			sim.step(DT)
			if player.lock == null:
				return
		sim.request(peer, "press", {"t": at})


func count_events(type: String) -> int:
	return sim.events.filter(func(event: Dictionary) -> bool: return event["type"] == type).size()
