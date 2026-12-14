# The shape of the town: a round Square with a moat, a ring road and one short street per player,
# all facing in. Pure numbers, the same on every machine; the 3D town is built from it.
# Angles: 0 is +X. A "street frame" has u = metres from the middle, v = metres to the side.
class_name TownLayout
extends RefCounted

const SQUARE_R: float = 15.0
const MOAT_R: float = 19.5
const WATER_Y: float = -1.1
const BRIDGE_HALF: float = 2.6
const STREET_HALF: float = 7.8
const LOT_SIDE: float = 5.9
## Lots start this far past the gate and repeat every LOT_STEP.
const LOT_FIRST: float = 4.2
const LOT_STEP: float = 6.4
const STREET_LENGTH: float = 21.5
const ALLEY_HALF: float = 1.7
const ALLEY_U: float = LOT_FIRST + LOT_STEP * 1.5
const ROW_DEPTH: float = 5.0
const PILLAR: float = 3.9
const PILLAR_HALF: float = 0.8
## Side of a square in the wall index.
const CELL: float = 4.0

var count: int = 4
var gate_r: float = 29.0
var edge_r: float = 60.0
## Each {angle, out, side, gate, middle, lots: [{pos, yaw}]}.
var streets: Array[Dictionary] = []
## Blocks between streets: each {angle, out, garden} around a shared back garden.
var wedges: Array[Dictionary] = []
var mailboxes: Array[Vector3] = []
## Every wall box: {to_local: Transform3D, half: Vector3, at: Transform3D}.
var solids: Array[Dictionary] = []
## Rows of town houses to draw: {from, to, out} where out is the way the fronts look.
var rows: Array[Dictionary] = []
## Hedges round the back gardens: {from, to}.
var hedges: Array[Dictionary] = []
## Low arches over the alleys that a three-floor house cannot pass: {pos, yaw}.
var arches: Array[Dictionary] = []

## Square of the map -> walls that reach into it.
var _cells: Dictionary = {}
var _graph: AStar3D
## Graph points under a low arch.
var _low: Dictionary = {}


static func create(players: int) -> TownLayout:
	var layout: TownLayout = TownLayout.new()
	layout.count = clampi(players, 2, 6)
	layout.gate_r = 33.0 if layout.count >= 6 else 29.0
	layout.edge_r = layout.gate_r + STREET_LENGTH + 3.0
	layout._build()
	return layout


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func flat(at: Vector3) -> Vector3:
	return Vector3(at.x, 0.0, at.z)


## Where a player starts: on the Square side of their own gate, with the whole town in view.
func start_point(slot: int) -> Vector3:
	return on_street(slot, gate_r - 5.5, 0.0)


## A point given in the frame of a street.
func on_street(slot: int, u: float, v: float) -> Vector3:
	var street: Dictionary = streets[slot]
	return (street["out"] as Vector3) * u + (street["side"] as Vector3) * v


## The other way round: x = u, y = v.
func street_frame(slot: int, at: Vector3) -> Vector2:
	var street: Dictionary = streets[slot]
	return Vector2(at.dot(street["out"]), at.dot(street["side"]))


func lot(slot: int, index: int) -> Dictionary:
	return streets[slot]["lots"][index]


## Which street a point stands on, or -1.
func street_at(at: Vector3) -> int:
	for slot: int in count:
		var frame: Vector2 = street_frame(slot, at)
		if frame.x > gate_r - 1.0 and frame.x < gate_r + STREET_LENGTH + 1.0 and absf(frame.y) < STREET_HALF:
			return slot
	return -1


func in_water(at: Vector3) -> bool:
	var radius: float = Vector2(at.x, at.z).length()
	if radius <= SQUARE_R or radius >= MOAT_R:
		return false
	return not on_bridge(at)


func on_bridge(at: Vector3) -> bool:
	for slot: int in count:
		var frame: Vector2 = street_frame(slot, at)
		if frame.x > 0.0 and absf(frame.y) <= BRIDGE_HALF:
			return true
	return false


