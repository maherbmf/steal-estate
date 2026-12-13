# The in-match HUD (spec 12.5): streets, cash, clock, alerts, mini-map, hand, tackle cooldown,
# prompt and safe dial. Local only.
class_name Hud
extends CanvasLayer

const Style := preload("res://scripts/art/ui_theme.gd")
const HandView := preload("res://scripts/ui/hand_view.gd")
const RingGauge := preload("res://scripts/ui/ring_gauge.gd")
const StreetTracker := preload("res://scripts/ui/street_tracker.gd")
const ALERT_S: float = 4.0
const PAD_NAMES: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X",
		JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB"}

var view: MatchView
var session: ClientSession

var _streets: StreetTracker
var _carried: Label
var _carried_tag: Label
var _vault: Label
var _status: HBoxContainer
var _status_key: String = ""
var _clock_box: PanelContainer
var _clock: Label
var _phase: Label
var _alerts: VBoxContainer
var _hand: HandView
var _tackle: RingGauge
var _prompt_box: PanelContainer
var _prompt_key: Label
var _prompt: Label
var _progress: RingGauge
var _map: MiniMap
var _dial: DialView
var _cash: Dictionary = {}
var _pad: bool = false


func _ready() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var left: VBoxContainer = _box(root, Control.PRESET_TOP_LEFT, Vector2(24, 24))
	left.add_theme_constant_override(&"separation", 20)
	_streets = StreetTracker.new()
	left.add_child(_streets)
	_build_cash(left)
	_status = HBoxContainer.new()
	_status.add_theme_constant_override(&"separation", 12)
	left.add_child(_status)

	var top: VBoxContainer = _box(root, Control.PRESET_CENTER_TOP, Vector2(-350, 14), 700)
	top.add_theme_constant_override(&"separation", 14)
	_clock_box = _pill(top, Tokens.INK, 6.0, 24)
	var time_column: VBoxContainer = VBoxContainer.new()
	time_column.add_theme_constant_override(&"separation", -8)
	_clock_box.add_child(time_column)
	_clock = UiKit.label(time_column, "", 60, Tokens.LOOT_GOLD)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.custom_minimum_size.x = 220
	_phase = UiKit.label(time_column, "", UiKit.SMALL, Tokens.PAPER)
	_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alerts = VBoxContainer.new()
	_alerts.add_theme_constant_override(&"separation", 12)
	top.add_child(_alerts)

	_map = MiniMap.new()
	_map.view = view
	_map.session = session
	_place(root, _map, Control.PRESET_TOP_RIGHT, Rect2(-324, 24, 300, 300))
	_hand = HandView.new()
	_place(root, _hand, Control.PRESET_CENTER_BOTTOM, Rect2(-700, -330, 1400, 310))
	_tackle = RingGauge.new()
	_place(root, _tackle, Control.PRESET_BOTTOM_RIGHT, Rect2(-214, -254, 170, 200))
	_progress = RingGauge.new()
	_progress.fill = Tokens.CASH_MINT
	_place(root, _progress, Control.PRESET_CENTER, Rect2(-52, 30, 104, 104))
	var middle: VBoxContainer = _box(root, Control.PRESET_CENTER, Vector2(-400, 96), 800)
	_prompt_box = _pill(middle, Tokens.PAPER, 6.0, 20)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 14)
	_prompt_box.add_child(line)
	var cap: PanelContainer = _pill(line, Tokens.INK, 0.0, 10)
	_prompt_key = UiKit.label(cap, "", UiKit.SMALL, Tokens.PAPER)
	_prompt_key.custom_minimum_size.x = 30
	_prompt_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt = UiKit.label(line, "", UiKit.TEXT, Tokens.INK)
	_prompt_box.visible = false
	_dial = DialView.new()
	_dial.view = view
	_place(root, _dial, Control.PRESET_CENTER, Rect2(-160, -250, 320, 320))
	session.game_event.connect(_on_event)


func alert(text: String, color: Color = Tokens.LOOT_GOLD) -> void:
	var holder: PanelContainer = _pill(_alerts, color, 7.0, 18)
	var line: Label = UiKit.label(holder, text, UiKit.TEXT, Style.text_on(color))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.pop(holder, 0.55)
	while _alerts.get_child_count() > 4:
		var oldest: Node = _alerts.get_child(0)
		_alerts.remove_child(oldest)
		oldest.queue_free()
	# Connecting the banner's own method drops the timer quietly if the banner is gone already.
	get_tree().create_timer(ALERT_S).timeout.connect(holder.queue_free)


## Remembers whether the last thing touched was a gamepad, so prompts show the right glyph.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion
			and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_pad = false


