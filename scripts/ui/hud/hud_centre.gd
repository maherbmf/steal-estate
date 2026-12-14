# The middle of the screen: crosshair, the dial while pulling a house (let go in the red part),
# how close you are to falling over, and what the key does right now. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const RING: float = 88.0
const HOLD: Array[String] = ["PROMPT_ROB"]

var view: MatchView
var session: ClientSession

var _box: PanelContainer = PanelContainer.new()
var _prompt: HBoxContainer = HBoxContainer.new()
var _prompt_key: String = ""
var _hit_for: float = 0.0
var _silent: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.offset_left = 92
	_box.offset_right = 92
	_box.offset_top = 56
	_box.offset_bottom = 56
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override(&"panel", Style.sheet(14.0, Tokens.PAPER, 0.7))
	add_child(_box)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_prompt)
	session.game_event.connect(_on_event)


func _process(delta: float) -> void:
	visible = not session.me().is_empty() and view.player != null
	if not visible:
		return
	_hit_for -= delta
	_update_prompt()
	queue_redraw()


func _update_prompt() -> void:
	var found: Dictionary = {}
	if view.actions.enabled and view.actions.own_action().is_empty() and session.time >= session.me()["down"]:
		found = view.actions.context()
	_box.visible = not found.is_empty()
	if found.is_empty():
		_prompt_key = ""
		return
	var key: String = "%s %s" % [found["prompt"], Picto.pad]
	if key == _prompt_key:
		return
	_prompt_key = key
	UiKit.clear(_prompt)
	Picto.strip(_prompt, [("&" if HOLD.has(found["prompt"]) else "@") + "interact", "=" + tr(found["prompt"])], 46.0)
	_box.reset_size()


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var me: Dictionary = session.me()
	if me.is_empty():
		return
	var pull: Dictionary = view.actions.own_action()
	if not pull.is_empty():
		_draw_pull(middle, pull)
	elif me["carrying"] == 0 and view.actions.running():
		_draw_crosshair(middle)
	_draw_wobble(Vector2(middle.x, size.y - 176.0), float(me["wobble"]) / Rules.f(&"wobble.full"))


func _draw_crosshair(middle: Vector2) -> void:
	var color: Color = Tokens.ALARM_RED if _hit_for > 0.0 else Tokens.PAPER
	var gap: float = 7.0 if view.gunplay.aiming else 12.0
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(middle + way * (gap - 1.5), middle + way * (gap + 11.5), Color(Tokens.NIGHT, 0.7), 6.0, true)
		draw_line(middle + way * gap, middle + way * (gap + 10.0), color, 3.0, true)


## A paper dial: ink winds round it, the red part is where to let go.
func _draw_pull(middle: Vector2, pull: Dictionary) -> void:
	var seconds: float = pull["seconds"]
	var held: float = pull["held"]
	draw_arc(middle + Vector2(0, 5), RING, 0, TAU, 72, Color(Tokens.NIGHT, 0.45), 50, true)
	draw_arc(middle, RING, 0, TAU, 72, Tokens.PAPER, 40, true)
	var part: float = clampf(held / seconds, 0.0, 1.0)
	var gold: Array = session.mine.get("gold", [])
	var inside: bool = false
	if pull["rob"] and gold.size() == 2:
		var from: float = -PI * 0.5 + TAU * float(gold[0]) / seconds
		var to: float = -PI * 0.5 + TAU * float(gold[1]) / seconds
		inside = held >= float(gold[0]) and held <= float(gold[1])
		draw_arc(middle, RING, from, to, 16, Tokens.ALARM_RED, 40, true)
	if part > 0.01:
		draw_arc(middle, RING - 13.0, -PI * 0.5, -PI * 0.5 + TAU * part, 72, Tokens.INK, 8, true)
	var way: Vector2 = Vector2.from_angle(-PI * 0.5 + TAU * part)
	draw_line(middle + way * (RING - 24.0), middle + way * (RING + 24.0), Tokens.INK, 7, true)
	if inside:
		var font: Font = Style.sign_font()
		var word: String = tr("HUD_LET_GO")
		var wide: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 36.0
		draw_rect(Rect2(middle.x - wide * 0.5, middle.y - 34, wide, 68), Tokens.ALARM_RED)
		draw_string(font, middle + Vector2(-wide * 0.5, 17), word, HORIZONTAL_ALIGNMENT_CENTER, wide, 46, Tokens.PAPER)


## Fills up with every hit; full means you fall over.
func _draw_wobble(at: Vector2, part: float) -> void:
	if part <= 0.01:
		return
	var area: Rect2 = Rect2(at - Vector2(150, 9), Vector2(300, 18))
	draw_rect(area.grow(4.0), Color(Tokens.NIGHT, 0.7))
	draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(part, 0.0, 1.0), area.size.y)),
			Tokens.PAPER.lerp(Tokens.ALARM_RED, smoothstep(0.4, 0.9, part)))
	draw_texture_rect(Art.icon("stars", Tokens.PAPER), Rect2(area.position - Vector2(52, 12), Vector2(42, 42)), false)


func _on_event(type: String, data: Dictionary) -> void:
	var me: int = session.my_id()
	if type == "hit" and data["player"] == me:
		_hit_for = 0.18
	elif type == "uprooted" and data["player"] == me and data["golden"]:
		_stamp_silent()


## A clean theft is stamped across the picture.
func _stamp_silent() -> void:
	if is_instance_valid(_silent):
		_silent.queue_free()
	_silent = UiKit.stamp(self, tr("NEWS_GOLDEN"), 92, -9.0)
	var look: StyleBoxFlat = _silent.get_theme_stylebox(&"normal") as StyleBoxFlat
	look.draw_center = true
	look.bg_color = Tokens.PAPER
	_silent.position = (size - _silent.get_minimum_size()) * 0.5 - Vector2(0, 210)
	Style.stamp(_silent)
	var tween: Tween = _silent.create_tween()
	tween.tween_interval(1.1)
	tween.tween_property(_silent, ^"modulate:a", 0.0, 0.2)
	tween.tween_callback(_silent.queue_free)
