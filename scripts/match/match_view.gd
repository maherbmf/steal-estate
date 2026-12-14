# The playable match on this machine: town, houses, own character and the others. It draws what
# the session says and sends this player's movement. Also used for the playable waiting room.
class_name MatchView
extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const Cosmetics := preload("res://scripts/meta/cosmetics.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const Pings := preload("res://scripts/match/pings.gd")
const VoiceChat := preload("res://scripts/voice/voice_chat.gd")
const Gunplay := preload("res://scripts/match/gunplay.gd")
const Props := preload("res://scripts/match/match_props.gd")
const Show := preload("res://scripts/match/payday_show.gd")

var session: ClientSession
var layout: TownLayout
var town: TownBuilder
var light: Daylight
## Null while only watching.
var player: Player
var camera: CameraRig
var controls: LocalInput
var actions: ActionController
var gunplay: Gunplay
var show: Show
## Peer id -> Avatar, everyone but ourselves.
var avatars: Dictionary = {}
## House id -> HouseView.
var houses: Dictionary = {}
var outline: ShaderMaterial = ShaderMaterial.new()
## The sleeping house close enough to be heard snoring, or 0.
var nearest_sleeper: int = 0
## Where an arrow should point (the lesson), or INF.
var goal: Vector3 = Vector3.INF
## The guided lesson is running.
var lesson: bool = false
## Set while a screen of its own shows somebody's street (results).
var honoured: int = -1

var _rig: Avatar.Rig
var _watch_camera: Camera3D
var _watch_angle: float = 0.0
var _send_in: float = 0.0
var _ride_seen: float = -1.0
var _down: bool = false
var _look: String = ""
## Stops a second dive while the host's answer to the first is still on its way.
var _lunged_ms: int = -1000000
var _gate_names: Dictionary = {}
var _dressed: String = ""
var _pulls: Dictionary = {}
var _positions: Array[Vector3] = []
var _golden: Dictionary = {}


func setup(client: ClientSession, count: int, spawn: Vector3, watching: bool) -> void:
	session = client
	layout = TownLayout.create(count)
	town = TownBuilder.create(layout)
	add_child(town)
	light = Daylight.new()
	add_child(light)
	outline.shader = load("res://assets/shaders/outline.gdshader") as Shader
	for slot: int in layout.count:
		town.set_owner_of(slot, Color("d9d2c4"), "")
	actions = ActionController.new()
	actions.session = session
	actions.view = self
	if watching:
		actions.enabled = false
		_watch_camera = Camera3D.new()
		_watch_camera.fov = 60.0
		_watch_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_watch_camera)
		_watch_camera.current = true
	else:
		_add_player(spawn)
	add_child(actions)
	gunplay = Gunplay.new()
	gunplay.view = self
	add_child(gunplay)
	var props: Props = Props.new()
	props.view = self
	add_child(props)
	show = Show.new()
	show.view = self
	add_child(show)
	if not watching:
		var pings: Pings = Pings.new()
		pings.view = self
		add_child(pings)
		var voice: VoiceChat = VoiceChat.new()
		voice.view = self
		add_child(voice)
	session.game_event.connect(_on_event)
	session.rejected.connect(_on_rejected)


func _add_player(spawn: Vector3) -> void:
	player = PLAYER_SCENE.instantiate() as Player
	player.collision_mask = 1 | HouseView.SOLID_LAYER
	add_child(player)
	player.limits.layout = layout
	player.teleport(spawn + Vector3.UP * 0.1)
	camera = CameraRig.create(player)
	add_child(camera)
	camera.yaw = atan2(spawn.x, spawn.z) # face the Square
	controls = LocalInput.new()
	controls.player = player
	controls.camera = camera
	controls.process_physics_priority = -10
	add_child(controls)
	session.corrected.connect(player.teleport)


func set_input_enabled(on: bool) -> void:
	if player == null:
		return
	controls.enabled = on
	camera.look_enabled = on
	actions.enabled = on