func _process(_delta: float) -> void:
	var me: Dictionary = session.me()
	if me.is_empty() or view.layout == null:
		return
	_show_cash(_carried, "carried", me["carried"])
	_show_cash(_vault, "vault", me["vault"])
	_carried_tag.text = tr("HUD_UNSAFE") if me["carried"] > 0.0 else tr("HUD_EMPTY")
	_streets.refresh(_street_rows(), Rules.i(&"win.streets_to_win"))
	_show_status(me)
	_show_clock()
	var wait: float = me["ready"] - session.time
	var cooldown: float = maxf(Rules.f(&"tackle.cooldown_s"), 0.001)
	_tackle.refresh(1.0 - wait / cooldown if wait > 0.0 else 1.0,
			"%.1f" % wait if wait > 0.0 else tr("HUD_TACKLE"), _glyph(&"tackle"))
	var action: Dictionary = me["action"]
	_progress.visible = not action.is_empty()
	if not action.is_empty():
		_progress.refresh(inverse_lerp(action["start"], action["end"], session.time), "")
	var context: Dictionary = view.actions.context() if action.is_empty() else {}
	var cracking: bool = not session.mine.get("safe", {}).is_empty()
	var prompt: String = tr("HINT_CRACK") if cracking else str(context.get("prompt", ""))
	_prompt_box.visible = not prompt.is_empty()
	_prompt.text = prompt
	_prompt_key.text = _glyph(&"interact")
	(_prompt_key.get_parent() as Control).visible = not cracking
	# Only the two newest banners while a safe is open, so they never slide under the dial.
	for index: int in _alerts.get_child_count():
		(_alerts.get_child(index) as Control).visible = not cracking \
				or index >= _alerts.get_child_count() - 2
	_hand.show_hand(view.actions.hand(), view.actions.selected, view.layout, not _pad)
	_map.queue_redraw()


## The button that does an action, on whatever was used last.
func _glyph(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if _pad and event is InputEventJoypadButton:
			return PAD_NAMES.get((event as InputEventJoypadButton).button_index, "?")
		if not _pad and event is InputEventKey:
			return OS.get_keycode_string((event as InputEventKey).physical_keycode)
	return ""


func _build_cash(parent: Node) -> void:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.box(Tokens.PAPER, 16.0, 24, 9.0, 6))
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var sides: HBoxContainer = HBoxContainer.new()
	sides.add_theme_constant_override(&"separation", 14)
	holder.add_child(sides)
	var amounts: Array[Label] = []
	var tags: Array[Label] = []
	for part: Array in [["HUD_CARRYING", Tokens.ALARM_RED], ["HUD_VAULT", Tokens.CASH_MINT.darkened(0.35)]]:
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override(&"separation", -4)
		sides.add_child(column)
		var head: PanelContainer = _pill(column, part[1], 0.0, 10)
		head.size_flags_horizontal = Control.SIZE_FILL
		var caption: Label = UiKit.label(head, tr(part[0]), 28, Tokens.PAPER)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var amount: Label = UiKit.label(column, "", 58, Tokens.INK)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amounts.append(amount)
		var tag: Label = UiKit.label(column, tr("HUD_SAFE"), 28, Tokens.INK)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tags.append(tag)
	_carried = amounts[0]
	_vault = amounts[1]
	_carried_tag = tags[0]


## Numbers bounce when they change.
func _show_cash(label: Label, key: String, amount: float) -> void:
	var changed: bool = _cash.has(key) and not is_equal_approx(_cash[key], amount)
	_cash[key] = amount
	label.text = ("%.1f" % amount).trim_suffix(".0") + "K"
	if changed and not Style.reduced_motion():
		label.pivot_offset = label.size * 0.5
		label.scale = Vector2.ONE * 1.4
		label.create_tween().tween_property(label, ^"scale", Vector2.ONE, Style.BASE_S) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Things that are wrong or special right now.
func _show_status(me: Dictionary) -> void:
	var notes: Array = []
	if not str(me["deed"]).is_empty():
		notes.append(["HUD_STATUS_DEED", Tokens.ALARM_RED])
	if session.time < me["debt"]:
		notes.append(["HUD_STATUS_DEBT", Tokens.ALARM_RED])
	if me["hike"]:
		notes.append(["HUD_STATUS_HIKE", Tokens.LOOT_GOLD])
	var key: String = str(notes)
	if key == _status_key:
		return
	_status_key = key
	UiKit.clear(_status)
	for note: Array in notes:
		var chip: PanelContainer = _pill(_status, note[1], 5.0, 16)
		UiKit.label(chip, tr(note[0]), UiKit.SMALL, Style.text_on(note[1]))
		Style.pop(chip, 0.6)


