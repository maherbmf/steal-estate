# The title, drawn in code: stacked block letters with a red drop and a masked house badge.
extends Control

const Style := preload("res://scripts/art/ui_theme.gd")
const Art := preload("res://scripts/art/card_icons.gd")
const FONT: int = 190
const LINE: float = 170.0

var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(880, 470)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	if not Style.reduced_motion():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var words: PackedStringArray = tr("GAME_TITLE").to_upper().split(" ", false, 1)
	var centre: float = size.x * 0.5
	var bob: float = sin(_time * 2.0) * 7.0
	draw_set_transform(Vector2(centre, 84.0 + bob), sin(_time * 1.3) * 0.05)
	draw_texture_rect(Art.icon("deed", Tokens.ALARM_RED), Rect2(-78, -86, 156, 156), false)
	draw_set_transform(Vector2(centre, 300.0), -0.045)
	_word(words[0], Vector2(0, 0), Tokens.PAPER)
	if words.size() > 1:
		_word(words[1], Vector2(0, LINE + sin(_time * 2.0 + 1.5) * 4.0), Tokens.LOOT_GOLD)
	draw_set_transform(Vector2.ZERO)


func _word(word: String, at: Vector2, color: Color) -> void:
	var font: Font = Style.heavy_font()
	var wide: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x
	var from: Vector2 = at - Vector2(wide * 0.5, 0)
	var drop: Vector2 = Vector2(9, 13)
	draw_string_outline(font, from + drop, word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, 34, Tokens.VAULT_NAVY)
	draw_string(font, from + drop, word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, Tokens.ALARM_RED)
	draw_string_outline(font, from, word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, 22, Tokens.VAULT_NAVY)
	draw_string(font, from, word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, color)
