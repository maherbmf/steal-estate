# The city file: 3 buildings per street, vaults for every player count, fair distances.
extends TestCase


func test_street_counts_and_tiers_per_player_count() -> void:
	for entry: Array in [[2, 4, {"low": 2, "mid": 1, "high": 1}], [3, 6, {"low": 2, "mid": 2, "high": 2}],
			[4, 6, {"low": 2, "mid": 2, "high": 2}], [5, 8, {"low": 3, "mid": 3, "high": 2}],
			[6, 8, {"low": 3, "mid": 3, "high": 2}]]:
		var layout: CityLayout = CityLayout.create(entry[0])
		equal(layout.streets.size(), entry[1], "streets for %d players" % entry[0])
		equal(layout.buildings.size(), entry[1] * 3, "buildings for %d players" % entry[0])
		var tiers: Dictionary = {"low": 0, "mid": 0, "high": 0}
		for id: String in layout.streets:
			tiers[layout.streets[id]["tier"]] += 1
		equal(tiers, entry[2], "tier mix for %d players" % entry[0])


func test_vaults_fit_every_count() -> void:
	for players: int in range(2, 7):
		var layout: CityLayout = CityLayout.create(players)
		equal(layout.vaults.size(), players, "one vault each")
		for vault: Vector3 in layout.vaults:
			near(Vector2(vault.x, vault.z).length(), 68.0, 0.5, "same distance from the plaza")
			check(layout.in_bounds(vault), "vault inside the walls (%d players) %s" % [players, vault])
			for id: String in layout.buildings:
				var centre: Vector3 = layout.buildings[id]["center"]
				var gap: float = Vector2(maxf(absf(vault.x - centre.x) - 5.0, 0.0),
						maxf(absf(vault.z - centre.z) - 5.0, 0.0)).length()
				check(gap >= 7.9, "vault %s overlaps %s" % [vault, id])


func test_buildings_do_not_overlap_and_doors_are_clear() -> void:
	var layout: CityLayout = CityLayout.create(6)
	var solids: Array[AABB] = layout.solids()
	for index: int in solids.size():
		for other: int in range(index + 1, solids.size()):
			check(not solids[index].grow(-0.01).intersects(solids[other].grow(-0.01)),
					"solids overlap: %s %s" % [solids[index], solids[other]])
	for id: String in layout.buildings:
		var spot: Vector3 = layout.buildings[id]["door"]
		check(not layout.in_water(spot), "door in water " + id)
		for box: AABB in solids:
			check(not box.has_point(spot + Vector3.UP), "door inside a building " + id)


func test_water_and_bridges() -> void:
	var layout: CityLayout = CityLayout.create(6)
	check(layout.in_water(Vector3(10, 0, 20)), "moat is water")
	check(not layout.in_water(Vector3(0, 0, 20)), "bridge is dry")
	check(not layout.in_water(Vector3(20, 0, 0)), "east bridge is dry")
	check(not layout.in_water(Vector3(5, 0, 5)), "island is dry")
	check(not layout.in_water(Vector3(40, 0, 40)), "blocks are dry")
