# Everything on screen during a match: the clock, your street and coins, rivals, your card, the
# ring while you pull a house, and short news. Reads the session; changes nothing.
class_name Hud
extends CanvasLayer

const Style := preload("res://scripts/art/ui_theme.gd")
const Street := preload("res://scripts/ui/hud/hud_street.gd")
const Rivals := preload("res://scripts/ui/hud/hud_rivals.gd")
const Hand := preload("res://scripts/ui/hud/hud_hand.gd")
const Centre := preload("res://scripts/ui/hud/hud_centre.gd")
const PaydayBoard := preload("res://scripts/ui/hud/hud_payday.gd")
const Pointers := preload("res://scripts/ui/hud/hud_pointers.gd")
const News := preload("res://scripts/ui/hud/hud_news.gd")
const Hints := preload("res://scripts/ui/hud/hud_hints.gd")

var view: MatchView
var session: ClientSession

var _root: Control = Control.new()
## Parts that make way for the payday show.
var _play: Control = Control.new()
var _clock_box: PanelContainer
var _clock: Label
var _day: Label
var _clock_style: StyleBoxFlat
var _news: News
var _count: Label
var _counted: int = -1
var _vignette: ColorRect
var _danger_now: float = 0.0


func _ready() -> void:
	layer = 2
	for node: Control in [_root, _play]:
		node.set_anchors_preset(Control.PRESET_FULL_RECT)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Style.theme()
	add_child(_root)
	_build_vignette()
	_root.add_child(_play)
	for script: GDScript in [Pointers, Street, Rivals, Hand, Centre, Hints]:
		_part(_play, script)
	_build_clock()
	_part(_root, PaydayBoard)
	_news = _part(_root, News) as News
	_count = UiKit.label(_root, "", 240, Tokens.PAPER)
	_count.add_theme_font_override(&"font", Style.sign_font())
	_count.add_theme_color_override(&"font_shadow_color", Color(Tokens.NIGHT, 0.7))
	_count.add_theme_constant_override(&"shadow_outline_size", 30)
	session.game_event.connect(_on_event)


func _part(parent: Control, script: GDScript) -> Control:
	var made: Control = script.new()
	made.set("view", view)
	made.set("session", session)
	made.set_anchors_preset(Control.PRESET_FULL_RECT)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


func _build_clock() -> void:
	# A tab that hangs down from the top edge.
	_clock_box = PanelContainer.new()
	_clock_style = Style.sheet(10.0)
	_clock_style.content_margin_left = 34.0
	_clock_style.content_margin_right = 34.0
	_clock_style.content_margin_top = 26.0
	_clock_box.add_theme_stylebox_override(&"panel", _clock_style)
	_clock_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_clock_box.offset_top = -12
	_clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(_clock_box)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", -8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_box.add_child(column)
	_clock = UiKit.typed(column, "", 66)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day = UiKit.typed(column, "", 24, Tokens.INK_SOFT)
	_day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## A red rim while something of yours is being pulled or carried away.
func _build_vignette() -> void:
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load("res://assets/shaders/rim.gdshader") as Shader
	_vignette.material = paint
	_root.add_child(_vignette)


func _process(delta: float) -> void:
	_root.visible = session.state.size() >= StateBuilder.SECTIONS.size()
	if not _root.visible:
		return
	var info: Dictionary = session.state["match"]
	var phase: int = info["phase"]
	_play.visible = phase != MatchSim.Phase.OVER and not view.show.running()
	_clock_box.visible = phase in [MatchSim.Phase.DAY, MatchSim.Phase.READY]
	var left: int = ceili(maxf(float(info["ends"]) - session.time, 0.0)) if phase != MatchSim.Phase.WARMUP else 0
	var shown: int = left if phase == MatchSim.Phase.DAY else Rules.i(&"match.day_s")
	_clock.text = "%d:%02d" % [shown / 60, shown % 60]
	_day.text = tr("HUD_DAY") % info["day"]
	var late: bool = phase == MatchSim.Phase.DAY and left <= Rules.i(&"match.last_call_s")
	var paper: Color = Tokens.ALARM_RED if late and (left % 2 == 0 or left > 10) else Tokens.PAPER
	if _clock_style.bg_color != paper:
		_clock_style.bg_color = paper
		_clock.add_theme_color_override(&"font_color", Style.text_on(paper))
		_day.add_theme_color_override(&"font_color", Tokens.PAPER if paper == Tokens.ALARM_RED else Tokens.INK_SOFT)
	_countdown(phase, left)
	_danger(delta)


## 3, 2, 1 before a day, and the last five seconds of it.
func _countdown(phase: int, left: int) -> void:
	var wanted: int = -1
	if phase == MatchSim.Phase.READY and left <= 3 and left > 0:
		wanted = left
	elif phase == MatchSim.Phase.DAY and left <= 5 and left > 0:
		wanted = left
	if wanted == _counted:
		return
	_counted = wanted
	_count.visible = wanted > 0
	if wanted <= 0:
		return
	_count.text = str(wanted)
	_count.add_theme_color_override(&"font_color", Tokens.PAPER if phase == MatchSim.Phase.READY else Tokens.ALARM_RED)
	Feedback.play(&"countdown_tick")
	_count.modulate.a = 1.0
	_count.scale = Vector2.ONE
	_count.reset_size()
	_count.position = (_root.size - _count.size) * 0.5 - Vector2(0, 60)
	_count.pivot_offset = _count.size * 0.5
	if not Style.reduced_motion():
		_count.scale = Vector2.ONE * 1.5
	var tween: Tween = _count.create_tween().set_parallel()
	tween.tween_property(_count, ^"scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_count, ^"modulate:a", 0.0, 0.35).set_delay(0.6)


func _danger(delta: float) -> void:
	var danger: float = 0.0
	if not (session.mine.get("stolen", []) as Array).is_empty():
		danger = 0.75
	elif being_robbed() != 0:
		danger = 1.0
	_danger_now = move_toward(_danger_now, danger * lerpf(0.4, 1.0, Settings.flash_amount()), delta * 3.0)
	(_vignette.material as ShaderMaterial).set_shader_parameter("amount", _danger_now)
	_vignette.visible = _danger_now > 0.01 and _play.visible


## One of my houses somebody is pulling at, or 0.
func being_robbed() -> int:
	var slot: int = view.my_slot()
	var players: Dictionary = session.state["players"]
	for peer: int in players:
		var action: Dictionary = players[peer]["action"]
		if not action.is_empty() and action["rob"]:
			var house: Dictionary = session.state["houses"].get(action["house"], {})
			if house.get("slot", -1) == slot and slot >= 0:
				return action["house"]
	return 0


func _on_event(type: String, data: Dictionary) -> void:
	_news.event(type, data)