func in_bounds(at: Vector3) -> bool:
	return Vector2(at.x, at.z).length() <= edge_r


func is_solid(at: Vector3, grow: float = 0.45) -> bool:
	var point: Vector3 = Vector3(at.x, 1.0, at.z)
	var near: Variant = _cells.get(Vector2i(floori(at.x / CELL), floori(at.z / CELL)))
	if near == null:
		return false
	for box: Dictionary in near:
		var local: Vector3 = (box["to_local"] as Transform3D) * point
		var half: Vector3 = box["half"]
		if absf(local.x) <= half.x + grow and absf(local.z) <= half.z + grow:
			return true
	return false


## Somewhere a person can stand (water counts: they swim).
func is_open(at: Vector3, grow: float = 0.45) -> bool:
	return in_bounds(at) and not is_solid(at, grow)


## The furthest open point on the straight way from one place to another.
func slide_to(from: Vector3, to: Vector3, grow: float = 0.9) -> Vector3:
	var best: Vector3 = flat(from)
	var steps: int = maxi(ceili(flat_distance(from, to) / 0.4), 1)
	for step: int in range(1, steps + 1):
		var at: Vector3 = flat(from.lerp(to, float(step) / steps))
		if not is_open(at, grow):
			break
		best = at
	return best


## How far along from..to the first wall or the ground is, 0..1; 1 when nothing is in the way.
func wall_at(from: Vector3, to: Vector3) -> float:
	var length: float = from.distance_to(to)
	if length < 0.01:
		return 1.0
	var best: float = 1.0
	for box: Dictionary in solids:
		var to_local: Transform3D = box["to_local"]
		var half: Vector3 = box["half"]
		var hit: Variant = AABB(-half, half * 2.0).intersects_segment(to_local * from, to_local * to)
		if hit != null:
			best = minf(best, (to_local * from).distance_to(hit) / length)
	if to.y < 0.0 and from.y > 0.0:
		best = minf(best, from.y / (from.y - to.y))
	return best


func clear_between(from: Vector3, to: Vector3) -> bool:
	return wall_at(flat(from) + Vector3.UP, flat(to) + Vector3.UP) >= 1.0


func _build() -> void:
	for slot: int in count:
		# Street 0 points towards +Z, so the default camera looks at the Square.
		var angle: float = PI * 0.5 + TAU * slot / count
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var side: Vector3 = Vector3(-sin(angle), 0, cos(angle))
		var lots: Array[Dictionary] = []
		for index: int in 6:
			var v: float = LOT_SIDE if index % 2 == 0 else -LOT_SIDE
			var u: float = gate_r + LOT_FIRST + LOT_STEP * floorf(index / 2.0)
			var front: Vector3 = side * -signf(v)
			# Models look towards +Z.
			lots.append({"pos": out * u + side * v, "yaw": atan2(front.x, front.z)})
		streets.append({"angle": angle, "out": out, "side": side, "gate": out * (gate_r + 1.5),
				"middle": out * (gate_r + STREET_LENGTH * 0.5), "lots": lots})
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid(Vector3(sx * PILLAR, 0, sz * PILLAR), 0.0, Vector3(PILLAR_HALF, 5.0, PILLAR_HALF))
	for index: int in count:
		_wedge(index)
		_street_end(index)
	var boxes: int = maxi(4, count)
	for index: int in boxes:
		var turn: float = float(streets[0]["angle"]) + TAU * (index + 0.5) / boxes
		mailboxes.append(Vector3(cos(turn), 0, sin(turn)) * (gate_r - 1.6))


