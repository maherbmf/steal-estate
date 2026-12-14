# Scripted player for network tests. It sees only what this machine's player sees, walks the real
# character along real paths and sends the same requests as a human. Test-only, never exported.
extends RefCounted

var view: MatchView
var session: ClientSession
var _path: PackedVector3Array = PackedVector3Array()
var _goal: Vector3 = Vector3.INF
var _stuck: float = 0.0
var _last: Vector3 = Vector3.ZERO
var _asked: float = 0.0
var _target: int = 0


func setup(match_view: MatchView) -> void:
	view = match_view
	session = view.session


func stop() -> void:
	_goal = Vector3.INF
	view.player.input.clear()


## Call every physics tick. Returns true once within reach of the target.
func walk(to: Vector3, reach: float = 1.0) -> bool:
	var at: Vector3 = view.player.global_position
	var input: PlayerInput = view.player.input
	if TownLayout.flat_distance(at, to) <= reach:
		input.move = Vector2.ZERO
		return true
	if to.distance_to(_goal) > 1.0 or _path.is_empty():
		_goal = to
		_path = view.layout.path(at, to, false)
	while _path.size() > 1 and TownLayout.flat_distance(at, _path[0]) < 1.0:
		_path.remove_at(0)
	var way: Vector3 = TownLayout.flat(_path[0] - at).normalized()
	_stuck = _stuck + 1.0 / 60.0 if at.distance_to(_last) < 0.03 else 0.0
	_last = at
	if _stuck > 0.5:
		# Bumped into a house or a person: hop sideways and look for a new way.
		_stuck = 0.0
		_path.clear()
		input.jump_pressed = true
		way = way.rotated(Vector3.UP, randf_range(-1.6, 1.6))
	view.camera.yaw = atan2(-way.x, -way.z)
	view.controls.set_physics_process(false)
	input.yaw = view.camera.yaw
	input.move = Vector2(0, 1)
	return false


func carrying() -> int:
	return int(session.me().get("carrying", 0))


func where(id: int) -> Vector3:
	var house: Dictionary = session.state["houses"].get(id, {})
	match str(house.get("at", "")):
		Houses.HELD:
			return view.position_of(house["by"])
		Houses.WATER:
			return Houses.water_point(house, session.time)
		"":
			return Vector3.INF
	return house["pos"]


## Fetches houses and brings them home, and robs a rival when asked to. Call every tick.
func play(rob: bool = false) -> void:
	var slot: int = view.my_slot()
	if session.time < _asked:
		return
	if session.me()["down"] > session.time:
		stop()
		return
	if carrying() != 0:
		var lot: Vector3 = view.layout.on_street(slot, view.layout.gate_r + 6.0, 0.0)
		for index: int in Rules.i(&"houses.lots"):
			if not session.state["houses"].values().any(func(house: Dictionary) -> bool:
					return house.get("slot", -1) == slot and house.get("lot", -1) == index and house["at"] == Houses.LOT):
				lot = view.layout.lot(slot, index)["pos"]
				break
		if walk(lot, 2.4):
			session.request("put", {})
			_asked = session.time + 0.4
		return
	if not session.me()["action"].is_empty():
		return
	var houses: Dictionary = session.state["houses"]
	if not houses.has(_target) or not _wanted(houses[_target], rob):
		_target = 0
		var best: float = INF
		for id: int in houses:
			if _wanted(houses[id], rob):
				var gap: float = TownLayout.flat_distance(view.player.global_position, where(id))
				if gap < best:
					best = gap
					_target = id
	if _target == 0:
		stop()
	elif walk(where(_target), 2.5):
		session.send_move(view.player.global_position, view.camera.yaw)
		session.request("grab", {"house": _target})
		_asked = session.time + 0.5


func _wanted(house: Dictionary, rob: bool) -> bool:
	if rob:
		return house["at"] == Houses.LOT and house["slot"] != view.my_slot()
	return house["at"] == Houses.GROUND
