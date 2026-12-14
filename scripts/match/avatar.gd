# Another player as seen on this machine: the character, a name tag and what their body is doing.
class_name Avatar
extends Node3D

const Rig := preload("res://scripts/art/character_rig.gd")
const Picto := preload("res://scripts/ui/picto.gd")
const TUMBLE_RATE: float = 16.0
const TAG_PIXEL_SIZE: float = 0.0034

var body: Node3D = Node3D.new()
var tag: Label3D = Label3D.new()
var character: String = ""

var _rig: Rig
var _speaker: Sprite3D
var _crown: Sprite3D


func _init(id: String, color: Color) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	character = id
	add_child(body)
	CharacterMesh.build(body, character, color)
	_rig = rig_of(body)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font = UiKit.Style.heavy_font()
	tag.font_size = 72
	tag.outline_size = 18
	tag.pixel_size = TAG_PIXEL_SIZE
	tag.outline_modulate = Tokens.NIGHT
	tag.position.y = 2.35
	add_child(tag)


static func rig_of(holder: Node3D) -> Rig:
	for child: Node in holder.get_children():
		if child is Rig and not child.is_queued_for_deletion():
			return child
	return null


## floors on the head, hands pulling at a house, lying on the ground.
func pose(floors: int, pulling: bool, lying: bool, swimming: bool, delta: float) -> void:
	_rig.load_floors = floors
	_rig.pulling = pulling
	var blend: float = 1.0 - exp(-TUMBLE_RATE * delta)
	body.rotation.x = lerp_angle(body.rotation.x, -PI * 0.5 if lying else (-0.5 if swimming else 0.0), blend)
	body.position.y = lerpf(body.position.y, 0.3 if lying else 0.0, blend)
	# The tag sits above whatever they carry.
	tag.position.y = lerpf(tag.position.y, 2.35 if floors == 0 else 2.6 + 1.12 * floors + 1.9, blend)


func set_crown(on: bool) -> void:
	if on and _crown == null:
		_crown = Picto.sprite(self, "crown", 0.5)
		_crown.modulate = Tokens.LOOT_GOLD
	if _crown != null:
		_crown.visible = on
		_crown.position.y = tag.position.y + 0.5


## A loudspeaker over the head while this player is heard.
func set_speaking(on: bool) -> void:
	if on and _speaker == null:
		_speaker = Picto.sprite(self, "speaker", 0.6)
	if _speaker != null:
		_speaker.visible = on
		_speaker.position.y = tag.position.y + 0.5
