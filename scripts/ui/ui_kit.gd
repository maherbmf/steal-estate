# Small helpers so screens built in code look alike. Minimum text is about 2.5% of screen height.
class_name UiKit
extends RefCounted

const Style := preload("res://scripts/art/ui_theme.gd")

const TITLE: int = 72
const HEAD: int = 46
const TEXT: int = 36
const SMALL: int = 29


static func label(parent: Node, text: String, size: int = TEXT, color: Color = Tokens.INK) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_override(&"font", Style.heavy_font() if size >= TEXT else Style.body_font())
	node.add_theme_font_size_override(&"font_size", size)
	node.add_theme_color_override(&"font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(node)
	return node


## Figures and small print, typed.
static func typed(parent: Node, text: String, size: int = SMALL, color: Color = Tokens.INK) -> Label:
	var node: Label = label(parent, text, size, color)
	node.add_theme_font_override(&"font", Style.type_font())
	return node


## A choice on a page: a line of text.
static func line(parent: Node, text: String, action: Callable, size: int = HEAD) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.pressed.connect(action)
	node.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Style.line_button(node, size)
	parent.add_child(node)
	return node


## A boxed button: "main", "plain", "danger" or "chosen".
static func button(parent: Node, text: String, action: Callable, kind: String = "plain", size: int = SMALL) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.add_theme_font_size_override(&"font_size", size)
	node.pressed.connect(action)
	Style.box_button(node, kind)
	parent.add_child(node)
	return node


static func rule(parent: Node, thick: int = 4) -> ColorRect:
	var node: ColorRect = ColorRect.new()
	node.color = Tokens.INK
	node.custom_minimum_size.y = thick
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func gap(parent: Node, tall: float) -> void:
	var node: Control = Control.new()
	node.custom_minimum_size.y = tall
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)


## A rubber stamp, set at an angle. Put it in a holder that does not lay out its children.
static func stamp(parent: Node, text: String, size: int, degrees: float = -12.0) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_override(&"font", Style.sign_font())
	node.add_theme_font_size_override(&"font_size", size)
	node.add_theme_color_override(&"font_color", Tokens.ALARM_RED)
	var edge: StyleBoxFlat = Style.frame(maxi(size / 11, 3), Tokens.ALARM_RED, size * 0.1)
	edge.content_margin_left = size * 0.34
	edge.content_margin_right = size * 0.34
	node.add_theme_stylebox_override(&"normal", edge)
	node.rotation_degrees = degrees
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func sheet(parent: Node, pad: float = 48.0) -> VBoxContainer:
	var holder: PanelContainer = PanelContainer.new()
	holder.theme = Style.theme()
	holder.add_theme_stylebox_override(&"panel", Style.sheet(pad))
	parent.add_child(holder)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	holder.add_child(column)
	Style.pop(holder)
	return column


## A full-screen layer with one centred sheet. Returns the sheet's column.
static func centered(parent: Node, layer: int = 5) -> VBoxContainer:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = layer
	parent.add_child(canvas)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(centre)
	return sheet(centre)


## The canvas layer a centred sheet lives on.
static func layer_of(column: VBoxContainer) -> CanvasLayer:
	return column.get_parent().get_parent().get_parent() as CanvasLayer


## Darkens what is behind a sheet.
static func dim(column: VBoxContainer) -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Tokens.NIGHT, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var canvas: CanvasLayer = layer_of(column)
	canvas.add_child(shade)
	canvas.move_child(shade, 0)


## The head of a page: its title over a thick rule.
static func heading(parent: Node, text: String, size: int = TITLE) -> Label:
	var node: Label = label(parent, text, size)
	rule(parent)
	return node


## For what cannot be undone: the first press only asks, the second does it. Calms down after 3 s.
static func ask_first(button: Button, question: String, action: Callable) -> void:
	var usual: String = button.text
	for wired: Dictionary in button.pressed.get_connections():
		if wired["callable"] == action:
			button.pressed.disconnect(action)
	button.pressed.connect(func() -> void:
		if button.has_meta(&"asked"):
			action.call()
			return
		button.set_meta(&"asked", true)
		button.text = question
		await button.get_tree().create_timer(3.0).timeout
		if is_instance_valid(button):
			button.remove_meta(&"asked")
			button.text = usual)


static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
