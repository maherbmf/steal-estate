# Builds grey-box solids and floating labels in code. Stateless helper.
class_name GreyBox
extends RefCounted


static func box(parent: Node, center: Vector3, size: Vector3, color: Color,
		rotation: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = center
	body.rotation = rotation
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	body.add_child(instance)
	parent.add_child(body)
	return body


static func label(parent: Node, at: Vector3, text: String) -> void:
	var node: Label3D = Label3D.new()
	node.position = at
	node.text = text
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.pixel_size = Tokens.LABEL_PIXEL_SIZE
	node.font_size = 64
	node.outline_size = 16
	node.modulate = Tokens.PAPER
	node.outline_modulate = Tokens.INK
	parent.add_child(node)
