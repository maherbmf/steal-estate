# End of match: placements, a callout for everyone, the playtest summary, rematch. Local only.
class_name ResultsScreen
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Backdrop := preload("res://scripts/ui/backdrop.gd")
const Confetti := preload("res://scripts/ui/confetti.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const MetaIcons := preload("res://scripts/meta/meta_icons.gd")

var data: Dictionary


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var column: VBoxContainer = UiKit.centered(self, 6)
	column.custom_minimum_size.x = 1280
	column.add_theme_constant_override(&"separation", 22)
	UiKit.behind(column, Backdrop.new())
	var confetti: Control = Confetti.new()
	confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.get_parent().get_parent().get_parent().add_child(confetti)
	var heading: HBoxContainer = Picto.strip(column, ["trophy"], 120.0)
	heading.tooltip_text = tr("RESULTS_TITLE")
	heading.mouse_filter = Control.MOUSE_FILTER_PASS
	_progress(heading)

	var rows: Array = data["rows"]
	var podium: HBoxContainer = HBoxContainer.new()
	podium.alignment = BoxContainer.ALIGNMENT_CENTER
	podium.add_theme_constant_override(&"separation", 22)
	column.add_child(podium)
	for index: int in [1, 0, 2]:
		if index < rows.size():
			_stand(podium, rows[index], index)
	if rows.size() > 3:
		var rest: HBoxContainer = HBoxContainer.new()
		rest.alignment = BoxContainer.ALIGNMENT_CENTER
		rest.add_theme_constant_override(&"separation", 16)
		column.add_child(rest)
		for index: int in range(3, rows.size()):
			_also_ran(rest, rows[index], index)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 26)
	column.add_child(buttons)
	if Net.is_host():
		var again: Button = UiKit.button(buttons, tr("RESULTS_REMATCH"), Game.start_match, 44)
		Picto.on_button(again, "rematch", 60).grab_focus.call_deferred()
	# The full numbers are for playtest notes, so they go to the clipboard rather than the screen.
	var copy: Button = UiKit.button(buttons, tr("RESULTS_COPY"),
			func() -> void: DisplayServer.clipboard_set(data["summary"]))
	copy.tooltip_text = tr("RESULTS_COPY_TIP")
	UiKit.Style.paint_button(Picto.on_button(copy, "copy"), Tokens.SKY)
	var leave: Button = UiKit.button(buttons, tr("MENU_LEAVE"), Game.to_menu.bind(""))
	UiKit.Style.paint_button(Picto.on_button(leave, "leave"), Tokens.ALARM_RED)
	if not Net.is_host():
		leave.grab_focus.call_deferred()


## This match added to the stat card, and any achievement it just unlocked. Shown beside the
## trophy so the screen grows no taller.
func _progress(heading: HBoxContainer) -> void:
	if Game.session == null:
		return
	var fresh: Array[String] = Profile.record_match(data, Game.session.my_id())
	if (data["rows"] as Array).size() < 2:
		return
	var card: Dictionary = Profile.public_card()
	Picto.strip(heading, ["=%d" % card["wins"], "crown", "=%d%%" % card["win_rate"], "stars",
			"=%d" % card["best_streak"]], 52.0)
	for id: String in fresh.slice(0, 5):
		var medal: TextureRect = Art.rect(heading, MetaIcons.achievement(id), 96.0)
		medal.tooltip_text = "%s: %s" % [tr("META_NEW"), tr("ACH_" + id.to_upper())]
		medal.mouse_filter = Control.MOUSE_FILTER_PASS


