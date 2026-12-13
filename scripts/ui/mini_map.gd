# Top-down map: blocks, canal, own vault, alarms, players who are marked or rivals nearby, drops.
class_name MiniMap
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")

var view: MatchView
var session: ClientSession


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	if view == null or view.layout == null or session.me().is_empty():
		return
	var layout: CityLayout = view.layout
	var half: float = layout.n("bound_half")
	var pulse: float = 1.0 if Style.reduced_motion() else 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.006)
	draw_style_box(Style.box(Tokens.GREY_BLOCK.lightened(0.35), 0.0, 26, 9.0, 0), Rect2(Vector2.ZERO, size))
	var outer: float = layout.canal_outer()
	var island: float = layout.n("island_half")
	_square(Vector3.ZERO, outer * 2, Color(Tokens.WATER, 1.0).lightened(0.2))
	_square(Vector3.ZERO, island * 2, Tokens.PAPER)
	var bridge: float = layout.n("bridge_width")
	var reach: float = (island + outer) * 0.5
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var long: float = outer - island
		var span: Vector3 = Vector3(long, 0, bridge) if way.x != 0.0 else Vector3(bridge, 0, long)
		var from: Vector2 = _map(way * reach - span * 0.5)
		draw_rect(Rect2(from, _map(way * reach + span * 0.5) - from), Tokens.PAPER)
	_disc(_map(Vector3.ZERO), 7.0, Tokens.INK)
	# Walled-off ground at this player count.
	if layout.z_max() < half:
		var top: float = _map(Vector3(0, 0, layout.z_max())).y
		draw_rect(Rect2(6, top, size.x - 12, size.y - top - 6), Color(Tokens.INK, 0.55))
	for quadrant: Vector2 in layout.blocked_quadrants():
		var corner: Vector2 = _map(Vector3(quadrant.x * half, 0, quadrant.y * half))
		var inner: Vector2 = _map(Vector3(quadrant.x * outer, 0, quadrant.y * outer))
		draw_rect(Rect2(corner.min(inner), (corner - inner).abs()).grow(-4), Color(Tokens.INK, 0.55))

	var board: Dictionary = session.state["board"]
	var alarms: Array = session.mine.get("alarms", [])
	var side: float = 13.0 / (half * 2.0) * size.x
	for id: String in layout.buildings:
		var building: Dictionary = layout.buildings[id]
		var at: Vector2 = _map(building["center"])
		var color: Color = Color(layout.streets[building["street"]]["color"] as String)
		draw_style_box(Style.box(color, 0.0, 5, 0.0, 3), Rect2(at - Vector2.ONE * side * 0.5,
				Vector2.ONE * side))
		var owner: int = board["owners"].get(id, 0)
		if owner != 0:
			_symbol_at(at, owner, 22.0)
		if alarms.has(id):
			_icon("bell", at + Vector2(10, -10), 22.0)
	for slot: int in layout.vaults.size():
		if layout.vaults[slot] != view.own_vault():
			_disc(_map(layout.vaults[slot]), 6.0, Tokens.INK)
	var home: Vector2 = _map(view.own_vault())
	_disc(home, 19.0, Tokens.INK)
	_disc(home, 16.0, view.color_of(session.my_id()))
	_icon("vault", home, 27.0)
	if not board["crate"].is_empty():
		_icon("star", _map(Drops.SPOT), 36.0 * pulse)
	for peer: int in session.state["players"]:
		var info: Dictionary = session.state["players"][peer]
		if peer == session.my_id() or not view.avatars.has(peer):
			continue
		var wanted: bool = Rules.b(&"comeback.wanted_marker") and _streets_of(peer) >= 2
		if session.time < info["marked"] or wanted:
			var at: Vector2 = _map((view.avatars[peer] as Node3D).position)
			draw_arc(at, 20.0 * pulse, 0, TAU, 32, Tokens.INK, 8.0, true)
			draw_arc(at, 20.0 * pulse, 0, TAU, 32, Tokens.ALARM_RED, 4.0, true)
			_symbol_at(at, peer, 28.0)
	_arrow()
	# Frame last, over anything that reaches the edge.
	var frame: StyleBoxFlat = Style.box(Tokens.INK, 0.0, 26, 0.0, 7)
	frame.draw_center = false
	draw_style_box(frame, Rect2(Vector2.ZERO, size))


## You, pointing where the camera looks.
func _arrow() -> void:
	var at: Vector2 = _map(view.player.global_position)
	var turn: float = -view.camera.yaw
	var points: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [Vector2(0, -17), Vector2(12, 12), Vector2(0, 6), Vector2(-12, 12)]:
		points.append(at + corner.rotated(turn))
	draw_colored_polygon(points, view.color_of(session.my_id()))
	points.append(points[0])
	draw_polyline(points, Tokens.INK, 4.0, true)


func _streets_of(peer: int) -> int:
	var count: int = 0
	for street: String in session.state["board"]["streets"]:
		count += 1 if session.state["board"]["streets"][street]["owner"] == peer else 0
	return count


func _map(at: Vector3) -> Vector2:
	var half: float = view.layout.n("bound_half")
	return Vector2(at.x + half, at.z + half) / (half * 2.0) * size


func _square(at: Vector3, side: float, color: Color) -> void:
	var span: Vector2 = Vector2.ONE * side / (view.layout.n("bound_half") * 2.0) * size.x
	draw_rect(Rect2(_map(at) - span * 0.5, span), color)


func _disc(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius, color, true, -1.0, true)


func _icon(id: String, at: Vector2, side: float) -> void:
	draw_texture_rect(Art.icon(id), Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


func _symbol_at(at: Vector2, peer: int, side: float) -> void:
	var texture: Texture2D = Art.player_symbol(view.player_label(peer).left(1), view.color_of(peer))
	draw_texture_rect(texture, Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
