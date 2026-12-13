# The trial screens in the main menu: course select with best times, and the first-launch offer
# of the tutorial. Pictures first; local only.
extends CanvasLayer

const Run := preload("res://scripts/trials/trial_run.gd")
const Times := preload("res://scripts/trials/trial_times.gd")
const Art := preload("res://scripts/art/card_icons.gd")
const Picto := preload("res://scripts/ui/picto.gd")
## What each course is about, in pictures.
const ABOUT: Dictionary = {
	"first_job": ["flag", "bag", "tackle", "dial", "vault"],
	"sticky_street": ["glue_trap", "dial", "dial"],
	"big_night": ["alarm", "smoke_bomb", "dial", "dial", "dial"],
}

## True for the first-launch question instead of the course list.
var offer: bool = false


func _ready() -> void:
	layer = 8
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Tokens.VAULT_NAVY, 0.92)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var page: VBoxContainer = VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 28)
	centre.add_child(page)
	if offer:
		_build_offer(page)
	else:
		_build_list(page)


func _build_offer(page: VBoxContainer) -> void:
	var column: VBoxContainer = UiKit.panel(page)
	column.custom_minimum_size.x = 900
	UiKit.ribbon(column, tr("TRIAL_1"))
	Picto.strip(column, ["door", "flag", ">", "bag", "vault", ">", "dial", "deed", ">", "vault"], 72.0)
	var play: Button = UiKit.button(column, tr("TRIAL_PLAY"), _play.bind("first_job"), 56)
	UiKit.Style.paint_button(Picto.on_button(play, "play", 80), Tokens.CASH_MINT)
	play.grab_focus.call_deferred()
	UiKit.button(column, tr("TRIAL_SKIP"), _close, UiKit.SMALL).size_flags_horizontal \
			= Control.SIZE_SHRINK_CENTER


func _build_list(page: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 32)
	page.add_child(row)
	var number: int = 0
	for course: Dictionary in Run.courses():
		number += 1
		var column: VBoxContainer = UiKit.panel(row)
		column.custom_minimum_size.x = 500
		UiKit.ribbon(column, str(number), Tokens.LOOT_GOLD, 64)
		var title: Label = UiKit.label(column, tr(course["name_key"]), 44, Tokens.INK)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Picto.strip(column, ABOUT.get(course["id"], []), 62.0)
		var best: float = Times.best(course["id"])
		var earned: int = Times.stars(course, best)
		var stars: HBoxContainer = HBoxContainer.new()
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(stars)
		for index: int in 3:
			var star: TextureRect = Art.rect(stars, Art.icon("star"), 92.0)
			star.modulate = Color.WHITE if index < earned else Color(0, 0, 0, 0.2)
		Picto.strip(column, ["trophy", "=" + Times.text(best)], 56.0)
		# The time to beat for the next star.
		if earned < 3:
			Picto.strip(column, ["hourglass", "=" + Times.text(course["stars_s"][earned]), ">", "star"], 44.0)
		var play: Button = UiKit.button(column, tr("TRIAL_PLAY"), _play.bind(course["id"]), 44)
		UiKit.Style.paint_button(Picto.on_button(play, "play", 60), Tokens.CASH_MINT)
		if number == 1:
			play.grab_focus.call_deferred()
	var back: Button = UiKit.button(page, tr("TRIAL_BACK"), _close, UiKit.SMALL)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Picto.on_button(back, "leave", 44)


func _play(course_id: String) -> void:
	_remember()
	Game.start_trial(course_id)


func _close() -> void:
	_remember()
	queue_free()


## The offer is made once.
func _remember() -> void:
	if offer:
		Settings.set_value("trials", "offered", true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
