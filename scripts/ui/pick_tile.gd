# A big square-ish button with a picture over a name, used by the lobby pickers. The chosen one
# is filled with its colour and carries a tick, so it does not rely on colour alone.
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")


static func create(parent: Node, texture: Texture2D, title: String, chosen: bool, area: Vector2,
		picture: float, color: Color) -> Button:
	# Small tiles are picture only; the name is the tooltip.
	var small: bool = area.x < 150.0
	var tile: Button = Button.new()
	tile.custom_minimum_size = area
	var fill: Color = color if chosen else Color.WHITE
	Style.paint_button(tile, fill)
	Style.juice(tile)
	parent.add_child(tile)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(column)
	Art.rect(column, texture, picture)
	if small:
		tile.tooltip_text = title
	else:
		var name_label: Label = Label.new()
		name_label.text = title
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override(&"font", Style.heavy_font())
		name_label.add_theme_font_size_override(&"font_size", 28)
		name_label.add_theme_color_override(&"font_color", Style.text_on(fill))
		column.add_child(name_label)
	if not chosen:
		# A stripe of the card's type colour, so frames read the same here as in the hand.
		var stripe: Panel = Panel.new()
		stripe.add_theme_stylebox_override(&"panel", Style.box(color, 0.0, 6, 0.0, 3))
		stripe.position = Vector2(14, 10)
		stripe.size = Vector2(34, 16)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(stripe)
	else:
		var badge: Panel = Panel.new()
		badge.add_theme_stylebox_override(&"panel", Style.box(Tokens.INK, 0.0, 24, 0.0, 3))
		badge.position = Vector2(area.x - 36, -12)
		if small:
			badge.pivot_offset = Vector2(36, 12)
			badge.scale = Vector2(0.7, 0.7)
		badge.size = Vector2(48, 48)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.draw.connect(func() -> void:
			badge.draw_polyline(PackedVector2Array([Vector2(11, 25), Vector2(21, 34), Vector2(37, 15)]),
					Tokens.PAPER, 7.0, true))
		tile.add_child(badge)
	return tile
