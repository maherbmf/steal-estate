# The playable match on this machine: city, own character, other players, loose items.
# It draws what the session says and sends this player's movement.
class_name MatchView
extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const Cosmetics := preload("res://scripts/meta/cosmetics.gd")
const Profile := preload("res://scripts/meta/profile.gd")
const Guides := preload("res://scripts/match/guides.gd")
const OfferPanel := preload("res://scripts/ui/offer_panel.gd")
const Pings := preload("res://scripts/match/pings.gd")
const VoiceChat := preload("res://scripts/voice/voice_chat.gd")
const Gunplay := preload("res://scripts/match/gunplay.gd")

var session: ClientSession
var layout: CityLayout
var player: Player
var camera: CameraRig
var controls: LocalInput
var actions: ActionController
var markers: Markers
var gunplay: Gunplay
var avatars: Dictionary = {}

var _labels: Dictionary = {}
var _scenery: Scenery
var _spawn: Vector3
var _send_in: float = 0.0
var _ride_seen: float = -1.0
var _down: bool = false
## Stops a second lunge while the host's answer to the first is still on its way.
var _lunged_ms: int = -1000000


func setup(client: ClientSession, count: int, spawn: Vector3,
		city_id: String = CityLayout.DEFAULT_CITY) -> void:
	session = client
	layout = CityLayout.create(count, city_id)
	_spawn = spawn
	_scenery = Scenery.new()
	add_child(_scenery)
	player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
	player.limits.layout = layout
	player.teleport(spawn + Vector3.UP * 0.1)
	camera = CameraRig.create(player)
	add_child(camera)
	camera.yaw = atan2(spawn.x, spawn.z) # face the plaza
	controls = LocalInput.new()
	controls.player = player
	controls.camera = camera
	controls.process_physics_priority = -10
	add_child(controls)
	markers = Markers.new()
	markers.session = session
	add_child(markers)
	actions = ActionController.new()
	actions.session = session
	actions.view = self
	add_child(actions)
	gunplay = Gunplay.new()
	gunplay.view = self
	add_child(gunplay)
	var guides: Guides = Guides.new()
	guides.view = self
	add_child(guides)
	var offers: OfferPanel = OfferPanel.new()
	offers.view = self
	add_child(offers)
	var pings: Pings = Pings.new()
	pings.view = self
	add_child(pings)
	var voice: VoiceChat = VoiceChat.new()
	voice.view = self
	add_child(voice)
	session.corrected.connect(player.teleport)
	session.game_event.connect(_show_effect)
	session.rejected.connect(_on_rejected)


func set_input_enabled(on: bool) -> void:
	controls.enabled = on
	camera.look_enabled = on
	actions.enabled = on


func _physics_process(delta: float) -> void:
	var me: Dictionary = session.me()
	if me.is_empty():
		return
	if _labels.is_empty():
		_build_city()
	_apply_limits(me)
	_send_in -= delta
	if _send_in <= 0.0 and player.limits.ride.is_empty():
		_send_in = 1.0 / Rules.f(&"net.send_hz")
		session.send_move(player.global_position, camera.yaw)


func _process(_delta: float) -> void:
	if _labels.is_empty() or session.me().is_empty():
		return
	_update_avatars()
	_update_labels()
	markers.update(player.global_position)


## Where a player is as seen here, or INF when not known.
func position_of(peer: int) -> Vector3:
	if peer == session.my_id():
		return player.global_position
	return (avatars[peer] as Node3D).position if avatars.has(peer) else Vector3.INF


func own_vault() -> Vector3:
	return layout.vaults[session.me().get("vault_at", 0)]


func color_of(peer: int) -> Color:
	return Tokens.PLAYER_COLORS[_slot(peer)]


func player_label(peer: int) -> String:
	var info: Dictionary = session.state["players"].get(peer, {})
	return "%s %s" % [Tokens.PLAYER_SYMBOLS[_slot(peer)], info.get("name", "?")]


func building_label(id: String) -> String:
	var street: String = layout.streets[layout.buildings[id]["street"]]["name_key"]
	return "%s %d" % [tr(street), int(layout.buildings[id]["index"]) + 1]


func toast(text: String) -> void:
	session.game_event.emit("toast", {"text": text})


func aim_flat() -> Vector3:
	return Basis(Vector3.UP, camera.yaw) * Vector3.FORWARD


