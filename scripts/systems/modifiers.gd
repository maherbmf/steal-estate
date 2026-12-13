# Match modifiers (spec 4.13): which one a match gets, and the few things a rule number alone
# cannot do (timed tax, glue puddles). Host only; the number overrides live in Rules.
extends RefCounted


## "random" picks one, an id picks that one, anything else is none. Uses its own generator so
## switching modifiers on or off does not change the cards a seed deals.
static func choose(wanted: String, seed_value: int) -> String:
	var ids: Array[String] = Rules.modifier_ids()
	if wanted != "random":
		return wanted if ids.has(wanted) else ""
	if ids.is_empty():
		return ""
	var picker: RandomNumberGenerator = RandomNumberGenerator.new()
	picker.seed = hash(seed_value)
	return ids[picker.randi_range(0, ids.size() - 1)]


## Seconds into the main phase before the first timed happening; 0 if there is none.
static func first_wait(id: String) -> float:
	var data: Dictionary = Rules.modifier_data(id)
	return float(data.get("tax_every_s", data.get("trap_every_s", 0.0)))


static func tick(sim: MatchSim) -> void:
	if sim.modifier.is_empty() or sim.now < sim.next_event_at or sim.phase == MatchSim.Phase.SUDDEN:
		return
	var data: Dictionary = Rules.modifier_data(sim.modifier)
	var wait: float = first_wait(sim.modifier)
	if wait <= 0.0:
		sim.next_event_at = INF
		return
	sim.next_event_at = sim.now + wait
	if data.has("tax_every_s"):
		Gadgets.tax_day(sim, null)
	else:
		_puddle(sim)


## A glue puddle nobody owns, in front of a random door.
static func _puddle(sim: MatchSim) -> void:
	var doors: Array = sim.layout.buildings.keys()
	var door: Vector3 = sim.layout.buildings[doors[sim.rng.randi_range(0, doors.size() - 1)]]["door"]
	var at: Vector3 = Vector3(door.x + sim.rng.randf_range(-1.5, 1.5), 0,
			door.z + sim.rng.randf_range(-1.5, 1.5))
	sim.traps[sim.new_id()] = {"owner": 0, "pos": at, "expires": sim.now + Rules.f(&"glue_trap.life_s"),
			"kind": "glue", "armed_at": sim.now + 1.0}
