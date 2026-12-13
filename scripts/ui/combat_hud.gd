# The shooting half of the HUD: crosshair, hit marker, floating damage, own health and ammo,
# bars over rivals, the takedown feed with pictures and the respawn count. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const FEED_S: float = 5.0

var view: MatchView
var session: ClientSession

var _numbers: Array = []
var _marker_s: float = 0.0
var _marker_kill: bool = false
var _feed: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed = VBoxContainer.new()
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.position = Vector2(24, 690)
	add_child(_feed)
	session.game_event.connect(_on_event)


func _process(delta: float) -> void:
	_marker_s -= delta
	for number: Dictionary in _numbers:
		number["age"] += delta
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return n["age"] < 0.9)
	queue_redraw()


func _draw() -> void:
	var me: Dictionary = session.me()
	if me.is_empty() or view.layout == null or view.gunplay == null or not me.has("hp"):
		return
	var centre: Vector2 = size * 0.5
	var full: float = Rules.f(&"combat.health")
	_draw_rivals(full)
	if float(me["dead"]) > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Tokens.INK, 0.35))
		_text(centre, str(ceili(maxf(me["dead"] - session.time, 0.0))), 120, Tokens.PAPER)
		draw_texture_rect(Art.icon("hourglass"), Rect2(centre + Vector2(-40, -180), Vector2(80, 80)), false)
	elif session.mine.get("safe", {}).is_empty():
		_draw_crosshair(centre)
	if _marker_s > 0.0:
		var color: Color = Tokens.ALARM_RED if _marker_kill else Tokens.PAPER
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var reach: float = 34.0 if _marker_kill else 26.0
			draw_line(centre + corner * 12.0, centre + corner * reach, Tokens.INK, 9.0, true)
			draw_line(centre + corner * 13.0, centre + corner * (reach - 1.0), color, 5.0, true)
	var eye: Camera3D = view.camera.camera
	for number: Dictionary in _numbers:
		var at: Vector3 = number["pos"]
		if not eye.is_position_behind(at):
			_text(eye.unproject_position(at) + Vector2(number["drift"], -70.0 * number["age"]),
					str(number["amount"]), 44 if number["kill"] else 34,
					Color(Tokens.LOOT_GOLD, clampf((0.9 - number["age"]) * 3.0, 0.0, 1.0)))
	# Own health, bottom left; ammo, above the tackle gauge. The shield lights up while protected.
	var bar: Rect2 = Rect2(92, size.y - 84, 300, 40)
	draw_texture_rect(Art.icon("shield"), Rect2(24, size.y - 92, 56, 56), false,
			Color.WHITE if float(me["shield"]) > session.time else Color(1, 1, 1, 0.45))
	_draw_bar(bar, float(me["hp"]) / full)
	_text(bar.get_center(), str(me["hp"]), 34, Tokens.PAPER)
	var gun: Dictionary = view.gunplay.gun_data()
	var right: Vector2 = Vector2(size.x - 130, size.y - 300)
	var reloading: float = float(session.mine.get("reload", 0.0))
	draw_texture_rect(Art.icon("gun_" + str(me["character"])),
			Rect2(right + Vector2(-170, -48), Vector2(96, 96)), false)
	if reloading > 0.0:
		var done: float = 1.0 - clampf((reloading - session.time) / float(gun["reload_s"]), 0.0, 1.0)
		draw_arc(right, 34.0, -PI * 0.5, -PI * 0.5 + TAU * done, 32, Tokens.INK, 14.0, true)
		draw_arc(right, 34.0, -PI * 0.5, -PI * 0.5 + TAU * done, 32, Tokens.LOOT_GOLD, 8.0, true)
	else:
		var left: int = view.gunplay.ammo
		_text(right, "%d/%d" % [left, int(gun["mag"])], 48,
				Tokens.ALARM_RED if left == 0 else Tokens.PAPER)