## Where the camera points, on the ground and just short of any wall, within reach.
func aim_landing(reach: float) -> Vector3:
	var eye: Camera3D = camera.camera
	var forward: Vector3 = -eye.global_transform.basis.z
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye.global_position,
			eye.global_position + forward * 60.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.get("position", player.global_position + aim_flat() * reach)
	if not hit.is_empty():
		point += (hit["normal"] as Vector3) * 0.8
	var offset: Vector3 = point - player.global_position
	offset.y = 0.0
	offset = offset.limit_length(reach)
	return Vector3(player.global_position.x + offset.x, 0, player.global_position.z + offset.z)


## Lunge at once; the host decides whether it hit (spec 7.3, prediction).
func tackle() -> void:
	var me: Dictionary = session.me()
	if me.is_empty() or session.time < me["ready"] or player.limits.knocked or player.limits.frozen \
			or player.limits.rooted or player.state == Player.State.SWIMMING or session.phase() < 2 \
			or Time.get_ticks_msec() - _lunged_ms < Rules.f(&"tackle.cooldown_s") * 1000.0:
		return
	_lunged_ms = Time.get_ticks_msec()
	var direction: Vector3 = player.input.direction()
	direction = direction.normalized() if direction.length() > 0.1 else aim_flat()
	var seconds: float = Rules.f(&"tackle.lunge_s")
	player.limits.lunge = direction * Rules.f(&"tackle.lunge_m") / seconds
	player.limits.lunge_left_s = seconds
	var age: float = Net.rtt + Rules.f(&"net.interp_ms") / 1000.0 if not Net.is_host() else 0.0
	session.request("tackle", {"dir": direction, "view_age": age})


## A burst of notes, stars or rings where something happened. Cosmetic.
func _show_effect(type: String, data: Dictionary) -> void:
	if type == "toast" or _labels.is_empty():
		return
	var at: Vector3 = Vector3.INF
	var who: int = data.get("player", data.get("from", 0))
	if data.has("pos"):
		at = data["pos"]
	elif layout.buildings.has(data.get("building", "")):
		at = layout.buildings[data["building"]]["door"]
	elif who == session.my_id():
		at = player.global_position
	elif avatars.has(who):
		at = (avatars[who] as Node3D).position
	if at != Vector3.INF:
		Vfx.play(self, type, at, color_of(who) if who != 0 else Tokens.LOOT_GOLD)
		Cosmetics.play_effect(self, type, at, _look_of(who))


func _on_rejected(kind: String, reason: String) -> void:
	if kind == "tackle":
		player.limits.lunge_left_s = 0.0
		_lunged_ms = -1000000
	# A dial press inside the pause after a miss does nothing, so say nothing.
	# A full hand or a double press on the card choice needs no words either.
	if kind != "fire" and not reason in ["ignored", "hand full", "nothing to pick"]:
		toast(reason)


func _slot(peer: int) -> int:
	var ids: Array = session.state.get("players", {}).keys()
	var info: Dictionary = session.state.get("players", {}).get(peer, {})
	return int(info.get("vault_at", maxi(ids.find(peer), 0))) % Tokens.PLAYER_COLORS.size()


func _apply_limits(me: Dictionary) -> void:
	var limits: PlayerLimits = player.limits
	var now: float = session.time
	var down: bool = now < me["down"]
	if down and not _down:
		limits.lunge_left_s = 0.0
		limits.ride = {}
	elif not down and now < me["recover"] and limits.lunge_left_s <= 0.0:
		limits.rooted = true
	_down = down
	limits.knocked = down
	limits.frozen = me["cracking"]
	limits.rooted = now < me["root"]
	var ride: Dictionary = me["ride"]
	if not ride.is_empty() and ride["start"] != _ride_seen:
		_ride_seen = ride["start"]
		limits.ride = ride.duplicate()
		limits.ride["end"] = ride["end"] - ride["start"]
		limits.ride["start"] = 0.0
		limits.ride_time = 0.0
	var character: Dictionary = CardDB.character(me["character"])
	var bonus: bool = character["perk"]["effect"] == "speed_bonus_when_empty" and me["carried"] <= 0.0
	limits.speed_scale = 1.0 + float(character["perk"]["value"]) if bonus else 1.0
	if now < me["recover"]:
		limits.speed_scale *= 0.4
	var slow: float = 1.0
	if me["carried"] >= Rules.f(&"economy.heavy_threshold_k"):
		slow -= Rules.f(&"economy.heavy_sprint_penalty")
	if not str(me["deed"]).is_empty():
		slow -= Rules.f(&"deed_item.sprint_penalty")
	limits.sprint_scale = slow


