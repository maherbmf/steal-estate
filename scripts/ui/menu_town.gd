# The living town behind the main menu: sleeping, humming and sulking houses on a street, the four
# characters in front, a slow camera. Local, cosmetic.
extends Node3D

const Cosmetics := preload("res://scripts/meta/cosmetics.gd")
const Profile := preload("res://scripts/meta/profile.gd")

var _houses: Array[Dictionary] = []
var _crew: Array[Dictionary] = []
var _camera: Camera3D = Camera3D.new()
var _town: TownBuilder
var _time: float = 0.0
var _home: Vector3
var _out: Vector3


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var layout: TownLayout = TownLayout.create(4)
	_town = TownBuilder.create(layout)
	add_child(_town)
	for slot: int in layout.count:
		_town.set_owner_of(slot, Tokens.PLAYER_COLORS[slot], "")
	var light: Daylight = Daylight.new()
	add_child(light)
	light.set_look("dusk", 0.0)
	var kinds: Array = [["donut", 2, "sleep"], ["cactus", 1, "happy"], ["pizza", 3, "sleep"], ["fish", 1, "sleep"],
			["donut", 1, "happy"], ["fish", 2, "sleep"]]
	for index: int in kinds.size():
		var place: Dictionary = layout.lot(0, index)
		_house(kinds[index], place["pos"], place["yaw"], 1.3)
	_home = layout.on_street(0, layout.gate_r + 6.5, 0.0)
	_out = TownLayout.flat(_home).normalized()
	var side: Vector3 = _out.cross(Vector3.UP)
	var mine: String = str(Settings.get_value("player", "character", "oinkers"))
	var ids: Array = ["oinkers", "vaultie", "sackett", "ching"]
	ids.erase(mine)
	ids.push_front(mine)
	for index: int in ids.size():
		var made: Avatar = Avatar.new(ids[index], Tokens.PLAYER_COLORS[index])
		add_child(made)
		made.tag.visible = false
		var at: Vector3 = _home + _out * [1.2, 2.6, 2.4, 4.4][index] + side * [0.6, -1.7, 3.2, 1.5][index]
		made.position = at
		made.body.rotation.y = atan2(_out.x, _out.z) + [0.15, -0.25, 0.3, 0.0][index]
		if index == 0:
			Cosmetics.apply_character(made, Profile.look())
		_crew.append({"node": made, "floors": 0})
	# One of them is getting away with a screaming house.
	_crew[1]["floors"] = 1
	_crew[1]["house"] = _house(["pizza", 1, "scream"], Vector3.ZERO, 0.0, 1.0)
	_camera.fov = 48.0
	add_child(_camera)
	_camera.current = true


func _house(what: Array, at: Vector3, yaw: float, size: float) -> Node3D:
	var made: Node3D = ToyModels.make("%s_%d" % [what[0], what[1]])
	add_child(made)
	made.position = at + Vector3.UP * 0.12
	made.rotation.y = yaw
	made.scale = Vector3.ONE * size
	for mood: String in HouseView.MOODS:
		var face: Node3D = made.find_child(mood, true, false) as Node3D
		if face != null:
			face.visible = mood == what[2]
	_houses.append({"node": made, "size": size, "mood": what[2], "shift": randf() * 6.0})
	return made


func _process(delta: float) -> void:
	_time += delta
	for house: Dictionary in _houses:
		var node: Node3D = house["node"]
		var pace: float = 9.0 if house["mood"] == "scream" else (3.6 if house["mood"] == "happy" else 1.7)
		var breath: float = sin(_time * pace + float(house["shift"])) * 0.025
		node.scale = Vector3(1.0 - breath * 0.5, 1.0 + breath, 1.0 - breath * 0.5) * float(house["size"])
	for member: Dictionary in _crew:
		(member["node"] as Avatar).pose(member["floors"], false, false, false, delta)
	var thief: Dictionary = _crew[1]
	var carried: Node3D = thief["house"]
	carried.position = (thief["node"] as Node3D).position + Vector3.UP * (HouseView.head_of((thief["node"] as Avatar).character) + sin(_time * 5.0) * 0.03)
	carried.rotation = Vector3(0, (thief["node"] as Avatar).body.rotation.y + PI, sin(_time * 4.0) * 0.07)
	var side: Vector3 = _out.cross(Vector3.UP)
	var sway: float = sin(_time * 0.15)
	_camera.look_at_from_position(_home - _out * 6.4 + side * (-2.2 + sway * 0.8) + Vector3.UP * 3.0,
			_home + _out * 4.5 + side * (-2.6 + sway * 0.4) + Vector3.UP * 2.1)
