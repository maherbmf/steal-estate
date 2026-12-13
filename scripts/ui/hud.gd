# The in-match HUD (spec 12.5): streets, cash, clock, alerts, mini-map, hand, tackle cooldown,
# prompt and safe dial. Local only.
class_name Hud
extends CanvasLayer

const Style := preload("res://scripts/art/ui_theme.gd")
const HandView := preload("res://scripts/ui/hand_view.gd")
const CombatHud := preload("res://scripts/ui/combat_hud.gd")
const RingGauge := preload("res://scripts/ui/ring_gauge.gd")
const StreetTracker := preload("res://scripts/ui/street_tracker.gd")
const Art := preload("res://scripts/art/card_icons.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const ModifierIcons := preload("res://scripts/art/modifier_icons.gd")
const REVEAL_S: float = 4.5
const ALERT_S: float = 4.0
const BANNER_SIDE: float = 54.0
## Picture in the hold ring, by the kind of action under way.
const ACTION_ICONS: Dictionary = {"claim": "flag", "install": "alarm", "crack_start": "crowbar",
		"swap": "swap_meet", "crate": "crate"}

var view: MatchView
var session: ClientSession

var _streets: StreetTracker
var _carried: Label
var _carried_tag: TextureRect
var _vault: Label
var _status: HBoxContainer
var _status_key: String = ""
var _clock_box: PanelContainer
var _clock: Label
var _phase: HBoxContainer
var _phase_key: String = ""
var _alerts: VBoxContainer
var _hand: HandView
var _tackle: RingGauge
var _prompt_box: PanelContainer
var _prompt_shown: String = ""
var _progress: RingGauge
var _map: MiniMap
var _dial: DialView
var _cash: Dictionary = {}
var _root: Control
var _shade: TextureRect
var _badge: PanelContainer
var _reveal: CenterContainer
var _modifier_shown: String = ""


func _ready() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root
	_build_shade(root)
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
	_phase = HBoxContainer.new()
	_phase.alignment = BoxContainer.ALIGNMENT_CENTER
	time_column.add_child(_phase)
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
	var middle: VBoxContainer = _box(root, Control.PRESET_CENTER, Vector2(-400, 84), 800)
	_prompt_box = _pill(middle, Tokens.PAPER, 6.0, 20)
	_prompt_box.visible = false
	_dial = DialView.new()
	_dial.view = view
	_place(root, _dial, Control.PRESET_CENTER, Rect2(-160, -262, 320, 320))
	var combat: CombatHud = CombatHud.new()
	combat.view = view
	combat.session = session
	root.add_child(combat)
	session.game_event.connect(_on_event)


func alert(text: String, color: Color = Tokens.LOOT_GOLD) -> void:
	var holder: PanelContainer = _pill(_alerts, color, 7.0, 18)
	var line: Label = UiKit.label(holder, text, UiKit.TEXT, Style.text_on(color))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce(holder)


func _announce(holder: PanelContainer) -> void:
	Style.pop(holder, 0.55)
	while _alerts.get_child_count() > 4:
		var oldest: Node = _alerts.get_child(0)
		_alerts.remove_child(oldest)
		oldest.queue_free()
	# Connecting the banner's own method drops the timer quietly if the banner is gone already.
	get_tree().create_timer(ALERT_S).timeout.connect(holder.queue_free)


## Remembers whether the last thing touched was a gamepad, so prompts show the right glyph.
func _input(event: InputEvent) -> void:
	Picto.watch(event)


## The numbers go back to normal however the match is left.
func _exit_tree() -> void:
	Rules.clear_modifier()


func _process(_delta: float) -> void:
	_sync_modifier()
	var me: Dictionary = session.me()
	if me.is_empty() or view.layout == null:
		return
	_show_cash(_carried, "carried", me["carried"])
	_show_cash(_vault, "vault", me["vault"])
	_carried_tag.modulate.a = 1.0 if me["carried"] > 0.0 else 0.0
	_streets.refresh(_street_rows(), Rules.i(&"win.streets_to_win"))
	_show_status(me)
	_show_clock()
	var wait: float = me["ready"] - session.time
	var cooldown: float = maxf(Rules.f(&"tackle.cooldown_s"), 0.001)
	_tackle.picture = Art.icon("tackle")
	_tackle.refresh(1.0 - wait / cooldown if wait > 0.0 else 1.0,
			"%.1f" % wait if wait > 0.0 else "", Picto.glyph(&"tackle"))
	var action: Dictionary = me["action"]
	_progress.visible = not action.is_empty()
	if not action.is_empty():
		_progress.picture = Art.icon(ACTION_ICONS.get(action.get("kind", ""), "hourglass"))
		_progress.refresh(inverse_lerp(action["start"], action["end"], session.time), "")
	var context: Dictionary = view.actions.context() if action.is_empty() else {}
	var cracking: bool = not session.mine.get("safe", {}).is_empty()
	_show_prompt(cracking, str(context.get("prompt", "")))
	# Only the two newest banners while a safe is open, so they never slide under the dial.
	for index: int in _alerts.get_child_count():
		(_alerts.get_child(index) as Control).visible = not cracking \
				or index >= _alerts.get_child_count() - 2
	_hand.show_hand(view.actions.hand(), view.actions.selected, view.layout, not Picto.pad)
	_map.queue_redraw()


## The key to press and a picture of what it will do.
func _show_prompt(cracking: bool, prompt: String) -> void:
	var key: String = "%s%s%s" % [cracking, prompt, Picto.pad]
	if key == _prompt_shown:
		return
	_prompt_shown = key
	UiKit.clear(_prompt_box)
	_prompt_box.visible = cracking or not prompt.is_empty()
	if not _prompt_box.visible:
		return
	var tokens: Array = ["@interact", "=" + prompt]
	if cracking:
		# Press when the needle is in the green; the other key walks away.
		tokens = ["@interact", "dial", "=  ", "@discard", "leave"]
	else:
		for id: String in Picto.PROMPTS:
			if tr(id) == prompt:
				var entry: Array = Picto.PROMPTS[id]
				tokens = [("&" if entry[0] else "@") + "interact"] + (entry[1] as Array)
				break
	Picto.strip(_prompt_box, tokens, 60.0)
	Style.pop(_prompt_box, 0.8)


func _build_cash(parent: Node) -> void:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.box(Tokens.PAPER, 16.0, 24, 9.0, 6))
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var sides: HBoxContainer = HBoxContainer.new()
	sides.add_theme_constant_override(&"separation", 14)
	holder.add_child(sides)
	var amounts: Array[Label] = []
	var tags: Array[TextureRect] = []
	for part: Array in [["bag", Tokens.ALARM_RED, "warn"], ["vault", Tokens.CASH_MINT.darkened(0.35), "lock"]]:
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override(&"separation", -4)
		sides.add_child(column)
		var head: PanelContainer = _pill(column, part[1], 0.0, 10)
		head.size_flags_horizontal = Control.SIZE_FILL
		Art.rect(head, Art.icon(part[0]), 52.0)
		var amount: Label = UiKit.label(column, "", 58, Tokens.INK)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amounts.append(amount)
		tags.append(Art.rect(column, Art.icon(part[2]), 48.0))
	_carried = amounts[0]
	_vault = amounts[1]
	_carried_tag = tags[0]


