# Your police file: photograph, record, and the seals you have earned. Hovering or focusing a seal
# names it. Local only.
extends Node

signal closed

const Art := preload("res://scripts/art/card_icons.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const Icons := preload("res://scripts/meta/meta_icons.gd")

var _caption: Label


func _ready() -> void:
	Profile.check_achievements()
	Profile.save()
	var column: VBoxContainer = UiKit.centered(self, 8)
	UiKit.dim(column)
	column.custom_minimum_size.x = 1320
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 44)
	column.add_child(top)
	Art.rect(top, Art.portrait(Settings.get_value("player", "character", "oinkers")), 250.0)
	var file: VBoxContainer = VBoxContainer.new()
	file.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	file.add_theme_constant_override(&"separation", 14)
	top.add_child(file)
	UiKit.heading(file, Game.player_name(), 60)
	var stats: Dictionary = Profile.public_card()
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 56)
	grid.add_theme_constant_override(&"v_separation", 2)
	file.add_child(grid)
	_stat(grid, "META_WINS", str(stats["wins"]))
	_stat(grid, "META_WIN_RATE", "%d%%" % stats["win_rate"])
	_stat(grid, "META_STOLEN", str(stats["stolen"]))
	_stat(grid, "META_SAVED", str(stats["saved"]))
	_stat(grid, "META_TACKLES", str(stats["tackles"]))
	_stat(grid, "META_STREAK", str(stats["best_streak"]))
	var favourite: String = stats["favourite"]
	if not favourite.is_empty():
		_stat(grid, "META_FAVOURITE", tr("CARD_" + favourite.to_upper()))
	UiKit.gap(column, 6)
	UiKit.rule(column, 2)
	var medals: GridContainer = GridContainer.new()
	medals.columns = 11
	medals.add_theme_constant_override(&"h_separation", 22)
	medals.add_theme_constant_override(&"v_separation", 14)
	column.add_child(medals)
	for entry: Dictionary in Profile.achievements():
		_medal(medals, entry)
	_caption = UiKit.typed(column, " ", UiKit.SMALL)
	UiKit.button(column, tr("MENU_BACK"), _close, "main").size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	(column.get_child(-1) as Button).grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _stat(parent: Node, key: String, value: String) -> void:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", UiKit.Style.ruled(4.0))
	holder.custom_minimum_size.x = 460
	parent.add_child(holder)
	var row: HBoxContainer = HBoxContainer.new()
	holder.add_child(row)
	UiKit.label(row, tr(key), UiKit.SMALL).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.typed(row, value, 32)


func _medal(parent: Node, entry: Dictionary) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	parent.add_child(box)
	var got: bool = Profile.is_unlocked(entry["id"])
	var medal: Button = Button.new()
	medal.icon = Icons.achievement(entry["id"], got)
	medal.expand_icon = true
	medal.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal.custom_minimum_size = Vector2(98, 92)
	medal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		medal.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	medal.add_theme_stylebox_override(&"focus", UiKit.Style.focus_box())
	box.add_child(medal)
	var have: float = minf(Profile.stat(entry["stat"]), float(entry["at"]))
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = float(entry["at"])
	bar.value = have
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(98, 9)
	box.add_child(bar)
	var text: String = "%s  %d/%d" % [tr("ACH_" + str(entry["id"]).to_upper()), int(have), int(entry["at"])]
	var name_it: Callable = func() -> void: _caption.text = text
	medal.mouse_entered.connect(name_it)
	medal.focus_entered.connect(name_it)
