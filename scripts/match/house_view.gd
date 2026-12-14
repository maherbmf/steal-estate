# One house as seen on this machine: where it stands, flies, floats or is carried, and how it
# feels about that. Cosmetic, except for the box the own player bumps into.
class_name HouseView
extends Node3D

const MOODS: Array[String] = ["sleep", "smug", "scream", "dizzy", "happy"]
const LOT_SCALE: float = 1.3
const LOOSE_SCALE: float = 1.15
const HELD_SCALE: float = 1.0
## Where a carried house sits above the feet of each character.
const HEAD_Y: Dictionary = {"oinkers": 1.58, "vaultie": 1.56, "sackett": 1.72, "ching": 1.72}
## The box the player bumps into is on its own layer, so the camera and shots ignore it.
const SOLID_LAYER: int = 1 << 4

var id: int = 0
var view: MatchView
var info: Dictionary = {}
var mood: String = ""
## In a set of three: stands on gold.
var golden: bool = false
var highlighted: bool = false

var _pivot: Node3D = Node3D.new()
var _model: Node3D
var _faces: Dictionary = {}
var _meshes: Array[MeshInstance3D] = []
var _roots: Node3D
var _plate: Node3D
var _rope: MeshInstance3D
var _body: StaticBody3D
var _shape: CollisionShape3D
var _voice: AudioStreamPlayer3D
var _voice_name: String = ""
var _mood_until: float = 0.0
var _forced: String = ""
var _clock: float = 0.0
var _size: float = LOT_SCALE
var _squash: float = 0.0
var _squash_speed: float = 0.0
var _lean: Vector2 = Vector2.ZERO
var _last: Vector3 = Vector3.INF
var _was: String = ""
var _hop: Dictionary = {}
var _faded: float = 0.0


static func head_of(character: String) -> float:
	return HEAD_Y.get(character, 1.6)


static func create(of: MatchView, house_id: int, house: Dictionary) -> HouseView:
	var made: HouseView = HouseView.new()
	made.view = of
	made.id = house_id
	made.info = house
	made._build()
	return made


func height() -> float:
	return (1.12 * float(info["floors"]) + 0.4) * _size


func _build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_clock = randf() * 9.0
	add_child(_pivot)
	_model = ToyModels.make("%s_%d" % [info["kind"], info["floors"]])
	_pivot.add_child(_model)
	for name: String in MOODS:
		_faces[name] = _model.find_child(name, true, false)
	for found: Node in _model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(found as MeshInstance3D)
	_roots = ToyModels.make("roots")
	_pivot.add_child(_roots)
	# A lit brass strip round the lot of every shop in a set.
	_plate = Node3D.new()
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var strip: MeshInstance3D = MeshInstance3D.new()
		var bar: BoxMesh = BoxMesh.new()
		bar.size = Vector3(0.14, 0.12, 4.24) if side.x != 0.0 else Vector3(4.64, 0.12, 0.14)
		bar.material = _gold()
		strip.mesh = bar
		strip.position = Vector3(side.x * 2.25, 0.07, side.y * 2.05)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_plate.add_child(strip)
	_plate.visible = false
	add_child(_plate)
	_body = StaticBody3D.new()
	_body.collision_layer = SOLID_LAYER
	_body.collision_mask = 0
	_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.5, 1.5 * float(info["floors"]), 2.2)
	_shape.shape = box
	_shape.position.y = box.size.y * 0.5
	_body.add_child(_shape)
	add_child(_body)
	_set_mood("sleep")


static func _gold() -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = Color("ffc93a")
	made.metallic = 0.55
	made.roughness = 0.28
	made.emission_enabled = true
	made.emission = Color("8a5a00")
	return made


## Shows a feeling for a while, whatever the house is doing.
func feel(name: String, seconds: float) -> void:
	_forced = name
	_mood_until = Time.get_ticks_msec() / 1000.0 + seconds


func bounce(strength: float) -> void:
	_squash_speed += strength


## A jump from one place to another, for swaps and paydays.
func hop(from: Vector3, seconds: float, tall: float) -> void:
	_hop = {"from": from, "time": 0.0, "seconds": seconds, "tall": tall}