func _show_clock() -> void:
	var game: Dictionary = session.state["match"]
	var left: int = ceili(maxf(game["ends"] - session.time, 0.0))
	var names: Array[String] = ["", "PHASE_WARMUP", "", "PHASE_RUSH", "PHASE_SUDDEN", ""]
	_clock.text = "%d:%02d" % [left / 60, left % 60]
	var phase: String = names[game["phase"]]
	_phase.visible = not phase.is_empty()
	_phase.text = tr(phase) if not phase.is_empty() else ""
	var urgent: bool = phase == "PHASE_RUSH" or phase == "PHASE_SUDDEN"
	var box: StyleBoxFlat = _clock_box.get_theme_stylebox(&"panel") as StyleBoxFlat
	box.bg_color = Tokens.ALARM_RED if urgent else Tokens.INK
	_clock.add_theme_color_override(&"font_color", Tokens.PAPER if urgent else Tokens.LOOT_GOLD)
	# A heartbeat once a second in the last stretch, well under the flashing limit.
	var beat: float = 0.0
	if urgent and not Style.reduced_motion():
		beat = 0.07 * maxf(sin(Time.get_ticks_msec() * TAU / 1000.0), 0.0)
	_clock_box.pivot_offset = _clock_box.size * 0.5
	_clock_box.scale = Vector2.ONE * (1.0 + beat)


func _street_rows() -> Array:
	var board: Dictionary = session.state["board"]
	var goal: int = Rules.i(&"win.streets_to_win")
	var rows: Array = []
	for peer: int in session.state["players"]:
		var done: Array = []
		var near: Array = []
		var held: int = 0
		for street: String in board["streets"]:
			if not view.layout.streets.has(street):
				continue
			var mark: Dictionary = {"color": view.layout.streets[street]["color"],
					"icon": view.layout.streets[street]["icon"]}
			var owned: int = 0
			for id: String in board["owners"]:
				if board["owners"][id] == peer and view.layout.buildings[id]["street"] == street \
						and not board["deeds"].has(id):
					owned += 1
			held += owned
			if board["streets"][street]["owner"] == peer:
				done.append(mark)
			elif owned > 0:
				mark["count"] = owned
				near.append(mark)
		near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["count"] > b["count"])
		var label: String = view.player_label(peer)
		var row: Dictionary = {"symbol": label.left(1), "color": view.color_of(peer),
				"name": label.substr(2), "deeds": held, "done": done.slice(0, goal),
				"near": near.slice(0, goal)}
		if peer == session.my_id():
			rows.push_front(row)
		else:
			rows.append(row)
	return rows


func _on_event(type: String, data: Dictionary) -> void:
	var who: int = data.get("player", 0)
	var name: String = view.player_label(who) if who != 0 and not session.me().is_empty() else ""
	match type:
		"toast":
			alert(tr(data["text"]), Tokens.PAPER)
		"street_complete":
			alert(tr("ALERT_STREET") % [name, tr(view.layout.streets[data["street"]]["name_key"])])
		"owner_alert":
			alert(tr("ALERT_ROBBERY") % view.building_label(data["building"]), Tokens.ALARM_RED)
		"alarm_trip":
			alert(tr("ALERT_ALARM") % name, Tokens.ALARM_RED)
		"big_job":
			alert(tr("ALERT_BIG_JOB") % [name, tr(view.layout.streets[data["street"]]["name_key"])],
					Tokens.ALARM_RED)
		"deed_banked":
			alert(tr("ALERT_STOLEN") % [name, view.building_label(data["building"])], Tokens.ALARM_RED)
		"drop_incoming":
			if Rules.b(&"comeback.announce_drops"):
				alert(tr("ALERT_DROP"))
		"rush_start":
			alert(tr("ALERT_RUSH"), Tokens.ALARM_RED)
		"sudden_death":
			alert(tr("ALERT_SUDDEN"), Tokens.ALARM_RED)
		"debt":
			if who == session.my_id():
				alert(tr("ALERT_DEBT"), Tokens.ALARM_RED)
		"player_dropped":
			alert(tr("ALERT_DROPPED") % data["name"])
		"player_back":
			alert(tr("ALERT_BACK") % data["name"])


## A rounded tag that is only as wide as what is in it.
func _pill(parent: Node, color: Color, drop: float, radius: int) -> PanelContainer:
	var holder: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = Style.box(color, 4.0, radius, drop, 5)
	box.content_margin_left = 18.0
	box.content_margin_right = 18.0
	holder.add_theme_stylebox_override(&"panel", box)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	return holder


## A column that stays centred on its anchor when its width is given.
func _box(parent: Node, preset: int, offset: Vector2, wide: float = 0.0) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH if wide > 0.0 else Control.GROW_DIRECTION_END
	_place(parent, box, preset, Rect2(offset, Vector2(wide, 0)))
	return box


func _place(parent: Node, node: Control, preset: int, rect: Rect2) -> void:
	if parent != null:
		parent.add_child(node)
	node.set_anchors_preset(preset)
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.position.x + rect.size.x
	node.offset_bottom = rect.position.y + rect.size.y
