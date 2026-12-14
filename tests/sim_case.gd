# Base for rule tests: a match already in its first day, with helpers to place people and houses.
class_name SimCase
extends TestCase

const DT: float = 1.0 / 60.0

var sim: MatchSim


func begin(player_count: int = 4, characters: Array = []) -> void:
	sim = MatchSim.new()
	var roster: Dictionary = {}
	for index: int in player_count:
		roster[index + 1] = {"name": "P%d" % (index + 1), "token": "t%d" % index,
				"character": characters[index] if index < characters.size() else "ching"}
	sim.start(roster, 1234)
	run(Rules.f(&"match.ready_s") + 0.1)
	sim.events.clear()


func p(peer: int) -> SimPlayer:
	return sim.players[peer]


func run(seconds: float) -> void:
	for tick: int in ceili(seconds / DT - 0.001):
		sim.step(DT)


func place(peer: int, at: Vector3) -> void:
	p(peer).pos = at
	p(peer).history.clear()


## An empty town, so that every house in the test was put there on purpose.
func clear_houses() -> void:
	sim.houses.clear()
	sim.house_notes.clear()
	sim.golden.clear()


func stand(slot: int, lot: int, kind: String, floors: int) -> int:
	var place_at: Dictionary = sim.layout.lot(slot, lot)
	var id: int = Houses.add(sim, kind, floors, place_at["pos"])
	sim.houses[id].merge({"at": Houses.LOT, "slot": slot, "lot": lot, "yaw": place_at["yaw"]}, true)
	return id


func carry(peer: int, kind: String = "donut", floors: int = 1) -> int:
	var id: int = Houses.add(sim, kind, floors, p(peer).pos)
	Houses.hold(sim, p(peer), id)
	return id


## A person standing in front of a house.
func visit(peer: int, house: int) -> void:
	var at: Vector3 = sim.houses[house]["pos"]
	var middle: Vector3 = sim.layout.streets[sim.houses[house].get("slot", 0)]["middle"]
	place(peer, at + (middle - at).normalized() * 2.2)


func events_of(type: String) -> Array:
	return sim.events.filter(func(event: Dictionary) -> bool: return event["type"] == type)


func count_events(type: String) -> int:
	return events_of(type).size()
