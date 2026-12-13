# The card choice and the payoffs: two cards to pick from, and coins that fly to your vault total
# when your buildings pay. Local only.
extends CanvasLayer

const Face := preload("res://scripts/ui/card_face.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const Art := preload("res://scripts/art/card_icons.gd")
## Where the vault total sits on the HUD (designed at 1920x1080).
const VAULT_AT: Vector2 = Vector2(350, 360)

var view: MatchView
var _root: Control
var _row: HBoxContainer
var _key: String = ""


func _ready() -> void:
	layer = 2
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 40)
	_row.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_row.position = Vector2(-60, -170)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_row)
	view.session.game_event.connect(_on_event)


func _process(_delta: float) -> void:
	var offer: Array = view.session.mine.get("offer", [])
	var full: bool = view.actions.hand().size() >= Rules.i(&"hand.limit")
	_row.visible = not offer.is_empty() and view.actions.enabled
	var key: String = "%s%s%s" % [str(offer), full, Picto.pad]
	if key == _key:
		return
	_key = key
	for child: Node in _row.get_children():
		child.queue_free()
	for index: int in offer.size():
		_row.add_child(_choice(offer[index], index, full))


## One card with the key that takes it underneath.
func _choice(card: Dictionary, index: int, full: bool) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	var holder: Control = Control.new()
	holder.custom_minimum_size = Face.AREA
	column.add_child(holder)
	var data: Dictionary = CardDB.get_card(card["id"])
	var face: Face = Face.new()
	face.id = card["id"]
	face.title = tr(data["name_key"])
	face.type_color = Tokens.CARD_TYPE_COLORS[data["type"]]
	face.value = int(card["value"])
	if card["id"] == "deed" and view.layout.streets.has(card["street"]):
		var street: Dictionary = view.layout.streets[card["street"]]
		face.street_name = tr(street["name_key"])
		face.street_color = Color(street["color"] as String)
		face.street_icon = street["icon"]
	face.modulate.a = 0.45 if full else 1.0
	holder.add_child(face)
	var key_name: String = ["Z", "X"][index]
	if Picto.pad:
		key_name = ["◀", "▶"][index]
	var key: Label = UiKit.label(column, "✖" if full else key_name, 44,
			Tokens.ALARM_RED if full else Tokens.PAPER)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.add_theme_color_override(&"font_outline_color", Tokens.INK)
	key.add_theme_constant_override(&"outline_size", 14)
	return column


func _on_event(type: String, data: Dictionary) -> void:
	var me: int = view.session.my_id()
	if type == "income" and data.get("player", 0) == me:
		var from: Array = data.get("buildings", [])
		for i: int in mini(from.size(), 6):
			_fly(_on_screen(view.layout.buildings[from[i]]["door"] + Vector3.UP * 3.0), i * 0.08)
		_amount("+%sK" % String.num(float(data.get("amount", 0.0)), 1).trim_suffix(".0"))
	elif type == "claim_done" and data.get("player", 0) == me:
		for i: int in 8:
			_fly(_root.size * 0.5, i * 0.05)


## Screen position of a world point; points behind the camera come in from the bottom edge.
func _on_screen(at: Vector3) -> Vector2:
	var camera: Camera3D = view.camera.camera
	if camera.is_position_behind(at):
		return Vector2(_root.size.x * 0.5, _root.size.y)
	return camera.unproject_position(at).clamp(Vector2.ZERO, _root.size)


func _fly(from: Vector2, delay: float) -> void:
	var coin: TextureRect = Art.rect(_root, Art.icon("coin"), 64.0)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.position = from
	var tween: Tween = coin.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(coin, "position", VAULT_AT, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(coin.queue_free)


func _amount(text: String) -> void:
	var label: Label = UiKit.label(_root, text, 72, Tokens.LOOT_GOLD)
	label.add_theme_color_override(&"font_outline_color", Tokens.INK)
	label.add_theme_constant_override(&"outline_size", 18)
	label.position = VAULT_AT + Vector2(150, -20)
	var tween: Tween = label.create_tween()
	tween.tween_interval(0.5)
	tween.tween_property(label, "position:y", label.position.y - 90.0, 1.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)