func _physics_process(delta: float) -> void:
	var me: Dictionary = session.me()
	if me.is_empty() or player == null:
		return
	_apply_limits(me)
	_send_in -= delta
	if _send_in <= 0.0 and player.limits.ride.is_empty():
		_send_in = 1.0 / Rules.f(&"net.send_hz")
		session.send_move(player.global_position, camera.yaw)


func _process(delta: float) -> void:
	if session.state.size() < StateBuilder.SECTIONS.size():
		return
	if honoured >= 0:
		_watch_angle += delta
		var sway: float = sin(_watch_angle * 0.22) * 3.5
		_watch_camera.look_at_from_position(layout.on_street(honoured, layout.gate_r - 1.5, sway * 0.5) + Vector3.UP * 4.4,
				layout.on_street(honoured, layout.gate_r + 10.0, 3.6) + Vector3.UP * 1.9)
	elif player == null:
		_orbit(delta)
	_note_positions()
	_update_light()
	_update_gates()
	_update_own_body()
	_update_avatars(delta)
	_update_houses(delta)


# --- what others ask ---

## Where a player is as seen here, or INF when not known.
func position_of(peer: int) -> Vector3:
	if player != null and peer == session.my_id():
		return player.get_global_transform_interpolated().origin
	return (avatars[peer] as Node3D).position if avatars.has(peer) and avatars[peer].visible else Vector3.INF


## The way a player's body faces.
func facing_of(peer: int) -> float:
	if player != null and peer == session.my_id():
		return (player.get_node("Visual") as Node3D).rotation.y
	return (avatars[peer] as Avatar).body.rotation.y if avatars.has(peer) else 0.0


func me_at() -> Vector3:
	return player.global_position if player != null else Vector3(0, -50, 0)


func eye() -> Vector3:
	return camera.camera.global_position if camera != null else Vector3(0, 200, 0)


func my_slot() -> int:
	return int(session.me().get("slot", -1))


func color_of(peer: int) -> Color:
	var info: Dictionary = session.state.get("players", {}).get(peer, {})
	return Tokens.PLAYER_COLORS[int(info.get("slot", 0)) % Tokens.PLAYER_COLORS.size()]


func player_label(peer: int) -> String:
	var info: Dictionary = session.state.get("players", {}).get(peer, {})
	return "%s %s" % [Tokens.PLAYER_SYMBOLS[int(info.get("slot", 0)) % 6], info.get("name", "?")]


func owner_of(slot: int) -> int:
	var players: Dictionary = session.state.get("players", {})
	for peer: int in players:
		if players[peer]["slot"] == slot:
			return peer
	return 0


func toast(text: String) -> void:
	session.game_event.emit("toast", {"text": text})


func aim_flat() -> Vector3:
	return Basis(Vector3.UP, camera.yaw) * Vector3.FORWARD


## How far somebody has pulled a house out of the ground, 0..1.
func pull_on(house: int) -> float:
	return _pulls.get(house, 0.0)


func somebody_near(at: Vector3, metres: float) -> bool:
	for other: Vector3 in _positions:
		if TownLayout.flat_distance(other, at) < metres:
			return true
	return false


## Dive at once; the host decides whether it hit.
func tackle() -> void:
	var me: Dictionary = session.me()
	var limits: PlayerLimits = player.limits
	if me.is_empty() or session.time < me["ready"] or me["carrying"] != 0 or limits.knocked or limits.frozen \
			or limits.rooted or limits.flopped or player.state in [Player.State.SWIMMING, Player.State.CLIMBING] \
			or Time.get_ticks_msec() - _lunged_ms < (Rules.f(&"tackle.cooldown_s") + Rules.f(&"tackle.lunge_s")) * 1000.0:
		return
	_lunged_ms = Time.get_ticks_msec()
	var direction: Vector3 = player.input.direction()
	direction = direction.normalized() if direction.length() > 0.1 else aim_flat()
	var seconds: float = Rules.f(&"tackle.lunge_s")
	limits.lunge = direction * Rules.f(&"tackle.lunge_m") / seconds
	limits.lunge_left_s = seconds
	# The host must see us where we jump from.
	session.send_move(player.global_position, camera.yaw)
	var age: float = Net.rtt + Rules.f(&"net.interp_ms") / 1000.0 if not Net.is_host() else 0.0
	session.request("tackle", {"dir": direction, "view_age": age})


