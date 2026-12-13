# Puts a player's chosen cosmetics on their character, flags, vault and bank moments. Looks only:
# nothing here touches collision, player colours or rules. Unknown or misplaced ids are ignored,
# so a look received from another computer is safe to pass straight in.
extends RefCounted

const Profile := preload("res://scripts/meta/profile.gd")
const Kit := preload("res://scripts/art/character_kit.gd")
const Icons := preload("res://scripts/meta/meta_icons.gd")

const NODE: String = "Cosmetic"
## Where a hat sits on each character, on the rig's body.
const HAT_AT: Dictionary = {"oinkers": Vector3(0, 1.31, -0.13), "vaultie": Vector3(-0.1, 1.39, -0.08),
		"sackett": Vector3(0, 0.34, 0), "ching": Vector3(0, 1.53, 0.02)}
const EFFECT_EVENTS: Array[String] = ["deed_banked", "street_complete", "claim_done"]


static func item(look: Dictionary, slot: String) -> String:
	var id: String = str(look.get(slot, ""))
	return id if Profile.cosmetics().get(id, {}).get("slot", "") == slot else ""


static func color(id: String) -> Color:
	return Color(str(Profile.cosmetics()[id]["color"]))


## `parent` is the character or any node above it (an Avatar, the player's Visual).
static func apply_character(parent: Node, look: Dictionary) -> void:
	var rig: Node3D = _find_rig(parent)
	if rig == null:
		return
	var body: Node3D = rig.get("body")
	_clear(body)
	var top: Node3D = (rig.get("parts") as Dictionary).get("top")
	if top != null:
		_clear(top)
	var skin: String = item(look, "skin")
	var coat: StandardMaterial3D = null
	if not skin.is_empty():
		coat = StandardMaterial3D.new()
		coat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		coat.albedo_color = Color(color(skin), 0.55)
		coat.metallic = 0.7 if skin in ["skin_gold", "skin_chrome"] else 0.1
		coat.roughness = 0.85 if skin == "skin_rusty" else 0.25
	for mesh: Node in body.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).material_overlay = coat
	var hat: String = item(look, "hat")
	if hat.is_empty():
		return
	var character: String = str(rig.get("character"))
	var holder: Node3D = _holder(top if character == "sackett" and top != null else body)
	holder.position = HAT_AT.get(character, HAT_AT["oinkers"])
	_hat(holder, hat, color(hat))


## `flag` is one of the flags CityBuilder returns. Safe to call every frame.
static func apply_flag(flag: Node3D, look: Dictionary) -> void:
	var id: String = item(look, "flag")
	if flag.get_meta("style", "") == id:
		return
	flag.set_meta("style", id)
	_clear(flag)
	var banner: Node3D = flag.get_child(0) as Node3D
	if id.is_empty() or banner == null:
		return
	var holder: Node3D = _holder(flag)
	holder.transform = banner.transform
	var tint: Color = color(id)
	var kit: Kit = Kit.new()
	for face: float in [-0.045, 0.045]:
		match id:
			"flag_stripes":
				for i: int in 3:
					kit.box(Kit.MATTE_FLAT, Vector3(0, 0.45 - i * 0.45, face), Vector3(1.1, 0.18, 0.02), 0.004, tint)
			"flag_checker":
				for x: int in 4:
					for y: int in 6:
						if (x + y) % 2 == 0:
							kit.box(Kit.MATTE_FLAT, Vector3(-0.41 + x * 0.275, 0.71 - y * 0.283, face),
									Vector3(0.275, 0.283, 0.015), 0.003, tint)
			"flag_star":
				kit.slab(Kit.MATTE_FLAT, Vector3(0, 0, face), Kit.star(5, 0.42, 0.18), 0.02, tint)
	match id:
		"flag_tails":
			for side: float in [-1.0, 1.0]:
				kit.slab(Kit.MATTE, Vector3(side * 0.34, -0.98, 0), PackedVector2Array([Vector2(-0.2, 0.14),
						Vector2(0.2, 0.14), Vector2(side * 0.2, -0.34)]), 0.05, tint)
		"flag_fringe":
			for i: int in 9:
				kit.box(Kit.METAL, Vector3(-0.48 + i * 0.12, -0.95, 0), Vector3(0.06, 0.24, 0.05), 0.02, tint)
	kit.commit(holder)