func _draw_crosshair(centre: Vector2) -> void:
	var gun: Dictionary = view.gunplay.gun_data()
	var spread: float = float(gun["aim_spread_deg" if view.gunplay.aiming else "spread_deg"])
	var fov: float = view.camera.camera.fov
	var gap: float = 6.0 + tan(deg_to_rad(spread)) / tan(deg_to_rad(fov * 0.5)) * size.y * 0.5
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(centre + way * gap, centre + way * (gap + 14.0), Tokens.INK, 7.0)
		draw_line(centre + way * (gap + 1.0), centre + way * (gap + 13.0), Tokens.PAPER, 3.0)
	draw_circle(centre, 4.0, Tokens.INK)
	draw_circle(centre, 2.0, Tokens.PAPER)


## Health over every rival in sight, and over a trial's target.
func _draw_rivals(full: float) -> void:
	var eye: Camera3D = view.camera.camera
	var bars: Array = []
	for peer: int in view.avatars:
		var avatar: Node3D = view.avatars[peer]
		var info: Dictionary = session.state["players"].get(peer, {})
		if avatar.visible and float(info.get("dead", 0.0)) <= 0.0:
			bars.append([avatar.global_position, float(info.get("hp", full)) / full])
	var dummy: Dictionary = session.state.get("items", {}).get("dummy", {})
	if not dummy.is_empty():
		bars.append([dummy["pos"], float(dummy["health"]) / full])
	for entry: Array in bars:
		var feet: Vector3 = entry[0]
		var head: Vector3 = feet + Vector3.UP * 2.75
		if eye.is_position_behind(head) or eye.global_position.distance_to(head) > 45.0:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				eye.global_position, feet + Vector3.UP * 1.5, 1)
		if not view.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		_draw_bar(Rect2(eye.unproject_position(head) - Vector2(48, 7), Vector2(96, 14)), entry[1])


func _draw_bar(area: Rect2, part: float) -> void:
	draw_rect(area.grow(5.0), Tokens.INK)
	draw_rect(area, Tokens.INK.lightened(0.25))
	var color: Color = Tokens.ALARM_RED if part <= 0.35 else Tokens.CASH_MINT.darkened(0.2)
	draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(part, 0.0, 1.0), area.size.y)), color)


func _text(at: Vector2, text: String, points: int, color: Color) -> void:
	var font: Font = Style.heavy_font()
	var wide: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points)
	var from: Vector2 = at + Vector2(-wide.x * 0.5, points * 0.35)
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 10,
			Color(Tokens.INK, color.a))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


func _on_event(type: String, data: Dictionary) -> void:
	if type == "hit" and data["player"] == session.my_id() and data["target"] != session.my_id():
		_marker_s = 0.35 if data["kill"] else 0.18
		_marker_kill = data["kill"]
		_numbers.append({"pos": (data["pos"] as Vector3) + Vector3.UP * 2.0, "amount": int(data["amount"]),
				"age": 0.0, "kill": data["kill"], "drift": randf_range(-40.0, 40.0)})
		Feedback.play(&"hit_marker")
	elif type == "killed":
		_add_to_feed(data)


## Who, with what, whom: portraits in the players' colours.
func _add_to_feed(data: Dictionary) -> void:
	var players: Dictionary = session.state.get("players", {})
	if not players.has(data["player"]):
		return
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.box(Tokens.PAPER, 4.0, 18, 5.0, 4))
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.add_child(holder)
	var line: HBoxContainer = HBoxContainer.new()
	holder.add_child(line)
	for peer: int in [data["by"], data["player"]]:
		if peer == data["player"]:
			Art.rect(line, Art.icon("gun_" + str(data["weapon"])), 52.0)
			Art.rect(line, Art.icon("arrow"), 26.0)
		if not players.has(peer):
			continue
		var label: String = view.player_label(peer)
		Art.rect(line, Art.portrait(players[peer]["character"]), 52.0)
		Art.rect(line, Art.player_symbol(label.left(1), view.color_of(peer)), 30.0)
	while _feed.get_child_count() > 3:
		var oldest: Node = _feed.get_child(0)
		_feed.remove_child(oldest)
		oldest.queue_free()
	get_tree().create_timer(FEED_S).timeout.connect(holder.queue_free)
