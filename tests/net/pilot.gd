# Scripted player for network tests: walks by path-finding and uses the same input and
# requests as a human. Test-only, never exported, never a game feature.
extends RefCounted

const CELL: float = 1.5

var view: MatchView
var session: ClientSession
var _grid: AStarGrid2D
var _path: PackedVector2Array = PackedVector2Array()
var _goal: Vector3 = Vector3.INF


func setup(match_view: MatchView) -> void:
	view = match_view
	session = view.session
	var layout: CityLayout = view.layout
	var half: int = int(layout.n("bound_half") / CELL)
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(-half, -half, half * 2 + 1, half * 2 + 1)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var solids: Array[AABB] = layout.solids()
	for x: int in range(-half, half + 1):
		for z: int in range(-half, half + 1):
			var at: Vector3 = Vector3(x * CELL, 1.0, z * CELL)
			var blocked: bool = layout.in_water(at) or not layout.in_bounds(at)
			for box: AABB in solids:
				blocked = blocked or box.grow(0.7).has_point(at)
			for near: Vector3 in [Vector3(0.6, 0, 0.6), Vector3(-0.6, 0, -0.6), Vector3(0.6, 0, -0.6),
					Vector3(-0.6, 0, 0.6)]:
				blocked = blocked or layout.in_water(at + near)
			for vault: Vector3 in view.player.limits.closed_vaults:
				blocked = blocked or CityLayout.flat_distance(at, vault) < layout.n("vault_zone_m") + 0.5
			_grid.set_point_solid(Vector2i(x, z), blocked)


func stop() -> void:
	_goal = Vector3.INF
	view.player.input.clear()


## Call every physics tick. Returns true once within reach of the target.
func walk(to: Vector3, reach: float = 1.0, sprint: bool = true) -> bool:
	var at: Vector3 = view.player.global_position
	if CityLayout.flat_distance(at, to) <= reach:
		view.player.input.move = Vector2.ZERO
		return true
	if to.distance_to(_goal) > 1.0 or _path.is_empty():
		_goal = to
		_path = _grid.get_point_path(_cell(at), _cell(to), true)
		if _path.size() > 1:
			_path.remove_at(0)
	while _path.size() > 1 and Vector2(at.x, at.z).distance_to(_path[0]) < 1.0:
		_path.remove_at(0)
	var next: Vector2 = _path[0] if _path.size() > 1 else Vector2(to.x, to.z)
	var direction: Vector2 = (next - Vector2(at.x, at.z)).normalized()
	view.camera.yaw = atan2(-direction.x, -direction.y)
	view.controls.set_physics_process(false)
	view.player.input.yaw = view.camera.yaw
	view.player.input.move = Vector2(0, 1)
	view.player.input.sprint = sprint
	return false


func _cell(at: Vector3) -> Vector2i:
	var cell: Vector2i = Vector2i(roundi(at.x / CELL), roundi(at.z / CELL))
	cell = cell.clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
	if not _grid.is_point_solid(cell):
		return cell
	for ring: int in range(1, 6):
		for x: int in range(-ring, ring + 1):
			for z: int in range(-ring, ring + 1):
				var other: Vector2i = cell + Vector2i(x, z)
				if _grid.is_in_boundsv(other) and not _grid.is_point_solid(other):
					return other
	return cell
