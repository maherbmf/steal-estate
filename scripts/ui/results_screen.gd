# End of match: placements, a callout for everyone, the playtest summary, rematch. Local only.
class_name ResultsScreen
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Backdrop := preload("res://scripts/ui/backdrop.gd")
const Confetti := preload("res://scripts/ui/confetti.gd")

var data: Dictionary


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var column: VBoxContainer = UiKit.centered(self, 6)
	column.custom_minimum_size.x = 1280
	column.add_theme_constant_override(&"separation", 12)
	UiKit.behind(column, Backdrop.new())
	var confetti: Control = Confetti.new()
	confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.get_parent().get_parent().get_parent().add_child(confetti)
	UiKit.ribbon(column, tr("RESULTS_TITLE"), Tokens.LOOT_GOLD, 60)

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

	var box: PanelContainer = PanelContainer.new()
	box.add_theme_stylebox_override(&"panel", UiKit.Style.box(Color.WHITE, 10.0, 16, 0.0, 4))
	column.add_child(box)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size.y = 90 if rows.size() > 3 else 150
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.add_theme_stylebox_override(&"focus", UiKit.Style.focus_box(10))
	box.add_child(scroll)
	var summary: Label = UiKit.label(scroll, data["summary"], UiKit.SMALL, Tokens.INK)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 26)
	column.add_child(buttons)
	if Net.is_host():
		UiKit.button(buttons, tr("RESULTS_REMATCH"), Game.start_match, 44).grab_focus.call_deferred()
	var copy: Button = UiKit.button(buttons, tr("RESULTS_COPY"),
			func() -> void: DisplayServer.clipboard_set(data["summary"]))
	UiKit.Style.paint_button(copy, Tokens.SKY)
	var leave: Button = UiKit.button(buttons, tr("MENU_LEAVE"), Game.to_menu.bind(""))
	UiKit.Style.paint_button(leave, Tokens.ALARM_RED)
	if not Net.is_host():
		leave.grab_focus.call_deferred()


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
	for line: Array in [[str(index + 1), [62, 50, 42][index]], ["%.1fK" % row["net"], 42],
			["%d %s" % [row["streets"], tr("RESULTS_STREET_ONE" if row["streets"] == 1 else "RESULTS_STREETS")], UiKit.SMALL]]:
		UiKit.label(numbers, line[0], line[1], Tokens.INK).horizontal_alignment = \
				HORIZONTAL_ALIGNMENT_CENTER
	var awards: VBoxContainer = VBoxContainer.new()
	awards.custom_minimum_size.y = 92
	awards.add_theme_constant_override(&"separation", 8)
	stack.add_child(awards)
	for award: String in row["awards"].slice(0, 2):
		_chip(awards, tr(award))
	if row["awards"].size() > 2:
		var more: PackedStringArray = []
		for award: String in row["awards"].slice(2):
			more.append(tr(award))
		(awards.get_child(1) as Control).tooltip_text = ", ".join(more)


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
	var awards: PackedStringArray = []
	for award: String in row["awards"]:
		awards.append(tr(award))
	UiKit.label(text, ", ".join(awards), 28, Tokens.INK)


func _symbol(parent: Node, row: Dictionary, index: int) -> void:
	# The match is still on screen behind, so it knows each player's colour and shape.
	if not is_instance_valid(Game.view) or Game.view.session.state.is_empty():
		return
	var peer: int = row.get("id", index)
	Art.rect(parent, Art.player_symbol(Game.view.player_label(peer).left(1), Game.view.color_of(peer)), 36.0)


func _chip(parent: Node, text: String) -> void:
	var chip: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = UiKit.Style.box(Tokens.CASH_MINT, 2.0, 18, 4.0, 4)
	box.content_margin_left = 20.0
	box.content_margin_right = 20.0
	chip.add_theme_stylebox_override(&"panel", box)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(chip)
	UiKit.label(chip, text, UiKit.SMALL, Tokens.INK)
