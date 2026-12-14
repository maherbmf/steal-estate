# Cosmetics: pick a kind, see it on your character and put it on. Locked items
# show the achievement that opens them, or a box for packs sold later. No shop here.
extends Node

signal closed

const Art := preload("res://scripts/art/card_icons.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const Cosmetics := preload("res://scripts/meta/cosmetics.gd")
const Icons := preload("res://scripts/meta/meta_icons.gd")
const Models := preload("res://scripts/art/character_models.gd")

var _slot: String = "hat"
var _look: Dictionary = {}
var _grid: GridContainer
var _caption: Label
var _tabs: Dictionary = {}
var _stage: Node3D
var _turn: Node3D
var _camera: Camera3D


func _ready() -> void:
	Profile.check_achievements()
	Profile.save()
	var column: VBoxContainer = UiKit.centered(self, 8)
	UiKit.dim(column)
	UiKit.heading(column, tr("MENU_COLLECTION"), 60)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 40)
	column.add_child(tabs)
	for slot: String in Profile.SLOTS:
		_tabs[slot] = UiKit.line(tabs, tr("META_" + slot.to_upper()), _open.bind(slot), UiKit.TEXT)
	(_tabs[_slot] as Button).grab_focus.call_deferred()

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 48)
	column.add_child(row)
	_build_stage(row)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.custom_minimum_size = Vector2(620, 480)
	_grid.add_theme_constant_override(&"h_separation", 16)
	_grid.add_theme_constant_override(&"v_separation", 16)
	row.add_child(_grid)

	_caption = UiKit.typed(column, " ", UiKit.SMALL)
	UiKit.button(column, tr("MENU_BACK"), _close, "main").size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_open(_slot)


func _process(delta: float) -> void:
	if _turn != null:
		_turn.rotate_y(delta * 0.8)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _open(slot: String) -> void:
	_slot = slot
	for name: String in _tabs:
		for state: StringName in [&"font_color", &"font_focus_color", &"font_hover_color"]:
			(_tabs[name] as Button).add_theme_color_override(state, Tokens.ALARM_RED if name == slot else Tokens.INK)
	_caption.text = " "
	_look = Profile.look()
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_item("")
	for id: String in Profile.cosmetics():
		if Profile.cosmetics()[id]["slot"] == slot:
			_item(id)
	_dress()


func _item(id: String) -> void:
	var picture: Texture2D = Icons.shape("none") if id.is_empty() else Icons.cosmetic(id)
	var open: bool = id.is_empty() or Profile.can_wear(id)
	var tile: Button = _tile(_grid, picture, 144.0, _pick.bind(id))
	if not id.is_empty():
		_swatch(tile, Color(str(Profile.cosmetics()[id]["color"])))
	var text: String = tr("META_NONE") if id.is_empty() else tr("COS_" + id.to_upper())
	if Profile.equipped(_slot) == id:
		_corner(tile, Art.icon("tick", Tokens.ALARM_RED))
		text += "  - " + tr("META_EQUIPPED")
	elif not open:
		var unlock: String = Profile.cosmetics()[id]["unlock"]
		if unlock == "pack":
			_corner(tile, Icons.shape("pack"))
			text += "  - " + tr("META_PACK")
		else:
			_corner(tile, Icons.achievement(unlock))
			text += "  - " + tr("ACH_" + unlock.to_upper())
		_corner(tile, Icons.shape("lock"), true)
	var show: Callable = func() -> void:
		_caption.text = text
		_look = Profile.look()
		if id.is_empty():
			_look.erase(_slot)
		else:
			_look[_slot] = id
		_dress()
	tile.mouse_entered.connect(show)
	tile.focus_entered.connect(show)


## Locked items can be looked at but not put on.
func _pick(id: String) -> void:
	if not id.is_empty() and not Profile.can_wear(id):
		return
	var index: int = 0
	for tile: Node in _grid.get_children():
		if (tile as Control).has_focus():
			index = tile.get_index()
	Profile.equip(_slot, id)
	_open(_slot)
	(_grid.get_child(index) as Control).grab_focus()


func _tile(parent: Node, picture: Texture2D, side: float, action: Callable) -> Button:
	var tile: Button = UiKit.button(parent, "", action)
	tile.custom_minimum_size = Vector2(side, side)
	var mark: TextureRect = Art.rect(tile, picture, 74.0)
	mark.position = Vector2((side - 74.0) * 0.5, 26)
	mark.size = Vector2(74, 74)
	return tile


## A strip of the item's own colour along the bottom, like a paint sample.
func _swatch(tile: Button, color: Color) -> void:
	var strip: ColorRect = ColorRect.new()
	strip.color = color
	strip.position = Vector2(3, 121)
	strip.size = Vector2(138, 20)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(strip)


func _corner(tile: Button, picture: Texture2D, left: bool = false) -> void:
	var mark: TextureRect = Art.rect(tile, picture, 36.0)
	mark.size = Vector2(36, 36)
	mark.position = Vector2(8 if left else 100, 8)


func _build_stage(parent: Node) -> void:
	var holder: SubViewportContainer = SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(520, 520)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(520, 520)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	holder.add_child(view)
	_stage = Node3D.new()
	view.add_child(_stage)
	var world: WorldEnvironment = WorldEnvironment.new()
	var sky: Environment = Environment.new()
	sky.background_mode = Environment.BG_CLEAR_COLOR
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color.WHITE
	sky.ambient_light_energy = 0.6
	world.environment = sky
	_stage.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	_stage.add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_stage.add_child(_camera)


## Rebuilds the preview for the slot being browsed.
func _dress() -> void:
	if _turn != null:
		_turn.queue_free()
	var effect: Node = _stage.get_node_or_null("Effect")
	if effect != null:
		effect.free()
	_turn = Node3D.new()
	_turn.rotation.y = 0.5
	_stage.add_child(_turn)
	_turn.add_child(Models.make(Settings.get_value("player", "character", "oinkers"), Tokens.PLAYER_COLORS[0]))
	Cosmetics.apply_character(_turn, _look)
	_aim(Vector3(0, 1.5, -3.6), Vector3(0, 0.95, 0))
	if _slot == "effect":
		var burst: Node3D = Node3D.new()
		burst.name = "Effect"
		_stage.add_child(burst)
		Cosmetics.play_effect(burst, "settled", Vector3.ZERO, _look)


func _aim(from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(from, at)