## The block between street `index` and the next: house rows round a shared back garden, with an
## arch from each street and an opening to the ring road.
func _wedge(index: int) -> void:
	var left: Dictionary = streets[index]
	var right: Dictionary = streets[(index + 1) % count]
	var half: float = PI / count
	var middle: float = float(left["angle"]) + half
	var alley_r: float = gate_r + ALLEY_U
	var out: Vector3 = Vector3(cos(middle), 0, sin(middle))
	wedges.append({"angle": middle, "out": out, "garden": out * (gate_r + 10.0)})
	for pair: Array in [[left, left["side"]], [right, -(right["side"] as Vector3)]]:
		var along: Vector3 = (pair[0] as Dictionary)["out"]
		var face: Vector3 = pair[1]
		var base: Vector3 = face * (STREET_HALF + ROW_DEPTH * 0.5)
		_row(base + along * (gate_r + 0.2), base + along * (alley_r - ALLEY_HALF), -face)
		_row(base + along * (alley_r + ALLEY_HALF), base + along * (gate_r + STREET_LENGTH), -face)
		arches.append({"pos": along * alley_r + face * (STREET_HALF + ROW_DEPTH * 0.5),
				"yaw": atan2(face.x, face.z)})
	# Fronts round the ring road.
	var ring: float = gate_r + ROW_DEPTH * 0.5 + 0.2
	var first: float = (ALLEY_HALF + 0.4) / ring
	var last: float = half - asin((STREET_HALF + ROW_DEPTH - 1.0) / ring)
	for way: float in [-1.0, 1.0]:
		_arc(middle, way * first, way * last, ring, 10.0, func(a: Vector3, b: Vector3) -> void:
			_row(a, b, -((a + b) * 0.5).normalized()))
	# The hedge that closes the garden at the back.
	var back: float = gate_r + ALLEY_U + 5.5
	var wide: float = half - asin((STREET_HALF + 1.0) / back)
	_arc(middle, -wide, wide, back, 6.0, func(a: Vector3, b: Vector3) -> void:
		hedges.append({"from": a, "to": b})
		var way: Vector3 = (b - a).normalized()
		_solid((a + b) * 0.5, atan2(-way.z, way.x), Vector3(a.distance_to(b) * 0.5 + 0.3, 1.6, 0.7)))


func _street_end(slot: int) -> void:
	var street: Dictionary = streets[slot]
	var out: Vector3 = street["out"]
	var side: Vector3 = street["side"]
	var at: Vector3 = out * (gate_r + STREET_LENGTH + ROW_DEPTH * 0.5 - 0.2)
	_row(at - side * (STREET_HALF + ROW_DEPTH), at + side * (STREET_HALF + ROW_DEPTH), -out)


## Splits an arc into straight pieces and hands each to `piece`.
func _arc(middle: float, from: float, to: float, radius: float, longest: float, piece: Callable) -> void:
	var steps: int = maxi(ceili(absf(to - from) * radius / longest), 1)
	for step: int in steps:
		var a: float = middle + lerpf(from, to, float(step) / steps)
		var b: float = middle + lerpf(from, to, float(step + 1) / steps)
		piece.call(Vector3(cos(a), 0, sin(a)) * radius, Vector3(cos(b), 0, sin(b)) * radius)


func _row(from: Vector3, to: Vector3, out: Vector3) -> void:
	var length: float = from.distance_to(to)
	if length < 1.5:
		return
	rows.append({"from": from, "to": to, "out": out})
	_solid((from + to) * 0.5, atan2(out.x, out.z), Vector3(length * 0.5, 5.0, ROW_DEPTH * 0.5))


func _solid(at: Vector3, yaw: float, half: Vector3) -> void:
	var place: Transform3D = Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * half.y)
	var box: Dictionary = {"at": place, "to_local": place.affine_inverse(), "half": half}
	solids.append(box)
	# Every cell the box could touch, with room for the widest `grow` anybody asks for.
	var reach: Vector3 = (place.basis * Vector3(half.x, 0, half.z)).abs().max(
			(place.basis * Vector3(half.x, 0, -half.z)).abs()) + Vector3.ONE * 1.5
	for x: int in range(floori((at.x - reach.x) / CELL), floori((at.x + reach.x) / CELL) + 1):
		for z: int in range(floori((at.z - reach.z) / CELL), floori((at.z + reach.z) / CELL) + 1):
			var cell: Vector2i = Vector2i(x, z)
			if not _cells.has(cell):
				_cells[cell] = []
			_cells[cell].append(box)


