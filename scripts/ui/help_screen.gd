# "How to play" in pictures, in pages: the steps and controls, then every card. Local only.
extends Node

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const STEP_SIDE: float = 56.0
const CARDS_PER_PAGE: int = 24
## Title key, colour of its tag, pictures.
const STEPS: Array = [
	["HELP_T_WIN", Tokens.LOOT_GOLD, ["street3", "street3", "street3", ">", "trophy", "=   ",
			"hourglass", "bag", ">", "trophy"]],
	["HELP_T_CLAIM", Tokens.CASH_MINT, ["deed", ">", "door", "&interact", ">", "flag", "=   ",
			"street3", "rival", ">", "coin"]],
	["HELP_T_BANK", Tokens.CASH_MINT, ["bag", "warn", ">", "vault", "lock", "=   ",
			"cash_bundle", "vault", "@interact", ">", "coin"]],
	["HELP_T_STEAL", Tokens.ALARM_RED, ["crowbar", ">", "rival", "door", "&interact", ">", "dial", ">",
			"deed", ">", "vault"]],
	["HELP_T_TACKLE", Tokens.ALARM_RED, ["@tackle", "tackle", ">", "stars", "bag", "deed", "=   ",
			"vault", "shield"]],
	["HELP_T_INCOME", Tokens.LOOT_GOLD, ["flag", ">", "hourglass", ">", "coin", ">", "vault", "lock"]],
]
## Title key, pictures. Keys named with # have no action of their own to look up.
const CONTROLS: Array = [
	["HELP_T_MOVE", ["#WASD"], ["#L"]],
	["HELP_T_RUN", ["@sprint"], ["@sprint"]],
	["HELP_T_JUMP", ["@jump"], ["@jump"]],
	["HELP_T_USE", ["&interact"], ["&interact"]],
	["HELP_T_TACKLE", ["@tackle"], ["@tackle"]],
	["HELP_T_CARD", ["@play_card"], ["@play_card"]],
	["HELP_T_SHOOT", ["@shoot", "gun_ching"], ["@shoot", "gun_ching"]],
	["HELP_T_AIM", ["@aim", "crosshair"], ["@aim", "crosshair"]],
	["HELP_T_RELOAD", ["@reload"], ["@reload"]],
	["HELP_T_PICK", ["#1-7", "wheel"], ["#LB", "#RB"]],
	["HELP_T_CHOOSE", ["#Z", "#X"], ["#◀", "#▶"]],
	["HELP_T_DROP", ["&discard", "trash"], ["&discard", "trash"]],
	["HELP_T_PAUSE", ["@pause"], ["@pause"]],
]

signal closed

var _column: VBoxContainer
var _built_for_pad: bool = false
var _page: int = 0


func _ready() -> void:
	_column = UiKit.centered(self, 8)
	_column.custom_minimum_size.x = 1760
	_column.add_theme_constant_override(&"separation", 14)
	UiKit.dim(_column)
	_build()


func _input(event: InputEvent) -> void:
	Picto.watch(event)
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(&"card_next") or event.is_action_pressed(&"card_prev"):
		get_viewport().set_input_as_handled()
		_turn.call_deferred(1 if event.is_action_pressed(&"card_next") else -1)
	elif Picto.pad != _built_for_pad:
		_built_for_pad = Picto.pad
		_build.call_deferred()


func close() -> void:
	closed.emit()
	queue_free()


func page_count() -> int:
	return 1 + ceili(CardDB.card_ids().size() / float(CARDS_PER_PAGE))


func _turn(by: int) -> void:
	_page = posmod(_page + by, page_count())
	_build(by)


func _build(turned: int = 0) -> void:
	_built_for_pad = Picto.pad
	UiKit.clear(_column)
	if _page == 0:
		_build_rules()
	else:
		_build_cards()
	_build_buttons(turned)


func _build_rules() -> void:
	var steps: GridContainer = GridContainer.new()
	steps.columns = 2
	steps.add_theme_constant_override(&"h_separation", 18)
	steps.add_theme_constant_override(&"v_separation", 14)
	_column.add_child(steps)
	for step: Array in STEPS:
		var row: HBoxContainer = _card_box(steps, 871.0, Color.WHITE)
		var tag: PanelContainer = PanelContainer.new()
		tag.add_theme_stylebox_override(&"panel", Style.box(step[1], 6.0, 14, 0.0, 4))
		tag.custom_minimum_size.x = 140
		row.add_child(tag)
		UiKit.label(tag, tr(step[0]), UiKit.SMALL, Style.text_on(step[1])).horizontal_alignment = \
				HORIZONTAL_ALIGNMENT_CENTER
		Picto.strip(row, step[2], STEP_SIDE if (step[2] as Array).size() < 11 else 48.0)

	var keys: HBoxContainer = HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override(&"separation", 34)
	_column.add_child(keys)
	for control: Array in CONTROLS:
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override(&"separation", 2)
		keys.add_child(stack)
		Picto.strip(stack, control[2] if Picto.pad else control[1], 56.0)
		UiKit.label(stack, tr(control[0]), UiKit.SMALL, Tokens.INK).horizontal_alignment = \
				HORIZONTAL_ALIGNMENT_CENTER



func _build_cards() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 14)
	_column.add_child(grid)
	var ids: Array = CardDB.card_ids()
	ids.sort()
	var first: int = (_page - 1) * CARDS_PER_PAGE
	for id: String in ids.slice(first, first + CARDS_PER_PAGE):
		var data: Dictionary = CardDB.get_card(id)
		var row: HBoxContainer = _card_box(grid, 428.0,
				(Tokens.CARD_TYPE_COLORS[data["type"]] as Color).lerp(Color.WHITE, 0.72))
		Art.rect(row, Art.icon(id), 86.0)
		var text: VBoxContainer = VBoxContainer.new()
		text.add_theme_constant_override(&"separation", 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		# Where it is used, in pictures, then a few words.
		var where: Array = Picto.USE[(Picto.CARDS[id] as Array)[0]]
		Picto.strip(text, where, 48.0).alignment = BoxContainer.ALIGNMENT_BEGIN
		UiKit.label(text, tr("CARD_%s_SHORT" % id.to_upper()), 29, Tokens.INK)


## Previous page, Back, next page.
func _build_buttons(turned: int) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override(&"separation", 30)
	_column.add_child(bar)
	var earlier: Button = UiKit.button(bar, "<", _turn.bind(-1), UiKit.SMALL)
	var back: Button = UiKit.button(bar, tr("MENU_BACK"), close, UiKit.SMALL)
	var later: Button = UiKit.button(bar, ">", _turn.bind(1), UiKit.SMALL)
	UiKit.label(bar, tr("HELP_PAGE") % [_page + 1, page_count()], UiKit.SMALL, Tokens.INK)
	Picto.on_button(back, "back")
	back.custom_minimum_size.x = 260
	earlier.custom_minimum_size.x = 110
	later.custom_minimum_size.x = 110
	# Keep the focus on the button that turned the page, so it can be pressed again.
	var focus: Button = later if turned > 0 else (earlier if turned < 0 else back)
	focus.grab_focus.call_deferred()


func _card_box(parent: Node, wide: float, color: Color) -> HBoxContainer:
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", Style.box(color, 8.0, 18, 5.0, 4))
	holder.custom_minimum_size = Vector2(wide, 0)
	parent.add_child(holder)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	holder.add_child(row)
	return row
