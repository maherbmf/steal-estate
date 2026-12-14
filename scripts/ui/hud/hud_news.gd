# The news: a headline cut from the paper for the few moments that matter, typed slips for the rest. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const LINE_S: float = 3.2

var view: MatchView
var session: ClientSession

var _lines: VBoxContainer = VBoxContainer.new()
var _big: VBoxContainer = VBoxContainer.new()
var _big_left: float = 0.0


func _ready() -> void:
	_lines.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lines.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_lines.offset_left = -48
	_lines.offset_right = -48
	_lines.offset_top = 40
	_lines.add_theme_constant_override(&"separation", 10)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lines)
	_big.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_big.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_big.offset_top = 148
	_big.add_theme_constant_override(&"separation", 4)
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_big)


func _process(delta: float) -> void:
	_big_left -= delta
	if _big_left <= 0.0 and _big.get_child_count() > 0:
		UiKit.clear(_big)


func event(type: String, data: Dictionary) -> void:
	if session.state.size() < StateBuilder.SECTIONS.size() and type != "toast":
		return
	var me: int = session.my_id()
	var who: int = int(data.get("player", 0))
	var kind: String = tr("KIND_" + str(data.get("kind", "donut")).to_upper())
	match type:
		"toast":
			line(tr(data["text"]), "warn", Tokens.INK)
		"match_start", "morning":
			var day: int = data["day"]
			big(tr("NEWS_DAY") % day, tr("NEWS_RENT") % session.rent_factor() if day > 1 else tr("NEWS_FIRST_DAY"), Tokens.INK, 3.2)
		"day_start":
			big(tr("NEWS_GO"), "", Tokens.INK, 0.9)
		"last_call":
			big(tr("NEWS_LAST_CALL"), tr("NEWS_LAST_CALL_2"), Tokens.ALARM_RED, 2.4)
		"tower_warning":
			big(tr("NEWS_TOWER"), tr("NEWS_TOWER_2"), Tokens.INK, 2.6)
		"gift":
			if who == me:
				big(tr("NEWS_GIFT"), tr("NEWS_GIFT_2"), Tokens.INK, 3.0)
			else:
				line(tr("LINE_GIFT") % view.player_label(who), "house", view.color_of(who))
		"uprooted":
			if data["owner"] == me:
				big(tr("NEWS_STOLEN") % kind, tr("NEWS_STOLEN_2") % view.player_label(who), Tokens.ALARM_RED, 2.4)
			elif who != me:
				line(tr("LINE_STOLE") % [view.player_label(who), view.player_label(data["owner"]), kind], data["kind"], view.color_of(who))
		"settled":
			if who != me and data["stolen"]:
				line(tr("LINE_HOME") % [view.player_label(who), kind], data["kind"], view.color_of(who))
		"set_complete":
			if who == me:
				big(tr("NEWS_SET"), tr("NEWS_SET_2"), Tokens.INK, 2.4)
			else:
				line(tr("LINE_SET") % view.player_label(who), "star", view.color_of(who))
		"set_broken":
			if who == me:
				line(tr("LINE_SET_LOST"), "star", Tokens.ALARM_RED)
		"fake_burst":
			line(tr("LINE_FAKE") % view.player_label(who), "fake_house", view.color_of(who))
		"nope_bounce":
			line(tr("LINE_NOPE") % view.player_label(who), "nope", view.color_of(who))
		"got_card":
			var id: String = data["card"]
			line("%s: %s" % [tr("CARD_" + id.to_upper()), tr("CARD_%s_DESC" % id.to_upper())], id, Tokens.INK, 5.0)
		"card_shutters":
			if who != me:
				line(tr("LINE_SHUTTERS") % view.player_label(who), "shutters", view.color_of(who))
		"player_dropped":
			line(tr("LINE_DROPPED") % data["name"], "unplug", Tokens.INK)
		"player_back":
			line(tr("LINE_BACK") % data["name"], "friends", Tokens.INK)


func line(text: String, icon: String, color: Color, seconds: float = LINE_S) -> void:
	for old: Node in _lines.get_children():
		if old.get_meta(&"text", "") == text:
			return
	while _lines.get_child_count() >= 3:
		var first: Node = _lines.get_child(0)
		_lines.remove_child(first)
		first.queue_free()
	var box: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = Style.sheet(10.0, Tokens.PAPER, 0.6)
	look.content_margin_left = 18.0
	look.content_margin_right = 18.0
	# The edge is in the colour of whoever did it.
	look.border_color = color
	look.border_width_left = 8
	box.add_theme_stylebox_override(&"panel", look)
	box.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_meta(&"text", text)
	_lines.add_child(box)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	Art.rect(row, Art.icon(icon), 32.0)
	var label: Label = UiKit.label(row, text, 27)
	if label.get_minimum_size().x > 440.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 440.0
	Style.pop(box)
	var tween: Tween = box.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(box, ^"modulate:a", 0.0, 0.3)
	tween.tween_callback(box.queue_free)


## A headline: a clipping with a rule over and under the words.
func big(title: String, below: String, color: Color, seconds: float) -> void:
	UiKit.clear(_big)
	_big_left = seconds
	var box: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = Style.sheet(18.0)
	look.content_margin_left = 44.0
	look.content_margin_right = 44.0
	box.add_theme_stylebox_override(&"panel", look)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.rotation_degrees = -0.8
	_big.add_child(box)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	UiKit.rule(column, 3)
	UiKit.label(column, title, 68, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.rule(column, 3)
	if not below.is_empty():
		UiKit.label(column, below, 31).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.pop(box, 0.9)
