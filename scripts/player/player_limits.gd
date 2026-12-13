# What the match allows the local player to do right now. The host decides; this obeys.
class_name PlayerLimits
extends RefCounted

const SWIM_Y: float = -1.4
const WATER_FLOOR_Y: float = -2.2

var frozen: bool = false
var knocked: bool = false
var rooted: bool = false
var speed_scale: float = 1.0
var sprint_scale: float = 1.0
## Non-zero while lunging.
var lunge: Vector3 = Vector3.ZERO
var lunge_left_s: float = 0.0
var ride: Dictionary = {}
var ride_time: float = 0.0
var layout: CityLayout = null
var closed_vaults: Array[Vector3] = []


## Rides, lunges and knockdowns replace normal movement. Returns true if it did.
func apply_override(player: Player, delta: float) -> bool:
	if not ride.is_empty():
		ride_time += delta
		player.global_position = Rides.point(ride, ride_time)
		player.velocity = Vector3.ZERO
		player.state = Player.State.RIDING
		player.input.jump_pressed = false
		if ride_time >= ride["end"]:
			ride = {}
			player.set_ground(0.0)
			player.state = Player.State.IDLE
		return true
	if knocked or frozen:
		player.input.jump_pressed = false
		player.velocity = Vector3(0, player.velocity.y - Rules.f(&"move.gravity_mps2") * delta, 0)
		player.move_and_slide()
		player.state = Player.State.KNOCKED_DOWN if knocked else Player.State.CRACKING
		return true
	if lunge_left_s > 0.0:
		lunge_left_s -= delta
		player.velocity = Vector3(lunge.x, 0.0, lunge.z)
		player.move_and_slide()
		keep_out(player)
		player.state = Player.State.LUNGE
		if lunge_left_s <= 0.0:
			player.velocity = lunge.normalized() * Rules.f(&"move.run_mps") * 0.3
		return true
	return false


## Slow swimming in the canal; ladders lift the player out.
func swim(player: Player, delta: float) -> bool:
	if layout == null or not layout.in_water(player.global_position) or player.global_position.y > -0.3:
		return false
	player.state = Player.State.SWIMMING
	player.input.jump_pressed = false
	player.set_ground(WATER_FLOOR_Y)
	var direction: Vector3 = player.input.direction()
	var flat: Vector3 = direction * Rules.f(&"canal.swim_mps")
	var rise: float = clampf((SWIM_Y - player.global_position.y) * 6.0, -6.0, 2.0)
	player.velocity = Vector3(flat.x, rise, flat.z)
	player.move_and_slide()
	if direction.length() > 0.4:
		for ladder: Vector3 in layout.ladders:
			if CityLayout.flat_distance(player.global_position, ladder) <= Rules.f(&"canal.ladder_reach_m"):
				player.climb_to(_bank(ladder))
				break
	return true


## Rival vaults are safe ground: a soft wall pushes visitors out.
func keep_out(player: Player) -> void:
	if layout == null:
		return
	var radius: float = layout.n("vault_zone_m")
	for vault: Vector3 in closed_vaults:
		var offset: Vector3 = player.global_position - vault
		offset.y = 0.0
		if offset.length() < radius:
			var edge: Vector3 = vault + offset.normalized() * radius
			player.global_position = Vector3(edge.x, player.global_position.y, edge.z)


func _bank(ladder: Vector3) -> Vector3:
	var reach: float = maxf(absf(ladder.x), absf(ladder.z))
	var inner: bool = reach < layout.n("island_half") + layout.n("moat_width") * 0.5
	var step: float = -1.2 if inner else 1.2
	var out: Vector3 = Vector3(signf(ladder.x), 0, 0) if absf(ladder.x) >= absf(ladder.z) \
			else Vector3(0, 0, signf(ladder.z))
	return Vector3(ladder.x, 0.05, ladder.z) + out * step