## Clients predict movement from Rules, so the host's modifier is laid over them here too, and
## lifted when the match ends. Also puts up its reveal and badge.
func _sync_modifier() -> void:
	var game: Dictionary = session.state.get("match", {})
	if game.is_empty():
		return
	var id: String = str(game.get("modifier", "")) if game["phase"] != MatchSim.Phase.OVER else ""
	Rules.apply_modifier(id)
	if id == _modifier_shown or _root == null:
		return
	_modifier_shown = id
	# Untyped: the reveal may have freed itself already.
	for old: Variant in [_badge, _reveal]:
		if is_instance_valid(old):
			(old as Node).queue_free()
	var data: Dictionary = Rules.modifier_data(id)
	_shade.visible = bool(data.get("dark", false))
	if data.is_empty():
		return
	_badge = _pill(_root, Tokens.PAPER, 6.0, 20)
	_place(null, _badge, Control.PRESET_TOP_RIGHT, Rect2(-124, 340, 100, 80))
	_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	Art.rect(_badge, ModifierIcons.icon(id), 64.0)
	# Someone who rejoins late gets the badge only.
	if game["phase"] != MatchSim.Phase.WARMUP:
		return
	_reveal = CenterContainer.new()
	_reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_root, _reveal, Control.PRESET_CENTER, Rect2(-450, -300, 900, 380))
	var card: PanelContainer = _pill(_reveal, Tokens.PAPER, 9.0, 28)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	card.add_child(column)
	Art.rect(column, ModifierIcons.icon(id), 180.0)
	for line: Array in [[data["name"], 58], [data["desc"], UiKit.TEXT]]:
		var label: Label = UiKit.label(column, tr(line[0]), line[1], Tokens.INK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.pop(card, 0.55)
	get_tree().create_timer(REVEAL_S).timeout.connect(_reveal.queue_free)


## Blackout: everything more than a few steps from the middle of the screen is dark.
func _build_shade(root: Control) -> void:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.65])
	fade.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.15), Color(0, 0, 0, 0.93)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.55)
	texture.fill_to = Vector2(1.0, 0.55)
	_shade = TextureRect.new()
	_shade.texture = texture
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	root.add_child(_shade)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)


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
		notes.append([["deed", ">", "vault"], Tokens.ALARM_RED])
	if session.time < me["debt"]:
		notes.append([["debt", "!shield"], Tokens.ALARM_RED])
	if me["hike"]:
		notes.append([["coin", "=x2"], Tokens.LOOT_GOLD])
	var key: String = str(notes)
	if key == _status_key:
		return
	_status_key = key
	UiKit.clear(_status)
	for note: Array in notes:
		var chip: PanelContainer = _pill(_status, note[1], 5.0, 18)
		Picto.strip(chip, note[0], BANNER_SIDE, note[1] == Tokens.ALARM_RED)
		Style.pop(chip, 0.6)