# --- every frame ---

func _note_positions() -> void:
	_positions.clear()
	_pulls.clear()
	var players: Dictionary = session.state["players"]
	for peer: int in players:
		var at: Vector3 = position_of(peer)
		if at != Vector3.INF:
			_positions.append(at)
		var action: Dictionary = players[peer]["action"]
		if not action.is_empty():
			var length: float = maxf(float(action["end"]) - float(action["start"]), 0.05)
			_pulls[action["house"]] = clampf((session.time - float(action["start"])) / length, 0.05, 1.0)
	var mine: Dictionary = actions.own_action()
	if not mine.is_empty():
		_pulls[mine["house"]] = clampf(float(mine["held"]) / float(mine["seconds"]), 0.05, 1.0)


func _update_light() -> void:
	var info: Dictionary = session.state["match"]
	var look: String = "early"
	if int(info["day"]) > 0:
		var left: float = float(info["ends"]) - session.time
		look = Daylight.look_for(info["day"], info["phase"] == MatchSim.Phase.DAY and left < Rules.f(&"match.last_call_s"))
		if info["phase"] == MatchSim.Phase.PAYDAY:
			look = "night"
	if look != _look:
		light.set_look(look, 0.0 if _look.is_empty() else (1.2 if info["phase"] == MatchSim.Phase.PAYDAY else 4.0))
		_look = look
	if info["phase"] == MatchSim.Phase.DAY:
		town.set_clock(1.0 - clampf((float(info["ends"]) - session.time) / Rules.f(&"match.day_s"), 0.0, 1.0))


func _update_gates() -> void:
	for slot: int in layout.count:
		var peer: int = owner_of(slot)
		var text: String = player_label(peer) if peer != 0 else ""
		if _gate_names.get(slot, "-") != text:
			_gate_names[slot] = text
			town.set_owner_of(slot, color_of(peer) if peer != 0 else Color("d9d2c4"), text)


func _update_own_body() -> void:
	var me: Dictionary = session.me()
	if me.is_empty() or player == null:
		return
	var visual: Node3D = player.get_node("Visual") as Node3D
	var key: String = "%s %d %s" % [me["character"], me["slot"], me["look"]]
	if key != _dressed:
		_dressed = key
		CharacterMesh.build(visual, me["character"], color_of(session.my_id()))
		Cosmetics.apply_character(visual, me["look"])
		_rig = Avatar.rig_of(visual)
	var floors: int = _floors_on(me)
	_rig.load_floors = floors
	_rig.pulling = player.limits.uprooting
	camera.carrying = floors


func _floors_on(info: Dictionary) -> int:
	var house: Dictionary = session.state["houses"].get(info["carrying"], {})
	return int(house.get("floors", 0)) if info["carrying"] != 0 else 0


