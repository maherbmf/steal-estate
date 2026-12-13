# The painted background of the menus: sunburst, toy-town skyline, a lazy safe dial, fluttering
# banknotes and hazard stripes, all drawn in code. Local only.
extends Control

const Style := preload("res://scripts/art/ui_theme.gd")
const NOTES: int = 16
const STRIPE: float = 44.0

var _time: float = 0.0


func _process(delta: float) -> void:
	if not Style.reduced_motion():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var full: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, full), Tokens.INK)
	var sun: Vector2 = Vector2(full.x * 0.5, full.y * 0.78)
	var reach: float = full.length()
	for ray: int in 14:
		var from: float = _time * 0.03 + ray * TAU / 14.0
		draw_colored_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(from) * reach,
				sun + Vector2.from_angle(from + TAU / 28.0) * reach]), Color(Tokens.SKY, 0.07))
	_dial(Vector2(full.x * 0.9, full.y * 0.2), 210.0)
	_skyline(full)
	for index: int in NOTES:
		_note(index, full)
	_hazard(Rect2(0, 0, full.x, 26))
	_hazard(Rect2(0, full.y - 26, full.x, 26))


func _skyline(full: Vector2) -> void:
	var colors: Array[Color] = [Tokens.ALARM_RED, Tokens.LOOT_GOLD, Tokens.CASH_MINT,
			Tokens.GADGET_VIOLET, Tokens.PINK, Tokens.SKY]
	var x: float = -20.0
	var index: int = 0
	while x < full.x:
		var wide: float = 130.0 + float((index * 47) % 70)
		var tall: float = 140.0 + float((index * 89) % 190)
		var color: Color = colors[index % colors.size()].lerp(Tokens.VAULT_NAVY, 0.55)
		var body: Rect2 = Rect2(x, full.y - tall, wide, tall)
		draw_rect(body, color)
		draw_rect(body, Tokens.VAULT_NAVY, false, 6.0)
		draw_rect(Rect2(x - 8, body.position.y - 16, wide + 16, 18), color.lightened(0.15))
		draw_rect(Rect2(x - 8, body.position.y - 16, wide + 16, 18), Tokens.VAULT_NAVY, false, 6.0)
		var row: float = body.position.y + 26.0
		while row < full.y - 90.0:
			var column: float = x + 22.0
			while column < x + wide - 36.0:
				var lit: bool = int(column + row * 3.0) % 7 < 3
				draw_rect(Rect2(column, row, 26, 34),
						Color(Tokens.LOOT_GOLD, 0.65) if lit else Tokens.VAULT_NAVY)
				column += 46.0
			row += 56.0
		x += wide + 14.0
		index += 1


func _dial(centre: Vector2, radius: float) -> void:
	var tone: Color = Color(Tokens.STEEL, 0.22)
	draw_arc(centre, radius, 0, TAU, 72, tone, 26.0, true)
	draw_arc(centre, radius * 0.62, 0, TAU, 56, tone, 12.0, true)
	for tick: int in 40:
		var way: Vector2 = Vector2.from_angle(_time * 0.15 + tick * TAU / 40.0)
		draw_line(centre + way * radius * 0.72, centre + way * radius * (0.84 if tick % 5 else 0.9),
				tone, 7.0, true)
	for spoke: int in 3:
		var arm: Vector2 = Vector2.from_angle(_time * 0.15 + spoke * TAU / 3.0) * radius * 0.5
		draw_line(centre, centre + arm, tone, 18.0, true)
		draw_circle(centre + arm, 20.0, tone)


func _note(index: int, full: Vector2) -> void:
	var seed_at: float = index * 0.618
	var fall: float = fposmod(seed_at * 7.0 + _time * (0.03 + 0.012 * (index % 4)), 1.0)
	var at: Vector2 = Vector2(fposmod(seed_at * 3.1, 1.0) * full.x + sin(_time + index) * 30.0,
			fall * (full.y + 160.0) - 80.0)
	draw_set_transform(at, sin(_time * 1.3 + index) * 0.5, Vector2(1.0, 0.6 + 0.4 * absf(cos(_time + index))))
	var note: Rect2 = Rect2(-36, -20, 72, 40)
	draw_rect(note, Color(Tokens.CASH_MINT, 0.75))
	draw_rect(note, Color(Tokens.VAULT_NAVY, 0.8), false, 5.0)
	draw_circle(Vector2.ZERO, 11.0, Color(Tokens.PAPER, 0.8))
	draw_set_transform(Vector2.ZERO)


func _hazard(area: Rect2) -> void:
	draw_rect(area, Tokens.LOOT_GOLD)
	var x: float = area.position.x - STRIPE
	while x < area.end.x:
		var points: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(x, area.end.y), Vector2(x + area.size.y, area.position.y),
				Vector2(x + area.size.y + STRIPE * 0.5, area.position.y),
				Vector2(x + STRIPE * 0.5, area.end.y)]:
			points.append(corner)
		draw_colored_polygon(points, Tokens.INK)
		x += STRIPE
	draw_rect(area, Tokens.VAULT_NAVY, false, 5.0)
