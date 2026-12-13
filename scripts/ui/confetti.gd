# Paper scraps for the winner: a burst that falls once and is gone. Local, cosmetic.
extends Control

const Style := preload("res://scripts/art/ui_theme.gd")
const PIECES: int = 140
const LIFE_S: float = 6.0

var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if Style.reduced_motion():
		queue_free()


func _process(delta: float) -> void:
	_time += delta
	if _time > LIFE_S:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var colors: Array[Color] = [Tokens.ALARM_RED, Tokens.LOOT_GOLD, Tokens.CASH_MINT,
			Tokens.GADGET_VIOLET, Tokens.PINK, Tokens.SKY]
	for index: int in PIECES:
		var spread: float = fposmod(index * 0.618, 1.0)
		var speed: float = 260.0 + float((index * 37) % 260)
		var at: Vector2 = Vector2(spread * size.x + sin(_time * 3.0 + index) * 40.0,
				_time * speed - 40.0 - float((index * 53) % 700))
		if at.y > size.y:
			continue
		draw_set_transform(at, _time * 4.0 + index, Vector2(1.0, absf(cos(_time * 5.0 + index)) + 0.15))
		draw_rect(Rect2(-9, -6, 18, 12), colors[index % colors.size()])
		draw_rect(Rect2(-9, -6, 18, 12), Tokens.INK, false, 2.0)
	draw_set_transform(Vector2.ZERO)