func update(house: Dictionary, delta: float) -> void:
	info = house
	_clock += delta
	var now: float = view.session.time
	var at: String = info["at"]
	var here: Vector3 = info.get("pos", position)
	var turn: float = float(info.get("yaw", 0.0))
	var size: float = LOOSE_SCALE
	var hidden: bool = false
	if at != _was:
		_arrived(at)
		_was = at
	match at:
		Houses.LOT:
			size = LOT_SCALE
			here.y = 0.12
		Houses.HELD:
			size = HELD_SCALE
			var carrier: int = info["by"]
			var feet: Vector3 = view.position_of(carrier)
			hidden = feet == Vector3.INF
			here = feet + Vector3.UP * head_of(view.session.state["players"].get(carrier, {}).get("character", ""))
			# It looks back at whoever is chasing.
			turn = view.facing_of(carrier)
		Houses.FLYING:
			here = Houses.flight_point(info, now)
			turn += now * 7.0
		Houses.WATER:
			here = Houses.water_point(info, now)
			here.y = TownLayout.WATER_Y - 0.55 + sin(_clock * 1.7) * 0.08
			turn = _clock * 0.25
		Houses.FALLING:
			var left: float = float(info["lands"]) - now
			here = Vector3(0, 4.6 * clampf(left / 0.55, 0.0, 1.0) ** 0.5, 0)
			turn = sin(_clock * 1.4) * 0.3
			_show_rope(left > 0.55)
	visible = not hidden
	if hidden:
		return
	if _rope != null and at != Houses.FALLING:
		_rope.queue_free()
		_rope = null
	_size = lerpf(_size, size, 1.0 - exp(-12.0 * delta))
	if not _hop.is_empty():
		_hop["time"] = float(_hop["time"]) + delta
		var part: float = float(_hop["time"]) / float(_hop["seconds"])
		if part >= 1.0:
			_hop = {}
			bounce(4.0)
		else:
			here = (_hop["from"] as Vector3).lerp(here, part)
			here.y += sin(part * PI) * float(_hop["tall"])
	position = here
	_pivot.rotation.y = turn if _last == Vector3.INF else lerp_angle(_pivot.rotation.y, turn, 1.0 - exp(-16.0 * delta))
	_wobble(delta, at)
	_update_mood(at, now)
	_update_fade()
	var standing: bool = at == Houses.LOT or at == Houses.GROUND
	# Never shut the own player inside a house that has just been put down on them.
	_shape.disabled = not standing or TownLayout.flat_distance(view.me_at(), here) < 1.75
	_body.rotation.y = turn
	_roots.visible = at in [Houses.HELD, Houses.FLYING, Houses.FALLING]
	_plate.visible = golden and at == Houses.LOT
	_plate.rotation.y = turn
	_last = here


func _arrived(at: String) -> void:
	if _was.is_empty():
		return
	if at == Houses.LOT:
		bounce(5.0)
		if info["slot"] == view.my_slot():
			feel("happy", 2.6)
	elif at == Houses.GROUND:
		bounce(6.0)
		feel("dizzy", 2.2)
	elif at == Houses.HELD:
		bounce(-5.0)


## Squash when it lands, sway behind the runner, shake while somebody pulls.
func _wobble(delta: float, at: String) -> void:
	_squash_speed += (-190.0 * _squash - 13.0 * _squash_speed) * delta
	_squash = clampf(_squash + _squash_speed * delta, -0.28, 0.32)
	var pull: float = view.pull_on(id)
	var lift: float = 0.0
	var shake: Vector3 = Vector3.ZERO
	if pull > 0.0:
		lift = pull * 0.45
		var hard: float = 0.03 + pull * 0.07
		shake = Vector3(sin(_clock * 47.0), 0, sin(_clock * 39.0 + 1.0)) * hard
	var speed: Vector3 = (position - _last) / maxf(delta, 0.001) if _last != Vector3.INF else Vector3.ZERO
	if at == Houses.HELD:
		var flat: Vector3 = TownLayout.flat(speed).limit_length(9.0)
		var local: Vector3 = Basis(Vector3.UP, -_pivot.rotation.y) * flat
		_lean = _lean.lerp(Vector2(-local.z, local.x) * 0.022, 1.0 - exp(-5.0 * delta))
		var step: float = clampf(flat.length() / 8.0, 0.0, 1.0)
		lift += absf(sin(_clock * 11.0)) * 0.07 * step
		shake.z = 0.0
		_lean.y += sin(_clock * 11.0) * 0.012 * step
	elif at == Houses.WATER:
		_lean = Vector2(sin(_clock * 1.3), sin(_clock * 1.1 + 1.0)) * 0.09
	else:
		_lean = _lean.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	var breath: float = sin(_clock * 1.8) * 0.012 if mood == "sleep" else 0.0
	_pivot.position = shake + Vector3.UP * lift
	_pivot.rotation.x = _lean.x
	_pivot.rotation.z = -_lean.y + (sin(_clock * 33.0) * 0.03 * pull if pull > 0.0 else 0.0)
	_pivot.scale = Vector3(1.0 + _squash * 0.5 - breath * 0.5, 1.0 - _squash + breath, 1.0 + _squash * 0.5 - breath * 0.5) * _size