## One podium place: portrait, name, block with the numbers, awards.
func _stand(parent: Node, row: Dictionary, index: int) -> void:
	var colors: Array[Color] = [Tokens.LOOT_GOLD, Tokens.STEEL.lightened(0.35),
			Tokens.LOOT_GOLD.lerp(Tokens.ALARM_RED, 0.45).lightened(0.15)]
	var stack: VBoxContainer = VBoxContainer.new()
	stack.custom_minimum_size.x = 400
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.add_theme_constant_override(&"separation", 6)
	parent.add_child(stack)
	if index == 0:
		var crown: TextureRect = Art.rect(stack, Art.icon("crown"), 48.0)
		crown.custom_minimum_size.y = 42
	Art.rect(stack, Art.portrait(row.get("character", "oinkers")), 136.0 if index == 0 else 112.0)
	var who: HBoxContainer = HBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(who)
	_symbol(who, row, index)
	UiKit.label(who, str(row["name"]), UiKit.TEXT, Tokens.INK)
	var block: PanelContainer = PanelContainer.new()
	block.add_theme_stylebox_override(&"panel", UiKit.Style.box(colors[index], 10.0, 16, 8.0, 5))
	block.custom_minimum_size.y = [178.0, 150.0, 132.0][index]
	stack.add_child(block)
	var numbers: VBoxContainer = VBoxContainer.new()
	numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	numbers.add_theme_constant_override(&"separation", -6)
	block.add_child(numbers)
	UiKit.label(numbers, str(index + 1), [62, 50, 42][index], Tokens.INK).horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
	Picto.strip(numbers, ["coin", "=%.1fK" % row["net"]], 58.0)
	# Streets, then takedowns and deaths, on one line so the podium grows no taller.
	Picto.strip(numbers, ["street3", "=%d " % row["streets"], "crosshair",
			"=%d" % row["stats"].get("kills", 0), "stars", "=%d" % row["stats"].get("deaths", 0)], 46.0)
	var awards: VBoxContainer = VBoxContainer.new()
	awards.add_theme_constant_override(&"separation", 0)
	stack.add_child(awards)
	_medals(awards, row["awards"], 96.0)


func _also_ran(parent: Node, row: Dictionary, index: int) -> void:
	var chip: PanelContainer = PanelContainer.new()
	chip.add_theme_stylebox_override(&"panel", UiKit.Style.box(Color.WHITE, 6.0, 16, 4.0, 4))
	chip.custom_minimum_size.x = 400
	parent.add_child(chip)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 10)
	chip.add_child(line)
	UiKit.label(line, "%d." % (index + 1), UiKit.TEXT, Tokens.INK)
	Art.rect(line, Art.portrait(row.get("character", "oinkers")), 78.0)
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override(&"separation", -4)
	line.add_child(text)
	var who: HBoxContainer = HBoxContainer.new()
	text.add_child(who)
	_symbol(who, row, index)
	UiKit.label(who, "%s  %.1fK" % [row["name"], row["net"]], UiKit.SMALL, Tokens.INK)
	_medals(text, row["awards"], 56.0)
	# Takedowns and deaths beside the medals, so the chip is no taller.
	Picto.strip(line, ["crosshair", "=%d" % row["stats"].get("kills", 0), "stars",
			"=%d" % row["stats"].get("deaths", 0)], 34.0)


func _symbol(parent: Node, row: Dictionary, index: int) -> void:
	# The match is still on screen behind, so it knows each player's colour and shape.
	if not is_instance_valid(Game.view) or Game.view.session.state.is_empty():
		return
	var peer: int = row.get("id", index)
	Art.rect(parent, Art.player_symbol(Game.view.player_label(peer).left(1), Game.view.color_of(peer)), 36.0)


## A row of medals; hovering or focusing one names it underneath.
func _medals(parent: Node, awards: Array, side: float) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	parent.add_child(row)
	var caption: Label = UiKit.label(parent, " ", UiKit.SMALL, Tokens.INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for award: String in awards.slice(0, 4):
		var medal: Button = Button.new()
		medal.icon = Art.medal(Picto.AWARDS.get(award, "star"))
		medal.expand_icon = true
		medal.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		medal.custom_minimum_size = Vector2(side, side)
		medal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		medal.tooltip_text = tr(award)
		for state: StringName in [&"normal", &"hover", &"pressed"]:
			medal.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		UiKit.Style.juice(medal)
		var name_it: Callable = func() -> void: caption.text = tr(award)
		var hush: Callable = func() -> void: caption.text = " "
		medal.mouse_entered.connect(name_it)
		medal.focus_entered.connect(name_it)
		medal.mouse_exited.connect(hush)
		medal.focus_exited.connect(hush)
		row.add_child(medal)
