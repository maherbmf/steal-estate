# Esc / Start menu. Frees the mouse and stops input; the world keeps running,
# as it will have to in multiplayer. Local only.
extends CanvasLayer

@export var input: LocalInput
@export var camera: CameraRig
@export var panel: Control
@export var title: Label
@export var resume_button: Button
@export var quit_button: Button


func _ready() -> void:
	title.text = tr("MENU_PAUSED")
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