func _update_mood(at: String, _now: float) -> void:
	var want: String = "sleep"
	if not _forced.is_empty():
		if Time.get_ticks_msec() / 1000.0 < _mood_until:
			want = _forced
		else:
			_forced = ""
	if _forced.is_empty():
		match at:
			Houses.LOT, Houses.GROUND:
				if view.pull_on(id) > 0.0:
					want = "scream"
				elif view.somebody_near(position, 6.5):
					want = "smug" if at == Houses.LOT else "happy"
			Houses.HELD:
				want = "scream" if is_stolen() else "happy"
			Houses.FLYING, Houses.FALLING:
				want = "scream"
			Houses.WATER:
				want = "dizzy"
	_set_mood(want)
	_speak(at)


## Robbed and still on the road. A house stolen with a Deal Breaker keeps its mouth shut.
func is_stolen() -> bool:
	return info["at"] == Houses.HELD and info.has("quiet") and not info["quiet"]


func _set_mood(name: String) -> void:
	if mood == name:
		return
	mood = name
	for other: String in _faces:
		(_faces[other] as Node3D).visible = other == name


func _speak(at: String) -> void:
	var want: String = ""
	if is_stolen():
		want = "house_scream_" + str(info["kind"])
	elif mood == "sleep" and at == Houses.LOT and view.nearest_sleeper == id:
		want = "house_snore"
	if want == _voice_name:
		return
	_voice_name = want
	if _voice == null:
		if want.is_empty():
			return
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = &"SFX"
		add_child(_voice)
	if want.is_empty():
		_voice.stop()
		return
	_voice.max_distance = 14.0 if want == "house_snore" else Rules.f(&"houses.alarm_range_m")
	_voice.unit_size = 3.0 if want == "house_snore" else 11.0
	_voice.volume_db = -12.0 if want == "house_snore" else 0.0
	_voice.stream = Feedback.looped(StringName(want))
	_voice.play()


## See-through when it stands between the camera and the player.
func _update_fade() -> void:
	var eye: Vector3 = view.eye()
	var target: Vector3 = view.me_at() + Vector3.UP * 1.2
	var middle: Vector3 = position + Vector3.UP * height() * 0.5
	var near: Vector3 = Geometry3D.get_closest_point_to_segment(middle, eye, target)
	var blocks: bool = TownLayout.flat_distance(near, middle) < 1.15 * _size and absf(near.y - middle.y) < height() * 0.5 + 0.9 \
			and TownLayout.flat_distance(middle, target) > 0.9 and view.camera != null
	var held_by_me: bool = info["at"] == Houses.HELD and info["by"] == view.session.my_id()
	var want: float = 0.6 if blocks and not held_by_me else 0.0
	_faded = move_toward(_faded, want, 0.12)
	for mesh: MeshInstance3D in _meshes:
		mesh.transparency = _faded
		mesh.material_overlay = view.outline if highlighted else null


func _show_rope(on: bool) -> void:
	if _rope == null:
		_rope = MeshInstance3D.new()
		var line: CylinderMesh = CylinderMesh.new()
		line.top_radius = 0.06
		line.bottom_radius = 0.06
		line.height = 5.0
		_rope.mesh = line
		_rope.position.y = height() + 3.4
		add_child(_rope)
	_rope.visible = on
