# Top-left street tracker (spec 12.5): three big slots for you, a small row for each rival.
# Marks and symbols as well as colour. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const WIDE: float = 440.0
const OWN_HIGH: float = 196.0
const ROW_HIGH: float = 50.0

## Each {name, symbol, color, deeds, done: [{color, icon}], near: [{color, icon, count}]}; you first.
var _rows: Array = []
var _goal: int = 3
var _key: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(WIDE, OWN_HIGH)


func refresh(rows: Array, goal: int) -> void:
	var key: String = str(rows) + str(goal)
	if key == _key:
		return
	_key = key
	_rows = rows
	_goal = goal
	custom_minimum_size.y = OWN_HIGH + maxi(rows.size() - 1, 0) * ROW_HIGH + (12.0 if rows.size() > 1 else 0.0)
	queue_redraw()


func _draw() -> void:
	if _rows.is_empty():
		return
	draw_style_box(Style.box(Tokens.PAPER, 0.0, 24, 9.0, 6), Rect2(Vector2.ZERO, custom_minimum_size))
	var font: Font = Style.heavy_font()
	var own: Dictionary = _rows[0]
	var done: Array = own["done"]
	draw_texture_rect(Art.icon("street3", own["color"]), Rect2(22, 6, 50, 50), false)
	draw_texture_rect(Art.icon("trophy"), Rect2(78, 8, 44, 44), false)
	draw_string(font, Vector2(0, 44), "%d / %d" % [done.size(), _goal], HORIZONTAL_ALIGNMENT_RIGHT,
			WIDE - 22, 36, Tokens.INK)
	var slot: float = (WIDE - 44 - (_goal - 1) * 14.0) / _goal
	for index: int in _goal:
		var area: Rect2 = Rect2(22 + index * (slot + 14.0), 58, slot, 78)
		if index < done.size():
			_slot(area, done[index], "")
		elif index - done.size() < own["near"].size():
			var near: Dictionary = own["near"][index - done.size()]
			_slot(area, near, "%d/3" % near["count"])
		else:
			draw_style_box(Style.box(Color(Tokens.INK, 0.12), 0.0, 14, 0.0, 4), area)
	draw_texture_rect(Art.player_symbol(own["symbol"], own["color"]), Rect2(22, 148, 34, 34), false)
	draw_string(font, Vector2(66, 176), own["name"], HORIZONTAL_ALIGNMENT_LEFT, 220, 31, Tokens.INK)
	draw_texture_rect(Art.icon("deed"), Rect2(WIDE - 96, 144, 42, 42), false)
	draw_string(font, Vector2(0, 176), str(own["deeds"]), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 22, 33,
			Tokens.INK)
	var y: float = OWN_HIGH
	if _rows.size() > 1:
		draw_line(Vector2(20, y), Vector2(WIDE - 20, y), Color(Tokens.INK, 0.35), 4.0)
		y += 6.0
	for index: int in range(1, _rows.size()):
		var row: Dictionary = _rows[index]
		draw_texture_rect(Art.player_symbol(row["symbol"], row["color"]), Rect2(22, y + 9, 32, 32), false)
		draw_string(font, Vector2(64, y + 36), row["name"], HORIZONTAL_ALIGNMENT_LEFT, 180, 29, Tokens.INK)
		for place: int in _goal:
			var area: Rect2 = Rect2(244 + place * 36.0, y + 10, 30, 30)
			var held: bool = place < row["done"].size()
			draw_style_box(Style.box(Color(row["done"][place]["color"] as String) if held
					else Color(Tokens.INK, 0.12), 0.0, 8, 0.0, 3), area)
			if held:
				draw_texture_rect(Art.icon("street_" + str(row["done"][place]["icon"]), Tokens.PAPER),
						area.grow(-3), false)
		draw_texture_rect(Art.icon("deed"), Rect2(WIDE - 76, y + 9, 32, 32), false)
		draw_string(font, Vector2(0, y + 36), str(row["deeds"]), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 22, 31,
				Tokens.INK)
		y += ROW_HIGH


## A finished street is solid; one on the way is pale with its count.
func _slot(area: Rect2, street: Dictionary, progress: String) -> void:
	var color: Color = Color(street["color"] as String)
	draw_style_box(Style.box(color if progress.is_empty() else color.lerp(Tokens.PAPER, 0.7), 0.0, 14,
			0.0, 4), area)
	var mark: Texture2D = Art.icon("street_" + str(street["icon"]),
			Tokens.PAPER if progress.is_empty() else color)
	if progress.is_empty():
		draw_texture_rect(mark, Rect2(area.get_center() - Vector2(27, 27), Vector2(54, 54)), false)
	else:
		draw_texture_rect(mark, Rect2(area.position + Vector2(10, 19), Vector2(40, 40)), false)
		draw_string(Style.heavy_font(), area.position + Vector2(52, 50), progress,
				HORIZONTAL_ALIGNMENT_CENTER, area.size.x - 56, 32, Tokens.INK)
