# End of the match: the winner's street behind, and the front page of the paper: who won, what
# everybody made, and one true, funny line each.
# Local only.
class_name ResultsScreen
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Confetti := preload("res://scripts/ui/confetti.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const MetaIcons := preload("res://scripts/meta/meta_icons.gd")

var data: Dictionary


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var rows: Array = data["rows"]
	if is_instance_valid(Game.view):
		Game.view.honour(rows[0]["slot"])
		for entry: Array in Houses.on_street(Game.session.state["houses"], rows[0]["slot"]):
			if Game.view.houses.has(entry[0]):
				(Game.view.houses[entry[0]] as HouseView).feel("happy", 600.0)
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 6
	add_child(canvas)
	var confetti: Control = Confetti.new()
	confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(confetti)
	var edge: MarginContainer = MarginContainer.new()
	edge.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	edge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	edge.add_theme_constant_override(&"margin_right", 72)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(edge)
	var column: VBoxContainer = UiKit.sheet(edge)
	column.custom_minimum_size.x = 800
	column.add_theme_constant_override(&"separation", 8)
	(column.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var winners: Array = data.get("winners", [])
	var names: PackedStringArray = []
	for row: Dictionary in rows:
		if winners.has(row["id"]):
			names.append(str(row["name"]))
	var paper: Label = UiKit.typed(column, tr("RESULTS_PAPER"), 25, Tokens.INK_SOFT)
	paper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.rule(column, 2)
	var title: Label = UiKit.label(column, tr("RESULTS_WINS" if names.size() == 1 else "RESULTS_DRAW") % " + ".join(names), 60)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 800
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.rule(column, 5)
	for index: int in rows.size():
		_row(column, rows[index], index)
	_progress(column)

	UiKit.gap(column, 14)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 20)
	column.add_child(buttons)
	if Net.is_host():
		UiKit.button(buttons, tr("RESULTS_AGAIN"), Game.start_match, "main", UiKit.TEXT).grab_focus.call_deferred()
		UiKit.button(buttons, tr("RESULTS_TOWN"), Game.back_to_town)
	else:
		UiKit.typed(buttons, tr("LOBBY_WAIT"), UiKit.SMALL, Tokens.ALARM_RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var leave: Button = UiKit.button(buttons, tr("MENU_LEAVE"), Game.to_menu.bind(""))
	if not Net.is_host():
		leave.grab_focus.call_deferred()


func _row(parent: Node, row: Dictionary, index: int) -> void:
	var mine: bool = Game.session != null and row["id"] == Game.session.my_id()
	var ink: Color = Tokens.ALARM_RED if mine else Tokens.INK
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.ruled(9.0))
	parent.add_child(holder)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 20)
	holder.add_child(line)
	Art.rect(line, Art.portrait(row.get("character", "oinkers")), 108.0 if index == 0 else 72.0)
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override(&"separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(text)
	var who: HBoxContainer = HBoxContainer.new()
	who.add_theme_constant_override(&"separation", 12)
	text.add_child(who)
	Art.rect(who, Art.player_symbol(Tokens.PLAYER_SYMBOLS[int(row["slot"])],
			Tokens.on_paper(Tokens.PLAYER_COLORS[int(row["slot"])])), 24.0)
	UiKit.label(who, str(row["name"]), UiKit.TEXT, ink)
	var words: Label = UiKit.label(text, _closing(row.get("line", {})), 27, Tokens.INK_SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var coins: Label = UiKit.typed(line, "$%d" % row["coins"], 56 if index == 0 else 40, ink)
	coins.custom_minimum_size.x = 180
	coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## The closing line the host picked, in this player's language.
func _closing(line: Dictionary) -> String:
	if line.is_empty():
		return ""
	var args: Array = []
	for value: Variant in line.get("args", []):
		args.append(tr(value) if value is String and (value as String).begins_with("KIND_") else value)
	var text: String = tr(str(line["key"]))
	return text % args if not args.is_empty() else text


## This match added to the stat card, and any achievement it just unlocked.
func _progress(parent: Node) -> void:
	# A match with computer test players is only a test.
	if Game.session == null or (Game.host != null and Game.host.test_players != null):
		return
	var fresh: Array[String] = Profile.record_match(data, Game.session.my_id())
	if fresh.is_empty():
		return
	UiKit.gap(parent, 6)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 14)
	parent.add_child(line)
	for id: String in fresh.slice(0, 4):
		var medal: TextureRect = Art.rect(line, MetaIcons.achievement(id), 68.0)
		medal.tooltip_text = tr("ACH_" + id.to_upper())
		medal.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.label(line, "%s: %s" % [tr("META_NEW"), tr("ACH_" + fresh[0].to_upper())], UiKit.SMALL)
