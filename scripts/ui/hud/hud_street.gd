# Your street as a strip of paper at the bottom of the screen: what you have, what the next payday
# adds, and the six lots (the shop's sign and its storeys; red when in a set of three). Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const CELL: float = 82.0

var view: MatchView
var session: ClientSession

var _row: HBoxContainer
var _cells: Array[Control] = []
var _coins: Label
var _next: Label
var _shown: int = -1
var _key: String = ""
var _street: Array = []
var _golden: Dictionary = {}


func _ready() -> void:
	var box: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = Style.sheet(18.0)
	look.content_margin_left = 34.0
	look.content_margin_right = 28.0
	look.content_margin_bottom = 34.0
	box.add_theme_stylebox_override(&"panel", look)
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = 12
	box.offset_top = 12
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 8)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_row)
	_coins = UiKit.typed(_row, "$0", 62)
	_coins.custom_minimum_size.x = 176
	var due: VBoxContainer = VBoxContainer.new()
	due.add_theme_constant_override(&"separation", -4)
	due.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	due.custom_minimum_size.x = 118
	due.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(due)
	_next = UiKit.typed(due, "+0", 36, Tokens.ALARM_RED)
	UiKit.typed(due, tr("HUD_DUE"), 23, Tokens.INK_SOFT)
	for index: int in Rules.i(&"houses.lots"):
		var cell: Control = Control.new()
		cell.custom_minimum_size = Vector2(CELL, CELL)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		cell.draw.connect(_draw_cell.bind(cell, index))
		_row.add_child(cell)
		_cells.append(cell)


func _process(_delta: float) -> void:
	var me: Dictionary = session.me()
	visible = not me.is_empty() and session.phase() != MatchSim.Phase.WARMUP
	if not visible:
		return
	var coins: int = me["coins"]
	if coins != _shown:
		if coins > _shown and _shown >= 0:
			Style.nudge(_coins)
		_shown = coins
		_coins.text = "$%d" % coins
	_street = session.street(me["slot"])
	_golden = Houses.in_sets(_street)
	var key: String = str(_street.map(func(entry: Array) -> Array:
		return [entry[0], entry[1]["lot"], entry[1].get("fake", false)]), _golden.keys(), session.rent_factor())
	if key != _key:
		_key = key
		_next.text = "+$%d" % (Houses.rent(_street) * session.rent_factor())
		Style.nudge(_next)
		for cell: Control in _cells:
			cell.queue_redraw()


func _draw_cell(cell: Control, index: int) -> void:
	var entry: Array = []
	for one: Array in _street:
		if one[1]["lot"] == index:
			entry = one
	var area: Rect2 = Rect2(Vector2.ZERO, cell.size)
	if entry.is_empty():
		cell.draw_rect(area.grow(-1.0), Color(Tokens.INK, 0.28), false, 2.0)
		return
	var house: Dictionary = entry[1]
	var in_set: bool = _golden.has(entry[0])
	# A set is filled in, not only coloured, so it does not rely on the colour alone.
	var ink: Color = Tokens.PAPER if in_set else Tokens.INK
	if in_set:
		cell.draw_rect(area, Tokens.ALARM_RED)
	else:
		cell.draw_rect(area.grow(-1.5), Tokens.INK, false, 3.0)
	var texture: Texture2D = Art.house(house["kind"], house["floors"], ink)
	var tall: float = CELL - 8.0
	var wide: float = tall * texture.get_width() / texture.get_height()
	cell.draw_texture_rect(texture, Rect2((CELL - wide) * 0.5, 4.0, wide, tall), false,
			Color(1, 1, 1, 0.4) if house.get("fake", false) else Color.WHITE)
	if house.get("fake", false):
		cell.draw_texture_rect(Art.icon("rival", Tokens.ALARM_RED), Rect2(CELL - 36, CELL - 36, 32, 32), false)
