# Another player as seen on this machine: character, name tag, cash bag and carried Deed.
class_name Avatar
extends Node3D

const Props := preload("res://scripts/art/character_props.gd")
const Rig := preload("res://scripts/art/character_rig.gd")
const TUMBLE_RATE: float = 18.0
## Name tags are kept small so they do not fill the screen while aiming.
const TAG_PIXEL_SIZE: float = 0.0032
## How far each character's back is from its middle, so the bag hangs outside it.
const BACK_M: Dictionary = {"oinkers": 0.47, "vaultie": 0.34, "sackett": 0.46, "ching": 0.36}

var body: Node3D = Node3D.new()
var tag: Label3D
var bag: Node3D = Node3D.new()
var deed: Node3D = Node3D.new()

var _rig: Rig
var _ribbon: StandardMaterial3D
var _speaker: Sprite3D


func _init(character: String, color: Color) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(body)
	CharacterMesh.build(body, character, color)
	_rig = body.get_child(body.get_child_count() - 1) as Rig
	GreyBox.label(self, Vector3(0, 2.2, 0), "")
	tag = get_child(get_child_count() - 1) as Label3D
	tag.pixel_size = TAG_PIXEL_SIZE
	tag.position.y = 2.35
	# Both hang on the rig, so they turn, lean and tumble with the character.
	Props.cash_bag(bag)
	bag.position = Vector3(0, 0.82, BACK_M.get(_rig.character, 0.45))
	bag.visible = false
	_rig.body.add_child(bag)
	_ribbon = Props.deed_roll(deed, Tokens.PAPER)
	var arm: Vector3 = _rig.arms[1].position
	deed.position = Vector3(arm.x + 0.26, arm.y + 0.4, -0.05)
	deed.visible = false
	_rig.body.add_child(deed)


## Updates the things that show what a player carries (spec 4.5).
func dress(info: Dictionary, deed_color: Color) -> void:
	var size: int = Economy.bag_size(info["carried"])
	bag.visible = size > 0
	bag.scale = Vector3.ONE * (0.6 + 0.22 * size)
	bag.position.z = float(BACK_M.get(_rig.character, 0.45)) + 0.17 * bag.scale.x
	deed.visible = not str(info["deed"]).is_empty()
	_rig.holding = deed.visible
	if deed.visible:
		_ribbon.albedo_color = deed_color


## A loudspeaker over the head while this player is heard.
func set_speaking(on: bool) -> void:
	if on and _speaker == null:
		_speaker = CityBuilder.icon(self, Vector3(0, 2.75, 0), "speaker", 0.6)
	if _speaker != null:
		_speaker.visible = on


func set_down(is_down: bool) -> void:
	var blend: float = 1.0 - exp(-TUMBLE_RATE * get_process_delta_time()) if is_inside_tree() else 1.0
	body.rotation.x = lerp_angle(body.rotation.x, -PI * 0.5 if is_down else 0.0, blend)
	body.position.y = lerpf(body.position.y, 0.3 if is_down else 0.0, blend)
