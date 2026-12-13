# The combo safe in pictures: a row of arrows to remember, and a light stepping round four arrows.
extends RefCounted

const Style := preload("res://scripts/art/ui_theme.gd")
## Up, right, down, left: the order the light steps in.
const WAYS: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]


static func draw(on: Control, safe: Dictionary, age: float) -> void:
	var centre: Vector2 = on.size * 0.5
	var stop: int = safe["stop"]
	var count: int = safe["stops"]
	var elapsed: float = age - float(safe["stop_start"])
	var showing: bool = elapsed < 0.0
	var missed: bool = showing and int(safe["misses"]) > 0

	var body: Rect2 = Rect2(Vector2.ZERO, on.size)
	on.draw_style_box(Style.box(Tokens.ALARM_RED if missed else Tokens.STEEL, 0.0, 36, 12.0, 7), body)

	# The run to remember: every arrow while it is shown, then only the ones already entered.
	var cell: float = minf(48.0, (on.size.x - 24.0) / count)
	for index: int in count:
		var at: Vector2 = Vector2(centre.x + (index - (count - 1) * 0.5) * cell, 42.0)
		var done: bool = index < stop
		var tile: Rect2 = Rect2(at - Vector2(cell - 6.0, 44.0) * 0.5, Vector2(cell - 6.0, 44.0))
		on.draw_style_box(Style.box(Tokens.LOOT_GOLD if done else Tokens.PAPER, 0.0, 10, 0.0,
				5 if index == stop else 3), tile)
		if done or showing:
			_arrow(on, at, WAYS[int(float(safe["zones"][index]) / 90.0)], cell * 0.3, Tokens.INK)
		else:
			on.draw_circle(at, 6.0, Tokens.INK, true, -1.0, true)

	var middle: Vector2 = Vector2(centre.x, 194.0)
	var lit: int = -1 if showing else int(fposmod(float(safe["speeds"][stop]) * elapsed, 360.0) / 90.0)
	for way: int in 4:
		var at: Vector2 = middle + WAYS[way] * 78.0
		var side: float = 80.0 if way == lit else 68.0
		var fill: Color = Tokens.LOOT_GOLD if way == lit else (Tokens.GREY_FLOOR if showing else Tokens.PAPER)
		on.draw_style_box(Style.box(fill, 0.0, 18, 7.0 if way == lit else 3.0, 7 if way == lit else 4),
				Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side))
		_arrow(on, at, WAYS[way], side * 0.3, Tokens.INK)
	if showing:
		_eye(on, middle)


static func _arrow(on: Control, at: Vector2, way: Vector2, reach: float, color: Color) -> void:
	var side: Vector2 = way.orthogonal() * reach
	on.draw_colored_polygon(PackedVector2Array([at + way * reach, at + side, at - side]), color)
	on.draw_line(at, at - way * reach, color, reach * 0.7)


## Watch and remember.
static func _eye(on: Control, at: Vector2) -> void:
	var lids: PackedVector2Array = PackedVector2Array()
	for step: int in 25:
		var turn: float = TAU * step / 24.0
		lids.append(at + Vector2(cos(turn) * 30.0, sin(turn) * 17.0))
	on.draw_colored_polygon(lids.slice(0, 24), Tokens.PAPER)
	on.draw_polyline(lids, Tokens.INK, 5.0, true)
	on.draw_circle(at, 9.0, Tokens.INK, true, -1.0, true)