## Walking directions round walls and over bridges, for test players. Straight when nothing is in
## the way. `tall` avoids the low arches.
func path(from: Vector3, to: Vector3, tall: bool = false) -> PackedVector3Array:
	if _walkable(from, to):
		return PackedVector3Array([flat(to)])
	if _graph == null:
		_make_graph()
	var start: int = _nearest(from)
	var goal: int = _nearest(to)
	for id: int in _graph.get_point_ids():
		_graph.set_point_disabled(id, tall and _low.has(id))
	var way: PackedVector3Array = _graph.get_point_path(start, goal, true)
	# Skip corners that can be cut.
	while way.size() > 1 and _walkable(from, way[1]):
		way.remove_at(0)
	way.append(flat(to))
	return way


func _walkable(from: Vector3, to: Vector3) -> bool:
	var length: float = flat_distance(from, to)
	var steps: int = maxi(ceili(length / 0.9), 1)
	for step: int in range(1, steps + 1):
		var at: Vector3 = from.lerp(to, float(step) / steps)
		if in_water(at) or (step < steps and is_solid(at, 0.55)):
			return false
	return true


func _nearest(at: Vector3) -> int:
	var best: int = -1
	var close: float = INF
	for id: int in _graph.get_point_ids():
		var node: Vector3 = _graph.get_point_position(id)
		var distance: float = flat_distance(at, node)
		if distance < close - 0.01 and (distance < 2.0 or _walkable(at, node)):
			close = distance
			best = id
	return best if best >= 0 else _graph.get_closest_point(flat(at))


func _make_graph() -> void:
	_graph = AStar3D.new()
	_low = {}
	for slot: int in count:
		for u: float in [8.5, SQUARE_R - 1.0, MOAT_R + 1.2, gate_r - 1.0, gate_r + LOT_FIRST + LOT_STEP * 0.5,
				gate_r + ALLEY_U, gate_r + STREET_LENGTH - 2.0]:
			_node(on_street(slot, u, 0.0))
		for side: float in [-1.0, 1.0]:
			_node(on_street(slot, gate_r + ALLEY_U, side * (STREET_HALF - 1.2)))
			_node(on_street(slot, gate_r + ALLEY_U, side * (STREET_HALF + ROW_DEPTH * 0.5)), true)
			_node(on_street(slot, gate_r + ALLEY_U, side * (STREET_HALF + ROW_DEPTH + 1.2)))
	for step: int in 24:
		var turn: float = TAU * step / 24.0
		_node(Vector3(cos(turn), 0, sin(turn)) * 24.0)
		_node(Vector3(cos(turn), 0, sin(turn)) * 9.0)
	for wedge: Dictionary in wedges:
		_node((wedge["out"] as Vector3) * (gate_r - 1.0))
		_node((wedge["out"] as Vector3) * (gate_r + ROW_DEPTH + 1.6))
		for turn: float in [-0.66, -0.33, 0.0, 0.33, 0.66]:
			var angle: float = float(wedge["angle"]) + turn * PI / count
			_node(Vector3(cos(angle), 0, sin(angle)) * (gate_r + 10.5))
	for a: int in _graph.get_point_ids():
		for b: int in _graph.get_point_ids():
			if b > a:
				var from: Vector3 = _graph.get_point_position(a)
				var to: Vector3 = _graph.get_point_position(b)
				if flat_distance(from, to) < 24.0 and _walkable(from, to):
					_graph.connect_points(a, b)


func _node(at: Vector3, low: bool = false) -> void:
	if is_solid(at, 0.4) or in_water(at):
		return
	var id: int = _graph.get_available_point_id()
	_graph.add_point(id, flat(at))
	if low:
		_low[id] = true
