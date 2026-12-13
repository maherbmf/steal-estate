# Idle motion for a loose item: spin, bob, swaying, spinning rotors and a blinking light, all on
# child nodes so the item's own position stays exactly where the game puts it. Cosmetic only.
extends Node3D

var spin: float = 0.0
var bob: float = 0.0
var bob_rate: float = 2.4
var sway: float = 0.0
## Nodes that turn fast round their own y axis (drone rotors).
var rotors: Array[Node3D] = []
## Nodes that pulse in size (beacon rings, warning lights).
var pulses: Array[Node3D] = []
## Seconds left of a parachute descent, and the height it started from.
var fall_s: float = 0.0
var fall_m: float = 0.0
## Grows in from small over a moment.
var appear: bool = true

var body: Node3D = Node3D.new()

var _age: float = 0.0
var _start: float = 0.0


func _init() -> void:
	add_child(body)
	_start = randf() * TAU
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	_age += delta
	var clock: float = _age + _start
	body.rotation = Vector3(sin(clock * 1.7) * sway, body.rotation.y + spin * delta, cos(clock * 1.3) * sway)
	var height: float = sin(clock * bob_rate) * bob
	if fall_s > 0.0:
		height += fall_m * clampf(1.0 - _age / fall_s, 0.0, 1.0)
	body.position.y = height
	if appear:
		var grown: float = clampf(_age / 0.25, 0.0, 1.0)
		body.scale = Vector3.ONE * (0.6 + 0.4 * sin(grown * PI * 0.5))
	for rotor: Node3D in rotors:
		rotor.rotate_y(delta * 38.0)
	for i: int in pulses.size():
		var beat: float = fposmod(_age * 0.8 + i * 0.5, 1.0)
		pulses[i].scale = Vector3(0.6 + beat * 0.8, 1.0, 0.6 + beat * 0.8)