func _update_avatars(delta: float) -> void:
	var players: Dictionary = session.state["players"]
	var show_at: float = session.time - Rules.f(&"net.interp_ms") / 1000.0
	var leader: int = _leader()
	for peer: int in players:
		if player != null and peer == session.my_id():
			continue
		var info: Dictionary = players[peer]
		var key: String = "%s %d %s" % [info["character"], info["slot"], info["look"]]
		if avatars.has(peer) and avatars[peer].get_meta(&"key") != key:
			(avatars[peer] as Node).queue_free()
			avatars.erase(peer)
		if not avatars.has(peer):
			var made: Avatar = Avatar.new(info["character"], color_of(peer))
			made.set_meta(&"key", key)
			add_child(made)
			Cosmetics.apply_character(made, info["look"])
			made.position = layout.start_point(info["slot"])
			avatars[peer] = made
		var avatar: Avatar = avatars[peer]
		avatar.visible = info["connected"]
		var sample: Array = session.remotes[peer].sample(show_at) if session.remotes.has(peer) else []
		if not sample.is_empty():
			var moved: Vector3 = (sample[0] as Vector3) - avatar.position
			avatar.position = sample[0]
			# Bodies face where they run; the sent direction is where the camera looks.
			var flat: Vector3 = TownLayout.flat(moved)
			var face: float = avatar.body.rotation.y
			if session.time < gunplay.facing_until(peer) or flat.length() < 0.01:
				face = sample[1] if session.time < gunplay.facing_until(peer) else face
			else:
				face = atan2(-flat.x, -flat.z)
			avatar.body.rotation.y = lerp_angle(avatar.body.rotation.y, face, 1.0 - exp(-16.0 * delta))
		if not info["ride"].is_empty():
			avatar.position = MatchSim.ride_point(info["ride"], session.time)
		var pulling: bool = not info["action"].is_empty() and info["action"]["rob"]
		if pulling and houses.has(info["action"]["house"]):
			var way: Vector3 = (houses[info["action"]["house"]] as Node3D).position - avatar.position
			avatar.body.rotation.y = atan2(-way.x, -way.z)
		var lying: bool = session.time < info["down"] or session.time < info["flop"] or not info["lunge"].is_empty()
		var floors: int = _floors_on(info)
		avatar.pose(floors, pulling, lying, avatar.position.y < -1.0, delta)
		avatar.set_crown(peer == leader)
		avatar.tag.text = player_label(peer)
		avatar.tag.modulate = color_of(peer).lerp(Color.WHITE, 0.35)
	for peer: int in avatars.keys():
		if not players.has(peer):
			(avatars[peer] as Node).queue_free()
			avatars.erase(peer)


## The richest player wears a crown from day 2, unless it is a tie.
func _leader() -> int:
	if int(session.state["match"]["day"]) < 2:
		return 0
	var order: Array = session.ranking()
	var players: Dictionary = session.state["players"]
	if order.size() < 2 or players[order[0]]["coins"] == players[order[1]]["coins"]:
		return 0
	return order[0]


func _update_houses(delta: float) -> void:
	var all: Dictionary = session.state["houses"]
	nearest_sleeper = 0
	var near: float = 13.0
	_golden.clear()
	for slot: int in layout.count:
		_golden.merge(Houses.in_sets(Houses.on_street(all, slot)))
	var target: int = actions.target_house() if player != null else 0
	for id: int in all:
		if not houses.has(id):
			var made: HouseView = HouseView.create(self, id, all[id])
			add_child(made)
			houses[id] = made
		var house: HouseView = houses[id]
		var distance: float = me_at().distance_to(house.position)
		if all[id]["at"] == Houses.LOT and house.mood == "sleep" and distance < near:
			near = distance
			nearest_sleeper = id
	for id: int in houses.keys():
		var house: HouseView = houses[id]
		if not all.has(id):
			house.queue_free()
			houses.erase(id)
			continue
		house.golden = _golden.has(id)
		house.highlighted = id == target
		house.update(all[id], delta)


func is_golden(id: int) -> bool:
	return _golden.has(id)


## The lesson starts before the first state has arrived, so it asks the host's match.
func my_slot_now(sim: MatchSim) -> int:
	return sim.players[session.my_id()].slot


## Shows one street from its gate until the next town: the winner's, behind the results.
func honour(slot: int) -> void:
	honoured = slot
	_show_winner(slot)
	town.show_gate(slot, false)
	if _watch_camera == null:
		_watch_camera = Camera3D.new()
		_watch_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_watch_camera)
	_watch_camera.fov = 55.0
	_watch_camera.current = true


