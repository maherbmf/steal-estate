# Loads the toy models (made by tools/models_v3) and gives them the game's materials. Every copy of
# a model shares one mesh, so the engine draws repeats together. Cosmetic only.
class_name ToyModels
extends RefCounted

const DIR: String = "res://assets/models/toy/%s.glb"

static var _scenes: Dictionary = {}
static var _materials: Dictionary = {}


## Lets go of the kept models when the game closes.
static func clear() -> void:
	for kept: Variant in _scenes.values():
		if kept is Node:
			(kept as Node).free()
	_scenes.clear()
	_materials.clear()


static func make(id: String) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(DIR % id)
		var sample: Node = (_scenes[id] as PackedScene).instantiate()
		_dress(sample, id.begins_with("town"))
		# The meshes are shared resources: keep them alive with their new materials.
		_scenes[id + "#"] = sample
	return (_scenes[id] as PackedScene).instantiate() as Node3D


## The mesh of a model made of one piece, for drawing many at once.
static func mesh(id: String) -> Mesh:
	if not _scenes.has(id):
		make(id).free()
	return (_scenes[id + "#"] as Node).find_children("*", "MeshInstance3D", true, false)[0].get("mesh")


## Places many copies with one draw call per material.
static func scatter(parent: Node3D, id: String, places: Array[Transform3D], shadows: bool = true) -> void:
	if places.is_empty():
		return
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh(id)
	many.instance_count = places.size()
	for index: int in places.size():
		many.set_instance_transform(index, places[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


static func material(finish: String) -> Material:
	if _materials.has(finish):
		return _materials[finish]
	if finish in ["brick", "matte", "gloss"]:
		var worn: ShaderMaterial = ShaderMaterial.new()
		worn.shader = load("res://assets/shaders/surface.gdshader") as Shader
		worn.set_shader_parameter("brick", 1.0 if finish == "brick" else 0.0)
		worn.set_shader_parameter("rough", {"brick": 0.7, "matte": 0.72, "gloss": 0.36}[finish])
		worn.set_shader_parameter("grime", 0.12 if finish == "gloss" else 0.5)
		_materials[finish] = worn
		return worn
	if finish == "neon":
		var bulb: StandardMaterial3D = StandardMaterial3D.new()
		bulb.vertex_color_use_as_albedo = true
		bulb.emission_enabled = true
		bulb.emission = Color("ffc46a")
		bulb.emission_energy_multiplier = 2.2
		_materials[finish] = bulb
		return bulb
	if finish == "windows":
		var rooms: ShaderMaterial = ShaderMaterial.new()
		rooms.shader = load("res://assets/shaders/windows.gdshader") as Shader
		_materials[finish] = rooms
		return rooms
	if finish == "glow":
		var lit: ShaderMaterial = ShaderMaterial.new()
		lit.shader = load("res://assets/shaders/glow.gdshader") as Shader
		_materials[finish] = lit
		return lit
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.vertex_color_use_as_albedo = true
	match finish:
		"metal":
			made.roughness = 0.3
			made.metallic = 0.75
		"leaf":
			made.roughness = 0.9
			made.metallic_specular = 0.2
			made.backlight_enabled = true
			made.backlight = Color(0.05, 0.07, 0.05)
		_:
			made.roughness = 0.78
			made.metallic_specular = 0.35
	_materials[finish] = made
	return made


## How much the windows shine, 0 in the early evening to 1 at night.
static func set_night(amount: float) -> void:
	for lit: String in ["glow", "windows"]:
		(material(lit) as ShaderMaterial).set_shader_parameter("night", lerpf(1.1, 2.0, amount))


static func _dress(root: Node, town: bool) -> void:
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		var shape: Mesh = (found as MeshInstance3D).mesh
		for surface: int in shape.get_surface_count():
			var old: Material = shape.surface_get_material(surface)
			if old != null and not old.resource_name.is_empty():
				shape.surface_set_material(surface, material("windows" if town and old.resource_name == "glow" else old.resource_name))
