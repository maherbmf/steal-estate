# Turns data/cities/<id>.json into positions for a given player count. Pure data and geometry,
# identical on every machine, used by the host's rules and by the world builder.
class_name CityLayout
extends RefCounted

const DEFAULT_CITY: String = "cartoon_downtown"
## Every city that can be picked, in unlock order. Each has data/cities/<id>.json.
const CITIES: Array[String] = ["cartoon_downtown", "tabletop_town"]

var city_id: String = DEFAULT_CITY

var data: Dictionary
var player_count: int = 2
## Street id -> street definition, enabled streets only.
var streets: Dictionary = {}
## Building id ("mint:0") -> {id, street, index, center, size, door, face}.
var buildings: Dictionary = {}
var vaults: Array[Vector3] = []
var ladders: Array[Vector3] = []
## Each {from, to} at street level, one per enabled block.
var ziplines: Array[Dictionary] = []


## The one entry point. An unknown id falls back to the default city.
static func create(players: int, id: String = DEFAULT_CITY) -> CityLayout:
	var layout: CityLayout = CityLayout.new()
	layout.city_id = id if CITIES.has(id) else DEFAULT_CITY
	layout.data = JSON.parse_string(FileAccess.get_file_as_string("res://data/cities/%s.json" % layout.city_id))
	layout.player_count = clampi(players, 2, 6)
	layout._build()
	return layout


func n(key: String) -> float:
	return float(data[key])


func canal_outer() -> float:
	return n("island_half") + n("moat_width")


## True where there is water (the moat minus the four bridges).
func in_water(at: Vector3) -> bool:
	var reach: float = maxf(absf(at.x), absf(at.z))
	if reach <= n("island_half") or reach >= canal_outer():
		return false
	var half_bridge: float = n("bridge_width") * 0.5
	return absf(at.x) > half_bridge and absf(at.z) > half_bridge


func z_max() -> float:
	return n("two_player_z_max") if player_count <= 2 else n("bound_half")


## Quadrants that are walled off at this player count.
func blocked_quadrants() -> Array[Vector2]:
	var found: Array[Vector2] = []
	if player_count >= 3 and player_count <= 4:
		found.append(Vector2(-1, 1))
	return found


## A walled-off quadrant starts this far from the middle, just past the canal.
func blocked_from() -> float:
	return canal_outer() + 3.0


func in_bounds(at: Vector3) -> bool:
	var half: float = n("bound_half")
	if absf(at.x) > half or at.z < -half or at.z > z_max():
		return false
	for quadrant: Vector2 in blocked_quadrants():
		if at.x * quadrant.x > blocked_from() and at.z * quadrant.y > blocked_from():
			return false
	return true


## The door of the nearest building within reach, or "" if none.
func building_near(at: Vector3, reach: float) -> String:
	var best: String = ""
	var best_m: float = reach
	for id: String in buildings:
		var distance: float = flat_distance(at, buildings[id]["door"])
		if distance <= best_m:
			best = id
			best_m = distance
	return best


## True inside the boundary of a street (any of its buildings plus a margin).
func on_street(at: Vector3, street: String) -> bool:
	var margin: float = n("boundary_margin_m")
	for index: int in 3:
		var building: Dictionary = buildings[street + ":" + str(index)]
		var half: Vector3 = (building["size"] as Vector3) * 0.5
		var offset: Vector3 = at - (building["center"] as Vector3)
		if absf(offset.x) <= half.x + margin and absf(offset.z) <= half.z + margin:
			return true
	return false


## Solid boxes that block sight, darts and grapples.
func solids() -> Array[AABB]:
	var found: Array[AABB] = []
	for id: String in buildings:
		var size: Vector3 = buildings[id]["size"]
		found.append(AABB((buildings[id]["center"] as Vector3) - size * 0.5, size))
	var tower: Dictionary = data["tower"]
	var side: float = tower["size"]
	found.append(AABB(Vector3(-side * 0.5, 0, -side * 0.5), Vector3(side, tower["height"], side)))
	return found


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _build() -> void:
	for street: Dictionary in data["streets"]:
		if player_count >= int(street["min_players"]):
			streets[street["id"]] = street
			_add_street(street)
	for slot: String in data["vaults_by_players"][str(player_count)]:
		var at: Array = data["vault_slots"][slot]
		vaults.append(Vector3(at[0], 0, at[1]))
	_add_ladders()
	var reach: Dictionary = data["zipline"]
	var blocks: Dictionary = {}
	for id: String in streets:
		blocks[streets[id]["block"]] = true
	for block: String in blocks:
		var sign: Vector2 = _quadrant(block)
		var from_m: float = reach["from_m"]
		var to_m: float = reach["to_m"]
		ziplines.append({"from": Vector3(sign.x * from_m, 0, sign.y * from_m),
				"to": Vector3(sign.x * to_m, 0, sign.y * to_m)})


static func _quadrant(block: String) -> Vector2:
	return Vector2(-1.0 if block.ends_with("l") else 1.0, -1.0 if block.begins_with("t") else 1.0)


func _add_street(street: Dictionary) -> void:
	var sign: Vector2 = _quadrant(street["block"])
	var toward: Vector2 = -sign # toward the plaza
	var centre: Vector2 = sign * n("block_center")
	var inner: bool = street["side"] == "inner"
	var width: float = n("building_size")
	var depth: float = width
	if data.has("footprint"):
		width = data["footprint"][0]
		depth = data["footprint"][1]
	var height: float = data["tier_height"][street["tier"]]
	for index: int in 3:
		var offset: Vector2
		var face: Vector2
		if data.has("pinwheel"):
			# Drawn for the top-left block, then turned a quarter for each block clockwise.
			var slot: Array = data["pinwheel"][street["side"]][index]
			offset = Vector2(slot[0], slot[1])
			face = Vector2(slot[2], slot[3])
			for turn: int in ["tl", "tr", "br", "bl"].find(street["block"]):
				offset = Vector2(-offset.y, offset.x)
				face = Vector2(-face.y, face.x)
		else:
			# Offsets and door directions, in "toward the plaza" coordinates.
			var offsets: Array = [[13, 13], [13, -4], [-4, 13]] if inner else [[-13, -13], [-13, 2], [2, -13]]
			var faces: Array = [[1, 0], [1, 0], [0, 1]] if inner else [[-1, 0], [-1, 0], [0, -1]]
			offset = Vector2(offsets[index][0], offsets[index][1]) * toward
			face = Vector2(faces[index][0], faces[index][1]) * toward
		var spot: Vector2 = centre + offset
		var id: String = street["id"] + ":" + str(index)
		buildings[id] = {"id": id, "street": street["id"], "index": index,
				"center": Vector3(spot.x, height * 0.5, spot.y),
				"size": Vector3(depth if face.x != 0.0 else width, height, width if face.x != 0.0 else depth),
				"width": width, "depth": depth,
				"face": Vector3(face.x, 0, face.y),
				"door": Vector3(spot.x, 0, spot.y) + Vector3(face.x, 0, face.y) * (depth * 0.5 + 0.9)}


func _add_ladders() -> void:
	for wall: float in [n("island_half") + 0.3, canal_outer() - 0.3]:
		var along: float = -wall + n("ladder_spacing_m") * 0.5
		while along < wall:
			if absf(along) > n("bridge_width"):
				for spot: Vector3 in [Vector3(along, 0, -wall), Vector3(along, 0, wall),
						Vector3(-wall, 0, along), Vector3(wall, 0, along)]:
					ladders.append(spot)
			along += n("ladder_spacing_m")
