# The safe dial: draws the zone and needle from the same clock the press is timed with.
class_name DialView
extends Control

const Style := preload("res://scripts/art/ui_theme.gd")

var view: MatchView


func _process(_delta: float) -> void:
	visible = not view.session.mine.get("safe", {}).is_empty()
	if visible:
		queue_redraw()


func _draw() -> void:
	var safe: Dictionary = view.session.mine.get("safe", {})
	if safe.is_empty() or safe["stop"] >= safe["stops"]:
		return
	var centre: Vector2 = size * 0.5
	var radius: float = size.x * 0.48
	var stop: int = safe["stop"]
	var zone: float = safe["zones"][stop]
	var width: float = safe["widths"][stop]
	var elapsed: float = view.actions.safe_age - float(safe["stop_start"])
	var frozen: bool = elapsed < 0.0
	var angle: float = fposmod(float(safe["speeds"][stop]) * maxf(elapsed, 0.0), 360.0)
	var font: Font = Style.heavy_font()

	# Body: drop shadow, ink rim, brushed steel bezel with bolts, paper face.
	_disc(centre + Vector2(0, 12), radius, Color(Tokens.VAULT_NAVY, 0.7))
	_disc(centre, radius, Tokens.INK)
	_disc(centre, radius - 7.0, Tokens.ALARM_RED if frozen else Tokens.STEEL)
	draw_arc(centre, radius - 14.0, PI * 0.95, PI * 1.75, 32, Color(Tokens.PAPER, 0.6), 7.0, true)
	for bolt: int in 4:
		_disc(centre + Vector2.from_angle(PI * 0.25 + bolt * PI * 0.5) * (radius - 17.0), 6.0, Tokens.INK)
	var face: float = radius - 27.0
	_disc(centre, face + 5.0, Tokens.INK)
	_disc(centre, face, Tokens.PAPER)

	# The green zone, edged so it does not rely on colour.
	var from: float = _rad(zone - width * 0.5)
	var to: float = _rad(zone + width * 0.5)
	draw_arc(centre, face - 16.0, from, to, 32, Tokens.CASH_MINT, 30.0, true)
	for edge: float in [from, to]:
		var way: Vector2 = Vector2.from_angle(edge)
		draw_line(centre + way * (face - 33.0), centre + way * (face + 1.0), Tokens.INK, 6.0, true)
	for tick: int in 40:
		var way: Vector2 = Vector2.from_angle(_rad(tick * 9.0))
		var long: bool = tick % 4 == 0
		draw_line(centre + way * (face - (18.0 if long else 10.0)), centre + way * (face - 2.0),
				Tokens.INK, 4.0 if long else 2.0, true)
	for number: int in 10:
		var at: Vector2 = centre + Vector2.from_angle(_rad(number * 36.0)) * (face - 38.0)
		draw_string(font, at + Vector2(-20, 7), str(number * 10), HORIZONTAL_ALIGNMENT_CENTER, 40, 19,
				Tokens.INK)

	var aim: Vector2 = Vector2.from_angle(_rad(angle))
	var side: Vector2 = aim.orthogonal()
	var needle: PackedVector2Array = PackedVector2Array([centre + side * 11.0,
			centre + aim * (face - 4.0), centre - side * 11.0, centre - aim * 26.0])
	draw_colored_polygon(needle, Tokens.ALARM_RED)
	needle.append(needle[0])
	draw_polyline(needle, Tokens.INK, 4.0, true)
	_disc(centre, 24.0, Tokens.INK)
	_disc(centre, 19.0, Tokens.LOOT_GOLD)
	_disc(centre, 7.0, Tokens.INK)

	# One lamp per stop, ticked as each one is cracked.
	var count: int = safe["stops"]
	var plate: Rect2 = Rect2(centre.x - count * 21.0 - 10, centre.y + radius - 12, count * 42.0 + 20, 42)
	draw_style_box(Style.box(Tokens.INK, 0.0, 21, 5.0, 4), plate)
	for index: int in count:
		var at: Vector2 = Vector2(centre.x + (index - (count - 1) * 0.5) * 42.0, plate.get_center().y)
		_disc(at, 13.0, Tokens.LOOT_GOLD if index < stop else Tokens.GREY_FLOOR)
		if index < stop:
			draw_polyline(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-1, 5), at + Vector2(7, -5)]),
					Tokens.INK, 4.0, true)


func _disc(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius, color, true, -1.0, true)


## Zero at the top, clockwise.
static func _rad(degrees: float) -> float:
	return deg_to_rad(degrees - 90.0)
