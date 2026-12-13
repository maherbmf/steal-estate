# The public stat card and the achievements. Mostly pictures and numbers; hovering or focusing
# names a thing. Local only.
extends Node

signal closed

const Art := preload("res://scripts/art/card_icons.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const Icons := preload("res://scripts/meta/meta_icons.gd")
const Picto := preload("res://scripts/ui/picto.gd")

var _caption: Label


func _ready() -> void:
	Profile.check_achievements()
	Profile.save()
	var column: VBoxContainer = UiKit.centered(self, 8)
	UiKit.dim(column)
	column.custom_minimum_size.x = 1300

	var card: HBoxContainer = HBoxContainer.new()
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_theme_constant_override(&"separation", 22)
	column.add_child(card)
	Art.rect(card, Art.portrait(Settings.get_value("player", "character", "oinkers")), 130.0)
	var stats: Dictionary = Profile.public_card()
	_stat(card, "trophy", str(stats["wins"]), "META_WINS")
	_stat(card, "crown", "%d%%" % stats["win_rate"], "META_WIN_RATE")
	_stat(card, "dial", str(stats["heists"]), "META_HEISTS")
	_stat(card, "tackle", str(stats["tackles"]), "META_TACKLES")
	_stat(card, "vault", "%dK" % roundi(stats["banked"]), "META_BANKED")
	_stat(card, "stars", str(stats["best_streak"]), "META_STREAK")
	var favourite: String = stats["favourite"]
	_stat(card, favourite if not favourite.is_empty() else "payday",
			"♥" if not favourite.is_empty() else "-", "META_FAVOURITE")

	var grid: GridContainer = GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)
	for entry: Dictionary in Profile.achievements():
		_medal(grid, entry)

	_caption = UiKit.label(column, " ", UiKit.SMALL, Tokens.INK)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back: Button = UiKit.button(column, tr("META_BACK"), _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Picto.on_button(back, "leave")
	back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _stat(parent: Node, icon: String, value: String, key: String) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size.x = 128
	box.tooltip_text = tr(key)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(box)
	Art.rect(box, Art.icon(icon), 72.0)
	UiKit.label(box, value, UiKit.TEXT, Tokens.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _medal(parent: Node, entry: Dictionary) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	parent.add_child(box)
	var got: bool = Profile.is_unlocked(entry["id"])
	var medal: Button = Button.new()
	medal.icon = Icons.achievement(entry["id"])
	medal.expand_icon = true
	medal.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal.custom_minimum_size = Vector2(112, 92)
	medal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		medal.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if not got:
		medal.self_modulate = Color(0.25, 0.25, 0.3, 0.45)
	UiKit.Style.juice(medal)
	box.add_child(medal)
	var have: float = minf(Profile.stat(entry["stat"]), float(entry["at"]))
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = float(entry["at"])
	bar.value = have
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(112, 12)
	box.add_child(bar)
	var text: String = "%s  %d/%d" % [tr("ACH_" + str(entry["id"]).to_upper()), int(have), int(entry["at"])]
	var name_it: Callable = func() -> void: _caption.text = text
	medal.mouse_entered.connect(name_it)
	medal.focus_entered.connect(name_it)
