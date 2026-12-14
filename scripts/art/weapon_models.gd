# What each character shoots with, built from plain shapes and hung on its rig. Cosmetic.
# -Z is forward. The child named "Muzzle" is where flashes and tracers start.
extends RefCounted

const Rig := preload("res://scripts/art/character_rig.gd")
const PINK: Color = Color("#c97f8b")
const PAPER: Color = Color("#fff6e3")


## Adds the weapon to the character found under `holder`; returns it, or null without a rig.
static func attach(holder: Node, character: String) -> Node3D:
	var rig: Rig = null
	for child: Node in holder.get_children():
		if child is Rig and not child.is_queued_for_deletion():
			rig = child
	if rig == null:
		return null
	var gun: Node3D = build(character)
	rig.body.add_child(gun)
	return gun


static func build(character: String) -> Node3D:
	var gun: Node3D = Node3D.new()
	gun.name = "Gun"
	var muzzle: Marker3D = Marker3D.new()
	muzzle.name = "Muzzle"
	gun.add_child(muzzle)
	match character:
		"oinkers":
			# A coin chute out of the snout.
			gun.position = Vector3(0, 0.92, -0.55)
			_tube(gun, 0.13, 0.26, PINK.darkened(0.15), Vector3(0, 0, -0.08))
			_tube(gun, 0.16, 0.06, Tokens.LOOT_GOLD, Vector3(0, 0, -0.23))
			_tube(gun, 0.08, 0.02, Tokens.INK, Vector3(0, 0, -0.27))
			muzzle.position = Vector3(0, 0, -0.32)
		"vaultie":
			# A fat barrel swung out of the safe door.
			gun.position = Vector3(0, 0.8, -0.42)
			_box(gun, Vector3(0.36, 0.36, 0.1), Tokens.STEEL.darkened(0.2), Vector3.ZERO)
			_tube(gun, 0.14, 0.42, Tokens.STEEL.darkened(0.45), Vector3(0, 0, -0.22))
			_tube(gun, 0.17, 0.08, Tokens.LOOT_GOLD, Vector3(0, 0, -0.42))
			_tube(gun, 0.1, 0.02, Tokens.INK, Vector3(0, 0, -0.47))
			muzzle.position = Vector3(0, 0, -0.52)
		"sackett":
			# A shoulder tube with a coin pouch sitting in its mouth.
			gun.position = Vector3(0.44, 1.02, -0.18)
			_tube(gun, 0.12, 0.72, Color("#7a5636"), Vector3.ZERO)
			_tube(gun, 0.15, 0.1, Tokens.INK, Vector3(0, 0, -0.34))
			_ball(gun, 0.14, Color("#a3854f"), Vector3(0, 0, -0.45))
			_box(gun, Vector3(0.07, 0.18, 0.08), Tokens.INK, Vector3(0, -0.17, 0.08))
			muzzle.position = Vector3(0, 0, -0.62)
		_:
			# A long rifle that prints: till body, receipt roll and barrel.
			gun.position = Vector3(0.4, 0.82, -0.2)
			_box(gun, Vector3(0.16, 0.2, 0.42), Color("#2b2a30"), Vector3.ZERO)
			_tube(gun, 0.05, 0.7, Tokens.INK, Vector3(0, 0.03, -0.52))
			_tube(gun, 0.08, 0.1, Tokens.LOOT_GOLD, Vector3(0, 0.03, -0.86))
			_ball(gun, 0.1, PAPER, Vector3(0, 0.17, 0.05))
			_box(gun, Vector3(0.1, 0.14, 0.22), Color("#7a5636"), Vector3(0, -0.04, 0.3))
			muzzle.position = Vector3(0, 0.03, -0.95)
	return gun


static func _add(parent: Node3D, mesh: PrimitiveMesh, color: Color, at: Vector3) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	mesh.material = material
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part


static func _box(parent: Node3D, size: Vector3, color: Color, at: Vector3) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	_add(parent, mesh, color, at)


## A cylinder lying along the barrel.
static func _tube(parent: Node3D, radius: float, length: float, color: Color, at: Vector3) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	_add(parent, mesh, color, at).rotation.x = PI * 0.5


static func _ball(parent: Node3D, radius: float, color: Color, at: Vector3) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	_add(parent, mesh, color, at)
