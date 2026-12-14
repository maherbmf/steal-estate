extends TestCase


func test_every_size_is_walkable() -> void:
	for count: int in range(2, 7):
		var town: TownLayout = TownLayout.create(count)
		equal(town.streets.size(), count, "a street each")
		for slot: int in count:
			for index: int in 6:
				var lot: Vector3 = town.lot(slot, index)["pos"]
				check(town.is_open(lot, 1.3), "%d players: room for a house on lot %d.%d" % [count, slot, index])
				equal(town.street_at(lot), slot, "lot lies on its street")
				_check_path(town, Vector3(0, 0, 9), lot, false, "%d players, lot %d.%d" % [count, slot, index])
			var next: Vector3 = town.streets[(slot + 1) % count]["middle"]
			_check_path(town, town.streets[slot]["middle"], next, false, "%d players, next door" % count)
			_check_path(town, town.streets[slot]["middle"], next, true, "%d players, with a tower" % count)
		for box: Vector3 in town.mailboxes:
			check(town.is_open(box, 0.8) and town.street_at(box) == -1, "mailbox stands free")


func _check_path(town: TownLayout, from: Vector3, to: Vector3, tall: bool, what: String) -> void:
	var at: Vector3 = from
	for point: Vector3 in town.path(from, to, tall):
		check(town._walkable(at, point), "%s: blocked from %s to %s" % [what, at, point])
		at = point


func test_water() -> void:
	var town: TownLayout = TownLayout.create(4)
	check(not town.in_water(town.on_street(0, 17.0, 0.0)), "bridges are dry")
	check(town.in_water(town.on_street(0, 17.0, 6.0)), "beside them is wet")
	check(town.wall_at(Vector3(0, 1, 3.9), Vector3(10, 1, 3.9)) < 0.6, "pillars stop things")
	for arch: Dictionary in town.arches:
		check(town.is_open(arch["pos"], 0.7), "alleys are open to people")
