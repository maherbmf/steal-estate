# Esc / Start menu. Frees the mouse and stops input; the world keeps running,
# as it will have to in multiplayer. Local only.
extends CanvasLayer

const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")

@export var input: LocalInput
@export var camera: CameraRig
@export var panel: Control
@export var title: Label
@export var resume_button: Button
@export var quit_button: Button


func _ready() -> void:
	panel.theme = Style.theme()
	(panel.get_child(0) as Control).add_theme_stylebox_override(&"panel",
			Style.box(Tokens.PAPER, 40.0, 30, 14.0, 7))
	title.label_settings = null
	title.add_theme_font_override(&"font", Style.heavy_font())
	title.add_theme_font_size_override(&"font_size", 72)
	title.add_theme_color_override(&"font_color", Tokens.INK)
	(title.get_parent() as Control).add_theme_constant_override(&"separation", 22)
	Style.juice(resume_button)
	Style.juice(quit_button)
	Style.paint_button(quit_button, Tokens.ALARM_RED)
	title.text = tr("MENU_PAUSED")
	title.visible = false
	var heading: HBoxContainer = Picto.strip(title.get_parent(), ["pause"], 110.0)
	heading.get_parent().move_child(heading, 0)
	Picto.on_button(resume_button, "play")
	Picto.on_button(quit_button, "power")
	resume_button.text = tr("MENU_RESUME")
	quit_button.text = tr("MENU_QUIT")
	resume_button.pressed.connect(_set_open.bind(false))
	quit_button.pressed.connect(get_tree().quit)
	panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		_set_open(not panel.visible)
	elif event is InputEventMouseButton and event.is_pressed() and not panel.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_open(open: bool) -> void:
	panel.visible = open
	input.enabled = not open
	camera.look_enabled = not open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		resume_button.grab_focus()
		Style.pop(panel.get_child(0) as Control, 0.9)