func _update_avatars() -> void:
	var players: Dictionary = session.state["players"]
	var show_at: float = session.time - Rules.f(&"net.interp_ms") / 1000.0
	for peer: int in players:
		if peer == session.my_id():
			continue
		var info: Dictionary = players[peer]
		if not avatars.has(peer):
			avatars[peer] = Avatar.new(info["character"], color_of(peer))
			add_child(avatars[peer])
			Cosmetics.apply_character(avatars[peer], _look_of(peer))
			avatars[peer].position = layout.vaults[info["vault_at"]]
		var avatar: Avatar = avatars[peer]
		avatar.visible = info["connected"]
		var sample: Array = session.remotes[peer].sample(show_at) if session.remotes.has(peer) else []
		if not sample.is_empty():
			avatar.position = sample[0]
			avatar.body.rotation.y = sample[1]
		if not info["ride"].is_empty():
			avatar.position = Rides.point(info["ride"], session.time)
		avatar.set_down(session.time < info["down"])
		avatar.tag.text = player_label(peer) + (" !" if session.time < info["marked"] else "")
		avatar.dress(info, _deed_color(info["deed"]))
	for peer: int in avatars.keys():
		if not players.has(peer):
			(avatars[peer] as Node).queue_free()
			avatars.erase(peer)


func _deed_color(building: String) -> Color:
	if not layout.buildings.has(building):
		return Tokens.PAPER
	return Color(layout.streets[layout.buildings[building]["street"]]["color"] as String)


func _update_labels() -> void:
	var board: Dictionary = session.state.get("board", {})
	var alarms: Array = session.mine.get("alarms", [])
	for id: String in _labels["buildings"]:
		var owner: int = board.get("owners", {}).get(id, 0)
		var label: Label3D = _labels["buildings"][id]
		var street: String = layout.buildings[id]["street"]
		var value: float = Rules.f(StringName("tiers.%s.deed_k" % layout.streets[street]["tier"]))
		var text: String = "%dK" % int(value)
		var stolen: bool = board.get("deeds", {}).has(id)
		if stolen:
			text = ""
		elif owner != 0:
			text = player_label(owner)
			if board["streets"][street]["owner"] == owner:
				text += " ★"
		label.text = text
		label.modulate = color_of(owner) if owner != 0 else Tokens.PAPER
		_mark(label, "warn" if stolen else ("bell" if owner != 0 and alarms.has(id) else ""))
		var flag: Node3D = _labels["flags"][id]
		flag.visible = owner != 0 and not board.get("deeds", {}).has(id)
		if flag.visible:
			(flag.get_meta("cloth") as StandardMaterial3D).albedo_color = color_of(owner)
			Cosmetics.apply_flag(flag, _look_of(owner))
	var left: int = ceili(maxf(session.state["match"]["ends"] - session.time, 0.0))
	(_labels["clock"] as Label3D).text = "%d:%02d" % [left / 60, left % 60]


## The picture above a building's sign: stolen Deed, or your alarm.
func _mark(label: Label3D, id: String) -> void:
	if label.get_meta("mark", "") == id:
		return
	label.set_meta("mark", id)
	for child: Node in label.get_children():
		child.queue_free()
	if not id.is_empty():
		CityBuilder.icon(label, Vector3(0, 1.4, 0), id, 1.3)


func _build_city() -> void:
	var owners: Dictionary = {}
	for peer: int in session.state["players"]:
		var info: Dictionary = session.state["players"][peer]
		owners[info["vault_at"]] = {"color": color_of(peer), "label": player_label(peer)}
		if peer != session.my_id():
			player.limits.closed_vaults.append(layout.vaults[info["vault_at"]])
	_labels = CityBuilder.build(self, layout, owners)
	var mine: Dictionary = session.me()
	CharacterMesh.build(player.get_node("Visual") as Node3D, mine["character"], color_of(session.my_id()))
	Cosmetics.apply_character(player.get_node("Visual"), Profile.look())
	for peer: int in session.state["players"]:
		var other: Dictionary = session.state["players"][peer]
		Cosmetics.apply_vault(self, layout.vaults[other["vault_at"]], _look_of(peer))


## Cosmetic ids a player chose; the own ones come from the local profile.
func _look_of(peer: int) -> Dictionary:
	if peer == session.my_id():
		return Profile.look()
	return session.state.get("players", {}).get(peer, {}).get("look", {})


## Vault Rush changes the light (spec 4.2).
func set_rush(on: bool) -> void:
	_scenery.set_rush(on)