func _show_clock() -> void:
	var game: Dictionary = session.state["match"]
	var left: int = ceili(maxf(game["ends"] - session.time, 0.0))
	var names: Array[String] = ["", "PHASE_WARMUP", "", "PHASE_RUSH", "PHASE_SUDDEN", ""]
	_clock.text = "%d:%02d" % [left / 60, left % 60]
	var phase: String = names[game["phase"]]
	if phase != _phase_key:
		_phase_key = phase
		UiKit.clear(_phase)
		var marks: Dictionary = {"PHASE_WARMUP": ["hourglass"], "PHASE_RUSH": ["bolt", "coin", "=x2"],
				"PHASE_SUDDEN": ["coin", ">", "vault", "trophy"]}
		if marks.has(phase):
			Picto.strip(_phase, marks[phase], BANNER_SIDE, true)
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
	var face: Variant = "person"
	if who != 0 and not session.me().is_empty():
		face = Art.badge("symbol_%d" % maxi(Tokens.PLAYER_SYMBOLS.find(view.player_label(who).left(1)), 0),
				view.color_of(who))
	var red: Color = Tokens.ALARM_RED
	var gold: Color = Tokens.LOOT_GOLD
	match type:
		"toast":
			_toast(tr(data["text"]))
		"street_complete":
			_banner([face, "flag", _street_mark(data["street"])], gold)
		"owner_alert":
			_banner(["warn", "crowbar"] + _building_marks(data["building"]), red)
		"alarm_trip":
			_banner(["alarm", face, "eye"], red)
		"big_job":
			_banner([face, "big_job", _street_mark(data["street"])], red)
		"deed_banked":
			_banner([face, "deed", ">", "vault"] + _building_marks(data["building"]), red)
		"drop_incoming":
			if Rules.b(&"comeback.announce_drops"):
				_banner(["crate", ">", "tower"], gold)
		"rush_start":
			_banner(["bolt", "coin", "=x2"], red)
		"sudden_death":
			_banner(["coin", ">", "vault", ">", "trophy"], red)
		"debt":
			if who == session.my_id():
				_banner(["debt", ">", "!shield", "deed"], red)
		"player_dropped":
			_banner(["unplug", "=" + str(data["name"])], gold)
		"player_back":
			_banner(["friends", "tick", "=" + str(data["name"])], gold)


## A pop-up made of pictures.
func _banner(tokens: Array, color: Color) -> void:
	var holder: PanelContainer = _pill(_alerts, color, 7.0, 22)
	Picto.strip(holder, tokens, BANNER_SIDE, Style.text_on(color) == Tokens.PAPER)
	_announce(holder)


## Why something did not work: pictures where they are clear, words otherwise.
func _toast(text: String) -> void:
	for id: String in Picto.TOASTS:
		if tr(id) == text:
			_banner(Picto.TOASTS[id], Tokens.PAPER)
			return
	alert(text, Tokens.PAPER)


func _street_mark(street: String) -> Texture2D:
	var info: Dictionary = view.layout.streets[street]
	return Art.badge("street_" + str(info["icon"]), Color(info["color"] as String))


func _building_marks(building: String) -> Array:
	var info: Dictionary = view.layout.buildings[building]
	return [_street_mark(info["street"]), "=%d" % (int(info["index"]) + 1)]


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
