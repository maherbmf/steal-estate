# What the match allows the local player to do right now. The host decides; this obeys.
class_name PlayerLimits
extends RefCounted

## Feet height while swimming: shoulders out of the water.
const SWIM_Y: float = TownLayout.WATER_Y - 0.95
const CLIMB_S: float = 0.35

var knocked: bool = false
var flopped: bool = false
## Nobody moves before the day starts and during payday.
var frozen: bool = false
var rooted: bool = false
var uprooting: bool = false
var speed_scale: float = 1.0
## Non-zero while lunging or being shoved.
var lunge: Vector3 = Vector3.ZERO
var lunge_left_s: float = 0.0
var ride: Dictionary = {}
var ride_time: float = 0.0
## Out of the water: {from, to, time}.
var climb: Dictionary = {}
var layout: TownLayout = null

var _pressing_s: float = 0.0


## Rides, climbs, lunges and tumbles replace normal movement. Returns true if one did.
func apply_override(player: Player, delta: float) -> bool:
	if not ride.is_empty():
		ride_time += delta
		player.global_position = MatchSim.ride_point(ride, ride_time)
		player.velocity = Vector3.ZERO
		player.state = Player.State.RIDING
		player.input.jump_pressed = false
		if ride_time >= float(ride["end"]):
			ride = {}
			player.state = Player.State.IDLE
		return true
	if not climb.is_empty():
		_tick_climb(player, delta)
		return true
	if knocked or frozen or (flopped and lunge_left_s <= 0.0):
		player.input.jump_pressed = false
		var slide: Vector3 = player.velocity.move_toward(Vector3.ZERO, 22.0 * delta)
		player.velocity = Vector3(slide.x, player.velocity.y - Rules.f(&"move.gravity_mps2") * delta, slide.z)
		if layout != null and layout.in_water(player.global_position) and player.global_position.y < SWIM_Y:
			player.velocity.y = 1.0
		player.move_and_slide()
		player.state = Player.State.KNOCKED_DOWN if knocked else (Player.State.FLOP if flopped else Player.State.IDLE)
		return true
	if lunge_left_s > 0.0:
		lunge_left_s -= delta
		player.velocity = Vector3(lunge.x, 0.0, lunge.z)
		player.move_and_slide()
		player.state = Player.State.LUNGE
		if lunge_left_s <= 0.0:
			player.velocity = lunge.normalized() * Rules.f(&"move.run_mps") * 0.6
		return true
	return false


## Slow swimming in the moat; pushing against either bank for a moment climbs out.
func swim(player: Player, delta: float) -> bool:
	var at: Vector3 = player.global_position
	if layout == null or not layout.in_water(at) or at.y > TownLayout.WATER_Y + 0.35:
		_pressing_s = 0.0
		return false
	player.state = Player.State.SWIMMING
	player.input.jump_pressed = false
	var direction: Vector3 = player.input.direction()
	var rise: float = clampf((SWIM_Y - at.y) * 6.0, -6.0, 2.5)
	var flat: Vector3 = direction * Rules.f(&"water.swim_mps")
	player.velocity = Vector3(flat.x, rise, flat.z)
	player.move_and_slide()
	var out: Vector3 = TownLayout.flat(at).normalized()
	var radius: float = TownLayout.flat(at).length()
	var to: float = 0.0
	if radius < TownLayout.SQUARE_R + 0.8 and direction.dot(-out) > 0.4:
		to = TownLayout.SQUARE_R - 0.9
	elif radius > TownLayout.MOAT_R - 0.8 and direction.dot(out) > 0.4:
		to = TownLayout.MOAT_R + 0.9
	_pressing_s = _pressing_s + delta if to > 0.0 else 0.0
	if _pressing_s >= Rules.f(&"water.climb_hold_s"):
		_pressing_s = 0.0
		climb = {"from": at, "to": out * to + Vector3.UP * 0.05, "time": 0.0}
	return true


## Up first, then over the edge, so the body never passes through the bank.
func _tick_climb(player: Player, delta: float) -> void:
	climb["time"] = float(climb["time"]) + delta
	var part: float = clampf(float(climb["time"]) / CLIMB_S, 0.0, 1.0)
	var from: Vector3 = climb["from"]
	var to: Vector3 = climb["to"]
	var at: Vector3 = from.lerp(to, clampf((part - 0.6) / 0.4, 0.0, 1.0))
	at.y = lerpf(from.y, to.y, clampf(part / 0.6, 0.0, 1.0))
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.input.jump_pressed = false
	player.state = Player.State.CLIMBING
	if part >= 1.0:
		climb = {}
