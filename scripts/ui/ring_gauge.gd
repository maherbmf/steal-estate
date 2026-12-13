# A round meter: the tackle button's cooldown and the hold-to-act progress. Local only.
extends Control

const Style := preload("res://scripts/art/ui_theme.gd")

var fraction: float = 1.0
var fill: Color = Tokens.LOOT_GOLD
var caption: String = ""
## Shown on a key badge under the ring.
var key_label: String = ""
## Drawn in the middle when there is no caption.
var picture: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func refresh(value: float, text: String, key: String = "") -> void:
	value = clampf(value, 0.0, 1.0)
	if is_equal_approx(value, fraction) and text == caption and key == key_label:
		return
	if value >= 1.0 and fraction < 1.0 and not Style.reduced_motion() and is_inside_tree():
		pivot_offset = size * 0.5
		scale = Vector2.ONE * 1.18
		create_tween().tween_property(self, ^"scale", Vector2.ONE, Style.BASE_S) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fraction = value
	caption = text
	key_label = key
	queue_redraw()


func _draw() -> void:
	var radius: float = size.x * 0.5
	var centre: Vector2 = Vector2(radius, radius)
	draw_circle(centre + Vector2(0, 8), radius, Color(Tokens.VAULT_NAVY, 0.7), true, -1.0, true)
	draw_circle(centre, radius, Tokens.INK, true, -1.0, true)
	draw_circle(centre, radius - 6.0, Tokens.PAPER, true, -1.0, true)
	if fraction > 0.0:
		draw_arc(centre, radius - 15.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 64, fill, 18.0, true)
	var inner: float = radius - 25.0
	draw_circle(centre, inner, Tokens.INK, true, -1.0, true)
	draw_circle(centre, inner - 4.0, fill if fraction >= 1.0 else Tokens.GREY_BLOCK, true, -1.0, true)
	var font: Font = Style.heavy_font()
	if caption.is_empty() and picture != null:
		var side: float = inner * 1.6
		draw_texture_rect(picture, Rect2(centre - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	if not caption.is_empty():
		var points: int = int(inner * 0.5)
		while points > 16 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x \
				> inner * 1.75:
			points -= 1
		draw_string(font, Vector2(0, radius + points * 0.36), caption, HORIZONTAL_ALIGNMENT_CENTER,
				size.x, points, Tokens.INK)
	if not key_label.is_empty():
		var wide: float = maxf(46.0, font.get_string_size(key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 24)
		var badge: Rect2 = Rect2(radius - wide * 0.5, size.x - 20.0, wide, 44)
		draw_style_box(Style.box(Tokens.INK, 0.0, 10, 5.0, 3), badge)
		draw_string(font, Vector2(badge.position.x, badge.position.y + 33), key_label,
				HORIZONTAL_ALIGNMENT_CENTER, wide, 30, Tokens.PAPER)