## Decorates the vault standing at `at`. `key` separates the players' vaults under one parent.
static func apply_vault(parent: Node3D, at: Vector3, look: Dictionary) -> void:
	var key: String = "Vault%d_%d" % [roundi(at.x), roundi(at.z)]
	var old: Node = parent.get_node_or_null(key)
	if old != null:
		parent.remove_child(old)
		old.queue_free()
	var id: String = item(look, "vault")
	if id.is_empty():
		return
	var holder: Node3D = Node3D.new()
	holder.name = key
	holder.position = at
	parent.add_child(holder)
	var tint: Color = color(id)
	var kit: Kit = Kit.new()
	if id == "vault_neon":
		kit.ring(Kit.GLINT, Vector3(0, 0.25, 0), 2.6, 0.08, tint, Basis(Vector3.RIGHT, PI * 0.5), 40, 6)
	else:
		for i: int in 6:
			var angle: float = TAU * i / 6.0 + 0.5
			var spot: Vector3 = Vector3(cos(angle), 0, sin(angle)) * 2.6
			match id:
				"vault_coins":
					for n: int in 2 + i % 3:
						kit.lathe(Kit.METAL, spot + Vector3(0, n * 0.11, 0), PackedVector2Array([Vector2(0.0, 0),
								Vector2(0.28, 0), Vector2(0.28, 0.09), Vector2(0.0, 0.09)]), tint, 14)
				"vault_lamps":
					kit.tube(Kit.METAL, PackedVector3Array([spot, spot + Vector3.UP * 1.3]), 0.06, 0.05, Kit.INK, 8)
					kit.ball(Kit.GLINT, spot + Vector3.UP * 1.45, Vector3.ONE * 0.2, tint)
				"vault_garden":
					kit.ball(Kit.MATTE, spot + Vector3.UP * 0.3, Vector3(0.42, 0.34, 0.42), tint)
					kit.ball(Kit.MATTE, spot + Vector3(0.1, 0.65, 0), Vector3.ONE * 0.13, Color("ff6f8f"))
				"vault_cones":
					kit.lathe(Kit.GLOSS, spot, PackedVector2Array([Vector2(0.28, 0), Vector2(0.06, 0.75),
							Vector2(0.0, 0.78)]), tint, 12)
					kit.box(Kit.MATTE, spot + Vector3.UP * 0.03, Vector3(0.65, 0.07, 0.65), 0.02, Kit.INK)
	kit.commit(holder)


## An extra burst when the owner of `look` claims, banks a Deed or completes a street.
static func play_effect(parent: Node3D, type: String, at: Vector3, look: Dictionary) -> void:
	var id: String = item(look, "effect")
	if id.is_empty() or not type in EFFECT_EVENTS or not parent.is_inside_tree():
		return
	var burst: CPUParticles3D = CPUParticles3D.new()
	# Each scrap is a little picture that faces the camera.
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(0.26, 0.26)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_texture = Icons.shape("effect" if id == "effect_gold" else id, color(id))
	mesh.material = paint
	burst.mesh = mesh
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = 60
	burst.lifetime = 2.2
	burst.direction = Vector3.UP
	burst.spread = 180.0 if id == "effect_fireworks" else 35.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 6.0
	burst.angle_max = 30.0 if id == "effect_gold" else 0.0
	burst.gravity = Vector3(0, 0.8 if id == "effect_bubbles" else -5.0, 0)
	parent.add_child(burst)
	burst.position = at + Vector3.UP * (3.0 if id == "effect_fireworks" else 0.6)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


static func _hat(holder: Node3D, id: String, tint: Color) -> void:
	var kit: Kit = Kit.new()
	match id:
		"hat_cap":
			kit.ball(Kit.MATTE, Vector3(0, 0.04, 0), Vector3(0.24, 0.16, 0.24), tint)
			kit.box(Kit.MATTE, Vector3(0, 0.05, -0.27), Vector3(0.26, 0.035, 0.22), 0.015, tint)
		"hat_crown":
			kit.ring(Kit.METAL, Vector3(0, 0.05, 0), 0.19, 0.045, tint, Basis(Vector3.RIGHT, PI * 0.5), 20, 8)
			for i: int in 5:
				var angle: float = TAU * i / 5.0
				var spot: Vector3 = Vector3(sin(angle), 0, cos(angle)) * 0.19
				kit.tube(Kit.METAL, PackedVector3Array([spot, spot + Vector3.UP * 0.22]), 0.06, 0.01, tint, 8)
		"hat_tophat", "hat_chef":
			kit.lathe(Kit.MATTE, Vector3.ZERO, PackedVector2Array([Vector2(0.27, 0), Vector2(0.27, 0.04),
					Vector2(0.17, 0.05), Vector2(0.18, 0.36), Vector2(0.0, 0.37)]), tint, 20)
			if id == "hat_chef":
				kit.ball(Kit.MATTE, Vector3(0, 0.39, 0), Vector3(0.25, 0.13, 0.25), tint)
			else:
				kit.ring(Kit.GLOSS, Vector3(0, 0.1, 0), 0.175, 0.025, Tokens.ALARM_RED,
						Basis(Vector3.RIGHT, PI * 0.5), 20, 6)
		"hat_party":
			kit.lathe(Kit.GLOSS, Vector3.ZERO, PackedVector2Array([Vector2(0.18, 0), Vector2(0.0, 0.42)]), tint, 16)
			kit.ball(Kit.MATTE, Vector3(0, 0.44, 0), Vector3.ONE * 0.065, Tokens.LOOT_GOLD)
		"hat_halo":
			kit.ring(Kit.GLINT, Vector3(0, 0.32, 0), 0.22, 0.03, tint, Basis(Vector3.RIGHT, PI * 0.5), 24, 6)
		"hat_cowboy":
			kit.lathe(Kit.MATTE, Vector3.ZERO, PackedVector2Array([Vector2(0.4, 0.07), Vector2(0.3, 0.02),
					Vector2(0.18, 0.04), Vector2(0.15, 0.24), Vector2(0.0, 0.21)]), tint, 22)
	kit.commit(holder)


static func _find_rig(node: Node) -> Node3D:
	if node is Node3D and node.get("body") is Node3D and node.get("parts") is Dictionary:
		return node as Node3D
	for child: Node in node.get_children():
		if not child.is_queued_for_deletion():
			var found: Node3D = _find_rig(child)
			if found != null:
				return found
	return null


static func _holder(parent: Node) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = NODE
	parent.add_child(holder)
	return holder


static func _clear(parent: Node) -> void:
	var old: Node = parent.get_node_or_null(NODE)
	if old != null:
		parent.remove_child(old)
		old.queue_free()
