# Cosmetics: pick a kind, see it on your character, flag and vault, and put it on. Locked items
# show the achievement that opens them, or a box for packs sold later. No shop here.
extends Node

signal closed

const Art := preload("res://scripts/art/card_icons.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const Cosmetics := preload("res://scripts/meta/cosmetics.gd")
const Icons := preload("res://scripts/meta/meta_icons.gd")
const Models := preload("res://scripts/art/character_models.gd")
const Picto := preload("res://scripts/ui/picto.gd")

var _slot: String = "hat"
var _look: Dictionary = {}
var _grid: GridContainer
var _caption: Label
var _title: Label
var _stage: Node3D
var _turn: Node3D
var _camera: Camera3D
var _flag: Node3D


func _ready() -> void:
	Profile.check_achievements()
	Profile.save()
	var column: VBoxContainer = UiKit.centered(self, 8)
	UiKit.dim(column)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override(&"separation", 14)
	column.add_child(tabs)
	var first: Button
	for slot: String in Profile.SLOTS:
		var tab: Button = _tile(tabs, Icons.shape(slot), 110.0, _open.bind(slot))
		tab.tooltip_text = tr("META_" + slot.to_upper())
		if slot == _slot:
			first = tab
	first.grab_focus.call_deferred()
	_title = UiKit.label(column, " ", UiKit.TEXT, Tokens.INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 32)
	column.add_child(row)
	_build_stage(row)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.custom_minimum_size = Vector2(620, 480)
	_grid.add_theme_constant_override(&"h_separation", 14)
	_grid.add_theme_constant_override(&"v_separation", 14)
	row.add_child(_grid)

	_caption = UiKit.label(column, " ", UiKit.SMALL, Tokens.INK)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back: Button = UiKit.button(column, tr("META_BACK"), _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Picto.on_button(back, "leave")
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
	_title.text = tr("META_" + slot.to_upper())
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
	var text: String = tr("META_NONE") if id.is_empty() else tr("COS_" + id.to_upper())
	if Profile.equipped(_slot) == id:
		_corner(tile, Art.icon("tick"))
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
	tile.icon = picture
	tile.expand_icon = true
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.custom_minimum_size = Vector2(side, side)
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return tile


func _corner(tile: Button, picture: Texture2D, left: bool = false) -> void:
	var mark: TextureRect = Art.rect(tile, picture, 52.0)
	mark.size = Vector2(52, 52)
	mark.position = Vector2(4 if left else 88, 88)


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
	sky.ambient_light_energy = 0.55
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
	for node: Node in [_turn, _flag]:
		if node != null:
			node.queue_free()
	_turn = null
	_flag = null
	var effect: Node = _stage.get_node_or_null("Effect")
	if effect != null:
		effect.free()
	for child: Node in _stage.get_children():
		if str(child.name).begins_with("Vault"):
			child.free()
	var color: Color = Tokens.PLAYER_COLORS[0]
	if _slot == "flag":
		_flag = _sample_flag(color)
		Cosmetics.apply_flag(_flag, _look)
		_aim(Vector3(0, 0, 4.2), Vector3(0, -0.1, 0))
	elif _slot == "vault":
		_turn = Node3D.new()
		_stage.add_child(_turn)
		var block: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(1.6, 1.6, 1.6)
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = color
		box.material = paint
		block.mesh = box
		block.position.y = 0.8
		_turn.add_child(block)
		Cosmetics.apply_vault(_turn, Vector3.ZERO, _look)
		_aim(Vector3(0, 5.0, 6.6), Vector3(0, 0.3, 0))
	else:
		_turn = Node3D.new()
		_turn.rotation.y = 0.5
		_stage.add_child(_turn)
		_turn.add_child(Models.make(Settings.get_value("player", "character", "oinkers"), color))
		Cosmetics.apply_character(_turn, _look)
		_aim(Vector3(0, 1.5, -3.6), Vector3(0, 0.95, 0))
		if _slot == "effect":
			var burst: Node3D = Node3D.new()
			burst.name = "Effect"
			_stage.add_child(burst)
			Cosmetics.play_effect(burst, "deed_banked", Vector3.ZERO, _look)


func _aim(from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(from, at)


## The same shape as the city's flags: cloth first, then the rod.
func _sample_flag(color: Color) -> Node3D:
	var flag: Node3D = Node3D.new()
	for part: Array in [[Vector3(1.1, 1.7, 0.06), Vector3.ZERO, color],
			[Vector3(1.35, 0.09, 0.12), Vector3(0, 0.9, 0), Tokens.LOOT_GOLD]]:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = part[0]
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = part[2]
		mesh.material = paint
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = mesh
		piece.position = part[1]
		flag.add_child(piece)
	_stage.add_child(flag)
	return flag
