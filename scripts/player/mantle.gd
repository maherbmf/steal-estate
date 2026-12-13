# Finds a ledge the player can climb onto automatically. Pure physics queries, no state.
class_name Mantle
extends RefCounted

const REACH_M: float = 0.3
const LIFT_M: float = 0.05


## Returns the standing position on top of the ledge ahead, or null if there is none.
## ground_y is the last floor the player stood on, so a jump cannot raise the limit.
static func find_target(player: CharacterBody3D, direction: Vector3, ground_y: float,
		shape: CapsuleShape3D) -> Variant:
	if not player.is_on_wall() or player.get_wall_normal().dot(direction) > -0.5:
		return null
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var ahead: Vector3 = player.global_position - player.get_wall_normal() * (shape.radius + REACH_M)
	var top: Vector3 = Vector3(ahead.x, ground_y + Rules.f(&"move.mantle_m") + 0.02, ahead.z)
	var bottom: Vector3 = Vector3(ahead.x, player.global_position.y + Rules.f(&"move.mantle_min_m"), ahead.z)
	if top.y <= bottom.y:
		return null
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			top, bottom, player.collision_mask, [player.get_rid()])
	var hit: Dictionary = space.intersect_ray(ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return null
	var target: Vector3 = (hit["position"] as Vector3) + Vector3.UP * LIFT_M
	var room: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	room.shape = shape
	room.transform = Transform3D(Basis.IDENTITY, target + Vector3.UP * shape.height * 0.5)
	room.collision_mask = player.collision_mask
	room.exclude = [player.get_rid()]
	return target if space.intersect_shape(room, 1).is_empty() else null
