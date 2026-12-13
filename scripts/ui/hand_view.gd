# The hand (spec 12.5): cards spring into place, the selected one rises and is described.
extends Control

const Face := preload("res://scripts/ui/card_face.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const GAP: float = 12.0
const RAISE: float = 34.0
const STIFFNESS: float = 320.0
const DAMPING: float = 24.0
const BUBBLE_POINTS: int = 31

var _faces: Dictionary = {}
var _order: Array[int] = []
var _selected: int = 0
var _key: String = ""
var _note: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call every frame; it only rebuilds when something changed.
func show_hand(cards: Array, selected: int, layout: CityLayout, numbered: bool) -> void:
	var key: String = "%d%s%s%s" % [selected, numbered, size, str(cards)]
	if key == _key:
		return
	_key = key
	_selected = selected
	_order.clear()
	_note = ""
	for index: int in cards.size():
		var card: Dictionary = cards[index]
		var uid: int = card["uid"]
		var data: Dictionary = CardDB.get_card(card["id"])
		_order.append(uid)
		var face: Face = _faces.get(uid)
		if face == null:
			face = Face.new()
			face.uid = uid
			face.position = _target(index, cards.size()) + Vector2(0, 260)
			add_child(face)
			_faces[uid] = face
		face.id = card["id"]
		face.title = tr(data["name_key"])
		face.type_color = Tokens.CARD_TYPE_COLORS[data["type"]]
		face.value = int(card["value"])
		face.key_label = str(index + 1) if numbered else ""
		face.chosen = index == selected
		face.street_name = ""
		face.street_color = Tokens.ALARM_RED
		if card["id"] == "deed" and layout.streets.has(card["street"]):
			var street: Dictionary = layout.streets[card["street"]]
			face.street_name = tr(street["name_key"])
			face.street_color = Color(street["color"] as String)
			face.street_icon = street["icon"]
		if face.chosen:
			_note = tr(data["desc_key"])
			move_child(face, -1)
		face.queue_redraw()
	for uid: int in _faces.keys():
		if not _order.has(uid):
			_fly_away(_faces[uid])
			_faces.erase(uid)
	queue_redraw()


func _process(delta: float) -> void:
	var step: float = minf(delta, 1.0 / 30.0)
	for index: int in _order.size():
		var face: Face = _faces[_order[index]]
		var target: Vector2 = _target(index, _order.size())
		if Style.reduced_motion():
			face.position = target
			continue
		face.velocity += ((target - face.position) * STIFFNESS - face.velocity * DAMPING) * step
		face.position += face.velocity * step
		var grow: float = 1.07 if index == _selected else 1.0
		face.scale = face.scale.lerp(Vector2.ONE * grow, 1.0 - exp(-16.0 * step))
		var lean: float = 0.0 if index == _selected else (index - (_order.size() - 1) * 0.5) * 0.012
		face.rotation = lerpf(face.rotation, lean, 1.0 - exp(-12.0 * step))


func _draw() -> void:
	if _note.is_empty() or _selected >= _order.size():
		return
	var font: Font = Style.body_font()
	var wide: float = font.get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, BUBBLE_POINTS).x + 48.0
	var card: Vector2 = _target(_selected, _order.size())
	var middle: float = card.x + Face.AREA.x * 0.5
	var left: float = clampf(middle - wide * 0.5, 0.0, maxf(size.x - wide, 0.0))
	var bubble: Rect2 = Rect2(left, card.y - 78.0, wide, 52.0)
	draw_style_box(Style.box(Tokens.PAPER, 0.0, 16, 6.0, 5), bubble)
	draw_colored_polygon(PackedVector2Array([Vector2(middle - 14, bubble.end.y - 6),
			Vector2(middle + 14, bubble.end.y - 6), Vector2(middle, bubble.end.y + 13)]), Tokens.PAPER)
	draw_polyline(PackedVector2Array([Vector2(middle - 15, bubble.end.y - 3),
			Vector2(middle, bubble.end.y + 14), Vector2(middle + 15, bubble.end.y - 3)]), Tokens.INK, 5.0, true)
	draw_string(font, Vector2(left, bubble.position.y + 37.0), _note, HORIZONTAL_ALIGNMENT_CENTER,
			wide, BUBBLE_POINTS, Tokens.INK)


func _target(index: int, count: int) -> Vector2:
	var span: float = count * Face.AREA.x + maxi(count - 1, 0) * GAP
	var y: float = size.y - Face.AREA.y - 6.0 - (RAISE if index == _selected else 0.0)
	return Vector2((size.x - span) * 0.5 + index * (Face.AREA.x + GAP), y)


## A played or discarded card leaps up and fades out.
func _fly_away(face: Face) -> void:
	if Style.reduced_motion() or not is_inside_tree():
		face.queue_free()
		return
	var tween: Tween = face.create_tween().set_parallel()
	tween.tween_property(face, ^"position:y", face.position.y - 170.0, Style.BASE_S) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(face, ^"modulate:a", 0.0, Style.SLOW_S)
	tween.chain().tween_callback(face.queue_free)
