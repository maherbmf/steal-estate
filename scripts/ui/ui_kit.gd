# Small helpers so screens built in code look alike. Minimum text is about 3% of screen height.
class_name UiKit
extends RefCounted

const Style := preload("res://scripts/art/ui_theme.gd")

const TEXT: int = 36
const SMALL: int = 31
const TITLE: int = 80


## Light text gets an ink outline so it reads over anything; dark text is for paper panels.
static func label(parent: Node, text: String, size: int = TEXT, color: Color = Tokens.PAPER) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_override(&"font", Style.heavy_font() if size >= TEXT else Style.body_font())
	node.add_theme_font_size_override(&"font_size", size)
	node.add_theme_color_override(&"font_color", color)
	if color.get_luminance() > 0.3:
		node.add_theme_color_override(&"font_outline_color", Tokens.INK)
		node.add_theme_constant_override(&"outline_size", maxi(8, size / 5))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func button(parent: Node, text: String, action: Callable, size: int = TEXT) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", size)
	node.pressed.connect(action)
	Style.juice(node)
	parent.add_child(node)
	return node


static func style(color: Color, pad: float = 16.0) -> StyleBoxFlat:
	return Style.box(color, pad)


static func panel(parent: Node, color: Color = Tokens.PAPER) -> VBoxContainer:
	var holder: PanelContainer = PanelContainer.new()
	holder.theme = Style.theme()
	holder.add_theme_stylebox_override(&"panel", Style.box(color, 32.0, 30, 14.0, 7))
	parent.add_child(holder)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	holder.add_child(column)
	Style.pop(holder, 0.9)
	return column


## A full-screen layer with one centred panel. Returns the panel's column.
static func centered(parent: Node, layer: int = 5) -> VBoxContainer:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = layer
	parent.add_child(canvas)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(centre)
	return panel(centre)


## Puts something full-screen behind a centred panel.
static func behind(column: VBoxContainer, node: Control) -> void:
	var canvas: Node = column.get_parent().get_parent().get_parent()
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(node)
	canvas.move_child(node, 0)


## Darkens the running match behind a menu.
static func dim(column: VBoxContainer) -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Tokens.VAULT_NAVY, 0.6)
	behind(column, shade)


## A paper-coloured heading ribbon.
static func ribbon(parent: Node, text: String, color: Color = Tokens.LOOT_GOLD, size: int = TITLE) -> Label:
	var holder: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = Style.box(color, 6.0, 20, 9.0, 6)
	box.content_margin_left = 48.0
	box.content_margin_right = 48.0
	holder.add_theme_stylebox_override(&"panel", box)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(holder)
	var node: Label = label(holder, text, size, Style.text_on(color))
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node


static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
