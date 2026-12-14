# Paper tags at the edge of the screen, or above the thing itself: your house on somebody's head, a
# house being pulled out of your street, and the way home while you carry one. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const EDGE: float = 96.0
const TAG: float = 78.0

var _taken: Array[Vector2] = []
var view: MatchView
var session: ClientSession

var _clock: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	_taken.clear()
	if session.me().is_empty() or view.camera == null or not view.actions.running():
		return
	var houses: Dictionary = session.state["houses"]
	var mine: int = view.my_slot()
	for id: int in session.mine.get("stolen", []):
		if view.houses.has(id) and houses.has(id) and houses[id].get("by", 0) != session.my_id():
			_point((view.houses[id] as Node3D).global_position + Vector3.UP * 2.0, Art.icon(houses[id]["kind"], Tokens.ALARM_RED), Tokens.ALARM_RED)
	var players: Dictionary = session.state["players"]
	for peer: int in players:
		var action: Dictionary = players[peer]["action"]
		if not action.is_empty() and action["rob"] and houses.get(action["house"], {}).get("slot", -1) == mine:
			_point((houses[action["house"]]["pos"] as Vector3) + Vector3.UP * 4.5, Art.icon("warn", Tokens.ALARM_RED), Tokens.ALARM_RED)
	if not view.lesson and session.me()["carrying"] != 0 and view.layout.street_at(view.me_at()) != mine:
		_point(view.layout.on_street(mine, view.layout.gate_r + 2.0, 0.0) + Vector3.UP * 7.5, Art.icon("house"),
				Tokens.INK)
	if view.goal != Vector3.INF:
		_point(view.goal + Vector3.UP * 5.0, Art.icon("flag"), Tokens.INK)
	for id: int in houses:
		if houses[id]["at"] == Houses.FALLING:
			_point(Vector3(0, 9.0, 0), Art.house(houses[id]["kind"], houses[id]["floors"]), Tokens.INK)


func _point(at: Vector3, picture: Texture2D, color: Color) -> void:
	var eye: Camera3D = view.camera.camera
	var behind: bool = eye.is_position_behind(at)
	var spot: Vector2 = eye.unproject_position(at)
	var middle: Vector2 = size * 0.5
	var off: Vector2 = spot - middle
	if behind:
		off = -off
		off = off.normalized() * size.length() if off.length() > 1.0 else Vector2.DOWN * size.y
	var room: Vector2 = middle - Vector2.ONE * EDGE
	var inside: bool = not behind and absf(off.x) < room.x and absf(off.y) < room.y
	var beat: float = 1.0 + sin(_clock * 8.0) * 0.06
	if not inside:
		spot = middle + off * minf(room.x / maxf(absf(off.x), 0.01), room.y / maxf(absf(off.y), 0.01))
	# Keep clear of the street bar at the bottom.
	spot.y = minf(spot.y, size.y - 220.0)
	if not inside:
		# Tags at the same edge stand under each other.
		for other: Vector2 in _taken:
			if absf(other.x - spot.x) < TAG and absf(other.y - spot.y) < TAG:
				spot.y = other.y - TAG
		_taken.append(spot)
	var half: float = 34.0 * beat
	var way: Vector2 = Vector2.DOWN if inside else off.normalized()
	# A square tag with one long corner that points the way.
	var reach: float = half / maxf(absf(way.x), absf(way.y))
	var tip: Vector2 = spot + way * (reach + 26.0)
	var side: Vector2 = way.orthogonal() * 15.0
	draw_rect(Rect2(spot - Vector2.ONE * half + Vector2(0, 5), Vector2.ONE * half * 2.0), Color(Tokens.NIGHT, 0.45))
	draw_colored_polygon(PackedVector2Array([tip, spot + way * (reach - 6.0) + side, spot + way * (reach - 6.0) - side]), color)
	draw_rect(Rect2(spot - Vector2.ONE * half, Vector2.ONE * half * 2.0), Tokens.PAPER)
	draw_rect(Rect2(spot - Vector2.ONE * (half - 2.0), Vector2.ONE * (half - 2.0) * 2.0), color, false, 5.0)
	var tall: float = half * 1.35
	var wide: float = tall * picture.get_width() / maxf(picture.get_height(), 1.0)
	draw_texture_rect(picture, Rect2(spot - Vector2(wide, tall) * 0.5, Vector2(wide, tall)), false)