## The winner stands in their own street with a house over their head.
func _show_winner(slot: int) -> void:
	for peer: int in session.state["players"]:
		var info: Dictionary = session.state["players"][peer]
		if info["slot"] != slot:
			continue
		var winner: Avatar = Avatar.new(info["character"], color_of(peer))
		add_child(winner)
		Cosmetics.apply_character(winner, info["look"])
		winner.tag.visible = false
		winner.position = layout.on_street(slot, layout.gate_r + 5.5, -0.6)
		winner.body.rotation.y = atan2(winner.position.x, winner.position.z)
		var best: Dictionary = {"kind": "donut", "floors": 1}
		for entry: Array in session.street(slot):
			best = entry[1]
		var prize: Node3D = ToyModels.make("%s_%d" % [best["kind"], mini(int(best["floors"]), 2)])
		winner.body.add_child(prize)
		prize.position.y = HouseView.head_of(winner.character)
		prize.rotation.y = PI
		var hops: Tween = winner.create_tween().set_loops()
		hops.tween_method(func(part: float) -> void:
			winner.position.y = absf(sin(part * PI)) * 0.5
			winner.pose(1, false, false, false, 0.016), 0.0, 1.0, 0.5)
		hops.tween_interval(0.12)


## A slow turn over the town for someone waiting for the next match.
func _orbit(delta: float) -> void:
	_watch_angle += delta * 0.06
	var out: Vector3 = Vector3(cos(_watch_angle), 0, sin(_watch_angle))
	_watch_camera.look_at_from_position(out * 46.0 + Vector3.UP * 30.0, out * 8.0)


func _apply_limits(me: Dictionary) -> void:
	var limits: PlayerLimits = player.limits
	var now: float = session.time
	var down: bool = now < me["down"]
	if down and not _down:
		limits.lunge_left_s = 0.0
		limits.ride = {}
		limits.climb = {}
	_down = down
	limits.knocked = down
	limits.flopped = now < me["flop"]
	limits.frozen = not session.phase() in [MatchSim.Phase.WARMUP, MatchSim.Phase.DAY]
	limits.rooted = now < me["stuck"]
	limits.uprooting = not actions.own_action().is_empty()
	var ride: Dictionary = me["ride"]
	if not ride.is_empty() and ride["start"] != _ride_seen:
		_ride_seen = ride["start"]
		limits.ride = ride.duplicate()
		limits.ride["end"] = float(ride["end"]) - float(ride["start"])
		limits.ride["start"] = 0.0
		limits.ride_time = 0.0
	var scale: float = 1.0
	var floors: int = _floors_on(me)
	if floors > 0 and now >= me["skates"]:
		scale = Houses.speed(floors)
	limits.speed_scale = scale
	# The alley arches are too low for a tower.
	player.collision_mask = 1 | HouseView.SOLID_LAYER | (TownBuilder.LOW_ARCH_LAYER if floors >= 3 else 0)


# --- events ---

func _on_event(type: String, data: Dictionary) -> void:
	if type == "toast" or session.state.size() < StateBuilder.SECTIONS.size():
		return
	match type:
		"morning", "match_start":
			if player != null and not session.me().is_empty():
				var spawn: Vector3 = layout.start_point(my_slot())
				player.limits.lunge_left_s = 0.0
				player.teleport(spawn + Vector3.UP * 0.1)
				camera.yaw = atan2(spawn.x, spawn.z)
				camera.pitch = -0.2
		"hopped":
			if houses.has(data["house"]):
				(houses[data["house"]] as HouseView).hop(data["from"], 0.9, 7.0)
		"settled":
			if houses.has(data["house"]):
				(houses[data["house"]] as HouseView).hop((houses[data["house"]] as Node3D).position, 0.28, 1.2)
		"nope_bounce", "shoved":
			pass
	var at: Vector3 = data.get("pos", Vector3.INF)
	var who: int = int(data.get("player", 0))
	if at == Vector3.INF:
		at = position_of(who)
	if at != Vector3.INF:
		Vfx.play(self, type, at, color_of(who) if who != 0 else Tokens.LOOT_GOLD)
		if type in Cosmetics.EFFECT_EVENTS:
			Cosmetics.play_effect(self, type, at, session.state["players"].get(who, {}).get("look", {}))


func _on_rejected(kind: String, reason: String) -> void:
	if kind == "tackle" and player != null:
		player.limits.lunge_left_s = 0.0
		_lunged_ms = -1000000
	elif kind == "grab":
		actions.drop_action()
	if reason.begins_with("TOAST_"):
		toast(reason)
