# The four characters, told apart by silhouette and marked with the player's colour and symbol
# so colour is never the only cue. The rig animates itself. Cosmetic only.
class_name CharacterMesh
extends RefCounted

const Models := preload("res://scripts/art/character_models.gd")


static func build(parent: Node3D, character: String, color: Color) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	parent.add_child(Models.make(character, color))
