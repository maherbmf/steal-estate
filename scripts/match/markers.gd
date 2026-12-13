# Everything loose in the world: cash, dropped Deeds, traps, smoke, crate, darts and drones.
class_name Markers
extends Node3D

const Props := preload("res://scripts/art/character_props.gd")
const Prop := preload("res://scripts/art/character_prop.gd")

var session: ClientSession
var _nodes: Dictionary = {}


func update(viewer: Vector3) -> void:
	var seen: Dictionary = {}
	var items: Dictionary = session.state.get("items", {})
	var board: Dictionary = session.state.get("board", {})
	for id: int in items.get("cash", {}):
		var cash: Dictionary = items["cash"][id]
		var at: Vector3 = (cash["pos"] as Vector3) + Vector3(0, -0.9 if cash["floating"] else 0.3, 0)
		_place(seen, "cash%d" % id, at, func() -> Node3D: return Props.cash(cash["amount"]))
	for id: int in items.get("traps", {}):
		var trap: Dictionary = items["traps"][id]
		var near: bool = CityLayout.flat_distance(viewer, trap["pos"]) <= Rules.f(&"glue_trap.visible_m")
		if trap["owner"] == session.my_id() or near:
			_place(seen, "trap%d" % id, (trap["pos"] as Vector3) + Vector3(0, 0.05, 0),
					func() -> Node3D: return _marbles() if trap.get("kind", "") == "marbles" else Props.glue())
	for id: int in items.get("smokes", {}):
		_place(seen, "smoke%d" % id, items["smokes"][id]["pos"] + Vector3(0, 1.5, 0),
				func() -> Node3D: return Props.smoke(Rules.f(&"smoke_bomb.radius_m")))
	for building: String in board.get("deeds", {}):
		var deed: Dictionary = board["deeds"][building]
		if deed["carrier"] == 0:
			var at: Vector3 = (deed["pos"] as Vector3) + Vector3(0, -0.8 if deed["floating"] else 0.6, 0)
			_place(seen, "deed" + building, at, func() -> Node3D: return Props.deed())
	var crate: Dictionary = board.get("crate", {})
	if not crate.is_empty():
		var landed: bool = crate["landed"]
		# The key changes on landing, which swaps the parachute crate for the grounded one.
		_place(seen, "crate_down" if landed else "crate_air", Drops.SPOT + Vector3(0, 0.5, 0),
				func() -> Node3D: return Props.crate(landed, Rules.f(&"drop.warning_s")))
		_place(seen, "beacon", Drops.SPOT + Vector3(0, 30, 0), func() -> Node3D: return Props.beacon())
	var index: int = 0
	for at: Vector3 in session.movers.get("darts", []):
		_fly(seen, "dart%d" % index, at, func() -> Node3D: return Props.dart())
		index += 1
	index = 0
	for at: Vector3 in session.movers.get("drones", []):
		_fly(seen, "drone%d" % index, at, func() -> Node3D: return Props.drone())
		index += 1
	for key: String in _nodes.keys():
		if not seen.has(key):
			(_nodes[key] as Node).queue_free()
			_nodes.erase(key)


func _place(seen: Dictionary, key: String, at: Vector3, make: Callable) -> Node3D:
	seen[key] = true
	if not _nodes.has(key):
		var node: Node3D = make.call()
		node.position = at
		add_child(node)
		_nodes[key] = node
	var placed: Node3D = _nodes[key]
	placed.position = at
	return placed


## A spill of glass marbles, in three sizes so it does not read as glue.
func _marbles() -> Node3D:
	var root: Node3D = Node3D.new()
	var colours: Array[Color] = [Tokens.SKY, Tokens.LOOT_GOLD, Tokens.PINK, Tokens.CASH_MINT]
	for index: int in 14:
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.09 + 0.025 * (index % 3)
		ball.height = ball.radius * 2.0
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = colours[index % colours.size()]
		material.roughness = 0.15
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = ball
		node.material_override = material
		var reach: float = 0.18 + 0.05 * index
		node.position = Vector3(cos(index * 2.4) * reach, ball.radius - 0.05, sin(index * 2.4) * reach)
		root.add_child(node)
	return root


## Like _place, for things in flight: they face the way they are going.
func _fly(seen: Dictionary, key: String, at: Vector3, make: Callable) -> void:
	var from: Vector3 = (_nodes[key] as Node3D).position if _nodes.has(key) else at
	var node: Node3D = _place(seen, key, at, make)
	var step: Vector3 = at - from
	var flat: float = Vector2(step.x, step.z).length()
	if flat > 0.02:
		node.rotation.y = atan2(-step.x, -step.z)
