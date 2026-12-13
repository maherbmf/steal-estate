# Debug readout for the movement test: speed, state, stamina, controls hint. Local only.
extends CanvasLayer

const Picto := preload("res://scripts/ui/picto.gd")

@export var player: Player
@export var speed_label: Label
@export var state_label: Label
@export var stamina_bar: ProgressBar
@export var hint_label: Label


func _ready() -> void:
	# The controls hint as pictures: click to play, pause, tuning panel.
	hint_label.visible = false
	Picto.strip(hint_label.get_parent(), ["mouse", ">", "walk", "=  ", "#Esc", "pause", "=  ", "#F1", "dial"],
			56.0).alignment = BoxContainer.ALIGNMENT_BEGIN
	for part: Array in [[&"background", Tokens.INK], [&"fill", Tokens.CASH_MINT]]:
		var style: StyleBoxFlat = UiKit.Style.box(part[1], 0.0, 12, 0.0, 4)
		stamina_bar.add_theme_stylebox_override(part[0], style)


func _process(_delta: float) -> void:
	speed_label.text = tr("HUD_SPEED") % Vector2(player.velocity.x, player.velocity.z).length()
	state_label.text = tr("HUD_STATE") % String(Player.State.keys()[player.state]).to_lower()
	stamina_bar.max_value = Rules.f(&"move.stamina_s")
	stamina_bar.value = player.stamina.left_s
