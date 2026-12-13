# The match HUD for a trial: the clock counts up, the street race is hidden, and a picture strip
# says what to do next. Also shows the finish screen.
extends Hud

const Run := preload("res://scripts/trials/trial_run.gd")
const Times := preload("res://scripts/trials/trial_times.gd")
## Step kind -> picture sentence.
const STEPS: Dictionary = {
	"claim": ["walk", ">", "door", "&interact", "flag"],
	"cash": ["walk", ">", "bag", ">", "vault"],
	"dummy": ["walk", ">", "@tackle", "tackle", "=  ", "@shoot", "gun_ching"],
	"crack": ["walk", ">", "door", "&interact", "dial"],
	"reach": ["run", ">", "flag"],
	"bank": ["deed", ">", "vault"],
}

var host: HostSession
var run: Run

var _guide: VBoxContainer
var _guide_key: String = ""
var _over: bool = false


func _ready() -> void:
	super._ready()
	_streets.visible = false
	_guide = VBoxContainer.new()
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.add_theme_constant_override(&"separation", 10)
	_guide.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_guide.offset_left = -24
	_guide.offset_right = -24
	_guide.offset_top = 348 # under the mini-map
	_guide.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_guide)


func _show_clock() -> void:
	var seconds: float = run.time(host.sim)
	_clock.text = Times.text(seconds) if seconds > 0.0 else "0:00.00"


func _process(delta: float) -> void:
	super._process(delta)
	if session.me().is_empty() or view.layout == null or host.sim == null:
		return
	if not run.finished:
		_refresh_guide()
	elif not _over:
		_over = true
		_finish()


func _refresh_guide() -> void:
	var total: int = (run.course["steps"] as Array).size()
	var wanted: String = run.wanted_card(host.sim)
	var slot: int = -1
	var cards: Array = view.actions.hand()
	for index: int in cards.size():
		if cards[index]["id"] == wanted:
			slot = index
	var pick: bool = slot >= 0 and view.actions.selected != slot
	var key: String = "%d %s %s %s %s" % [run.step, wanted, pick, slot, Picto.pad]
	if key == _guide_key:
		return
	_guide_key = key
	UiKit.clear(_guide)
	var backing: PanelContainer = _pill(_guide, Tokens.INK, 6.0, 22)
	backing.size_flags_horizontal = Control.SIZE_SHRINK_END
	var dots: HBoxContainer = HBoxContainer.new()
	backing.add_child(dots)
	for index: int in total:
		var dot: TextureRect = Art.rect(dots, Art.icon("tick" if index < run.step else "star"), 44.0)
		dot.modulate.a = 1.0 if index <= run.step else 0.3
	# Choose the card first: its key, then the card.
	if pick:
		var first: PanelContainer = _pill(_guide, Tokens.LOOT_GOLD, 7.0, 22)
		first.size_flags_horizontal = Control.SIZE_SHRINK_END
		# On a pad the cards are stepped through with the D-pad.
		var choose: String = "#D-pad" if Picto.pad else "@card_slot_%d" % (slot + 1)
		Picto.strip(first, [choose, ">", wanted], 64.0)
	var box: PanelContainer = _pill(_guide, Tokens.PAPER, 7.0, 22)
	box.size_flags_horizontal = Control.SIZE_SHRINK_END
	var tokens: Array = STEPS[run.current()["do"]]
	if wanted == "smoke_bomb":
		tokens = ["walk", ">", "door", "@play_card", "smoke_bomb", "!alarm"]
	Picto.strip(box, tokens, 64.0)
	Style.pop(box, 0.8)


func _finish() -> void:
	_guide.visible = false
	view.set_input_enabled(false)
	Game.finish_trial()
	var id: String = run.course["id"]
	var seconds: float = run.time(host.sim)
	var is_best: bool = Times.submit_time(id, seconds)
	var column: VBoxContainer = UiKit.centered(self, 6)
	UiKit.dim(column)
	column.custom_minimum_size.x = 640
	var stars: HBoxContainer = HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(stars)
	for index: int in 3:
		var star: TextureRect = Art.rect(stars, Art.icon("star"), 130.0)
		star.modulate = Color.WHITE if index < Times.stars(run.course, seconds) else Color(0, 0, 0, 0.2)
	var time_label: Label = UiKit.label(column, Times.text(seconds), 96, Tokens.INK)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var record: Array = ["trophy", "=" + Times.text(Times.best(id))]
	if is_best:
		record.append("tick")
	Picto.strip(column, record, 60.0)
	var again: Button = UiKit.button(column, tr("TRIAL_RETRY"), Game.start_trial.bind(id), 44)
	Picto.on_button(again, "play", 60)
	again.grab_focus.call_deferred()
	UiKit.Style.paint_button(Picto.on_button(UiKit.button(column, tr("TRIAL_COURSES"),
			Game.to_trials), "flag"), Tokens.SKY)
	UiKit.Style.paint_button(Picto.on_button(UiKit.button(column, tr("MENU_LEAVE"),
			Game.to_menu.bind("")), "leave"), Tokens.PAPER)
