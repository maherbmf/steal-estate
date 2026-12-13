# One card in the hand: type-coloured frame, name, picture, value and number key. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const AREA: Vector2 = Vector2(168, 236)
const HEADER: float = 72.0

var uid: int = 0
var id: String = ""
var title: String = ""
var type_color: Color = Tokens.CASH_MINT
var value: int = 0
var street_name: String = ""
var street_color: Color = Tokens.ALARM_RED
var street_icon: String = ""
var key_label: String = ""
var chosen: bool = false
var velocity: Vector2 = Vector2.ZERO


func _init() -> void:
	size = AREA
	pivot_offset = Vector2(AREA.x * 0.5, AREA.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var full: Rect2 = Rect2(Vector2.ZERO, AREA)
	if chosen:
		draw_style_box(Style.box(Tokens.PAPER, 0.0, 26, 10.0, 5), full.grow(9.0))
	draw_style_box(Style.box(type_color, 0.0, 18, 0.0 if chosen else 8.0, 5), full)
	var face: Rect2 = Rect2(10, HEADER, AREA.x - 20, AREA.y - HEADER - 10)
	draw_style_box(Style.box(Tokens.PAPER, 0.0, 12, 0.0, 3), face)
	_title()
	var centre: Vector2 = Vector2(AREA.x * 0.5, HEADER + 62.0)
	draw_circle(centre, 56.0, Tokens.INK, true, -1.0, true)
	draw_circle(centre, 52.0, type_color.lerp(Color.WHITE, 0.78), true, -1.0, true)
	draw_texture_rect(Art.icon(id, street_color), Rect2(centre - Vector2(48, 48), Vector2(96, 96)), false)
	var font: Font = Style.heavy_font()
	if street_name.is_empty():
		_value(Vector2(AREA.x * 0.5, AREA.y - 31.0))
	else:
		var band: Rect2 = Rect2(6, AREA.y - 48, AREA.x - 12, 40)
		draw_style_box(Style.box(street_color, 0.0, 10, 0.0, 3), band)
		var points: int = 27
		while points > 18 and font.get_string_size(street_name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > AREA.x - 28:
			points -= 1
		var at: Vector2 = Vector2(6, AREA.y - 19)
		draw_string_outline(font, at, street_name, HORIZONTAL_ALIGNMENT_CENTER, AREA.x - 12, points, 7, Tokens.INK)
		draw_string(font, at, street_name, HORIZONTAL_ALIGNMENT_CENTER, AREA.x - 12, points, Tokens.PAPER)
		draw_texture_rect(Art.icon("street_" + street_icon, street_color),
				Rect2(14, HEADER + 6, 36, 36), false)
		_value(Vector2(AREA.x - 34.0, HEADER + 18.0))
	if not key_label.is_empty():
		var badge: Vector2 = Vector2(6, 4)
		draw_circle(badge, 21.0, Tokens.PAPER, true, -1.0, true)
		draw_circle(badge, 18.0, Tokens.INK, true, -1.0, true)
		draw_string(font, badge + Vector2(-20, 11), key_label, HORIZONTAL_ALIGNMENT_CENTER, 40, 29,
				Tokens.PAPER)


func _title() -> void:
	var font: Font = Style.heavy_font()
	var lines: PackedStringArray = [title]
	var points: int = 29
	if font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > AREA.x - 22:
		var cut: int = title.rfind(" ")
		if cut > 0:
			lines = PackedStringArray([title.left(cut), title.substr(cut + 1)])
	for line: String in lines:
		while points > 20 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > AREA.x - 18:
			points -= 1
	var color: Color = Style.text_on(type_color)
	var y: float = 46.0 if lines.size() == 1 else 32.0
	for line: String in lines:
		draw_string(font, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, AREA.x, points, color)
		y += 30.0


func _value(centre: Vector2) -> void:
	var box: Rect2 = Rect2(centre - Vector2(30, 19), Vector2(60, 38))
	draw_style_box(Style.box(Tokens.LOOT_GOLD, 0.0, 19, 0.0, 3), box)
	draw_string(Style.heavy_font(), centre + Vector2(-30, 10), "%dK" % value,
			HORIZONTAL_ALIGNMENT_CENTER, 60, 28, Tokens.INK)
