# Every city, at every player count: same counts, dry reachable doors, usable vaults and zip lines.
extends TestCase

## Walking grid step, metres.
const CELL: float = 1.0


func test_counts_match_across_cities() -> void:
	var expected: Dictionary = {2: 4, 3: 6, 4: 6, 5: 8, 6: 8}
	for city: String in CityLayout.CITIES:
		for players: int in expected:
			var layout: CityLayout = CityLayout.create(players, city)
			var where: String = "%s for %d" % [city, players]
			equal(layout.city_id, city, "city id " + where)
			equal(layout.streets.size(), expected[players], "streets " + where)
			equal(layout.buildings.size(), expected[players] * 3, "buildings " + where)
			equal(layout.vaults.size(), players, "vaults " + where)
			equal(layout.ziplines.size(), expected[players] / 2, "zip lines " + where)


func test_unknown_city_falls_back() -> void:
	equal(CityLayout.create(2, "nowhere").city_id, CityLayout.DEFAULT_CITY, "fallback")


func test_vaults_are_fair_and_clear() -> void:
	for city: String in CityLayout.CITIES:
		for players: int in range(2, 7):
			var layout: CityLayout = CityLayout.create(players, city)
			var first: float = Vector2(layout.vaults[0].x, layout.vaults[0].z).length()
			for vault: Vector3 in layout.vaults:
				near(Vector2(vault.x, vault.z).length(), first, 0.5, "%s: same walk to the plaza" % city)
				check(layout.in_bounds(vault), "%s %d: vault out of bounds %s" % [city, players, vault])
				for box: AABB in layout.solids():
					var gap: float = Vector2(maxf(maxf(box.position.x - vault.x, vault.x - box.end.x), 0.0),
							maxf(maxf(box.position.z - vault.z, vault.z - box.end.z), 0.0)).length()
					check(gap >= layout.n("vault_zone_m") - 0.1, "%s %d: vault %s hits %s" % [city, players, vault, box])


func test_every_door_and_zip_end_is_reachable() -> void:
	for city: String in CityLayout.CITIES:
		for players: int in range(2, 7):
			var layout: CityLayout = CityLayout.create(players, city)
			var where: String = "%s %d" % [city, players]
			var solids: Array[AABB] = layout.solids()
			var overlapping: bool = false
			for index: int in solids.size():
				for other: int in range(index + 1, solids.size()):
					overlapping = overlapping or solids[index].grow(-0.01).intersects(solids[other].grow(-0.01))
			check(not overlapping, "solids overlap " + where)
			var reached: Dictionary = _walk(layout, solids, layout.vaults[0])
			var goals: Dictionary = {}
			for id: String in layout.buildings:
				goals[id] = layout.buildings[id]["door"]
			for index: int in layout.vaults.size():
				goals["vault %d" % index] = layout.vaults[index]
			for index: int in layout.ziplines.size():
				goals["zip start %d" % index] = layout.ziplines[index]["from"]
				goals["zip end %d" % index] = layout.ziplines[index]["to"]
			for goal: String in goals:
				var spot: Vector3 = goals[goal]
				check(layout.in_bounds(spot), "%s: %s out of bounds" % [where, goal])
				check(not layout.in_water(spot), "%s: %s in water" % [where, goal])
				check(reached.has(Vector2i(roundi(spot.x / CELL), roundi(spot.z / CELL))),
						"%s: %s cannot be walked to" % [where, goal])


## Flood fill over dry, open ground.
func _walk(layout: CityLayout, solids: Array[AABB], start: Vector3) -> Dictionary:
	var first: Vector2i = Vector2i(roundi(start.x / CELL), roundi(start.z / CELL))
	var seen: Dictionary = {first: true}
	var open: Array[Vector2i] = [first]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if seen.has(next):
				continue
			var at: Vector3 = Vector3(next.x * CELL, 1.0, next.y * CELL)
			if not layout.in_bounds(at) or layout.in_water(at):
				continue
			var blocked: bool = false
			for box: AABB in solids:
				blocked = blocked or box.has_point(at)
			if not blocked:
				seen[next] = true
				open.append(next)
	return seen
