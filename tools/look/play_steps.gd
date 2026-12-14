# The steps of play.gd. Drives the local player through the same requests as a person.
extends Node

const OUT: String = "res://build/look/play_%s.png"

signal finished

var _only: PackedStringArray = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/look")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.get_slice("=", 1).split(",")
	_play.call_deferred()


func _wants(part: String) -> bool:
	return _only.is_empty() or _only.has(part)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT % label)
	print("SHOT %s fps=%d draws=%d" % [label, Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _play() -> void:
	seed(7)
	await _wait(2.5)
	if _wants("menu"):
		await _shot("menu")
		var front: Node = get_tree().root.find_children("*", "MainMenu", true, false).pop_back()
		if front != null:
			front.call("_show_lan", true)
			await _wait(0.4)
			await _shot("menu_lan")
			front.call("_show_lan", false)
		for path: String in ["help", "settings", "profile", "collection"]:
			var screen: Node = (load("res://scripts/ui/%s_screen.gd" % path) as GDScript).new()
			add_child(screen)
			await _wait(0.7)
			await _shot(path)
			if path == "settings":
				for tab: int in range(1, 4):
					if screen.has_method("_show_page"):
						screen.call("_show_page", tab)
						await _wait(0.3)
						await _shot("settings_%d" % tab)
			if path == "help":
				screen.call("_turn")
				await _wait(0.5)
				await _shot("help_cards")
			screen.queue_free()
	if _wants("lesson"):
		Game.learn()
		await _wait(2.5)
		await _shot("lesson_take")
		await _grab(_some([Houses.GROUND], -1))
		await _wait(1.6)
		await _shot("lesson_home")
		await _lesson()
	if _wants("lobby"):
		Game.practice()
		await _wait(2.5)
		await _shot("lobby")
	if _wants("crew"):
		await _crew()
	if _wants("match"):
		await _match()
	if _wants("cards"):
		await _every_card()
	if _wants("panels"):
		await _panels()
	print("PLAY DONE")
	finished.emit()
	await _wait(0.3)
	get_tree().quit()


## The four characters carrying one, two and three floors, seen from the side and the front.
func _crew() -> void:
	Game.practice()
	await _wait(1.5)
	var view: MatchView = Game.view
	Game._overlay.queue_free()
	Game.hud.visible = false
	var ids: Array = ["oinkers", "vaultie", "sackett", "ching"]
	var made: Array[Avatar] = []
	for index: int in 8:
		var avatar: Avatar = Avatar.new(ids[index % 4], Tokens.PLAYER_COLORS[index % 6])
		view.add_child(avatar)
		avatar.position = Vector3(-10.5 + index * 3.0, 0, 24)
		avatar.body.rotation.y = PI if index < 4 else PI * 0.5
		made.append(avatar)
		var house: Node3D = ToyModels.make("%s_%d" % [Houses.KINDS[index % 4], 1 + index % 3])
		view.add_child(house)
		house.position = avatar.position + Vector3.UP * HouseView.head_of(avatar.character)
		house.rotation.y = avatar.body.rotation.y
		avatar.set_meta(&"floors", 1 + index % 3)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 50.0
	view.add_child(eye)
	for frame: int in 60:
		for avatar: Avatar in made:
			avatar.pose(avatar.get_meta(&"floors"), false, false, false, 0.016)
		await get_tree().process_frame
	for side: int in 2:
		eye.look_at_from_position(Vector3(-6.0 + side * 12.0, 2.2, 34.5), Vector3(-6.0 + side * 12.0, 2.4, 24))
		eye.current = true
		await _wait(0.2)
		await _shot("crew_%d" % side)


func _match() -> void:
	Game.practice()
	await _wait(1.0)
	Game.start_match()
	await _wait(1.6)
	await _shot("ready")
	while Game.session.phase() != MatchSim.Phase.DAY:
		await _wait(0.1)
	await _wait(0.4)
	await _shot("day")
	await _grab(_some([Houses.GROUND], -1))
	await _wait(0.5)
	await _shot("carry")
	var sim: MatchSim = Game.host.sim
	var me: SimPlayer = sim.players[Game.session.my_id()]
	Game.session.request("throw", {"dir": Game.view.aim_flat()})
	await _wait(0.3)
	await _shot("throw")
	# Give our street something to look at.
	for lot: int in 4:
		var id: int = Houses.add(sim, "donut" if lot < 3 else "cactus", 1 + lot % 2, Vector3.ZERO)
		Houses.hold(sim, me, id)
		Houses.settle(sim, me, lot)
	await _wait(20.0)
	var target: int = _some([Houses.LOT], me.slot)
	if target != 0:
		await _go_to(target)
		await _wait(0.5)
		await _shot("focus")
		_press(&"interact", true)
		await _wait(1.0)
		await _shot("uproot")
		var gold: Array = Game.session.mine.get("gold", [])
		if gold.size() == 2:
			while float(Game.view.actions.own_action().get("held", 99.0)) < (gold[0] + gold[1]) * 0.5:
				await get_tree().process_frame
		_press(&"interact", false)
		await _wait(0.45)
		await _shot("stolen")
		await _wait(1.2)
		await _shot("running")
	me.card = "hook"
	sim.phase_ends = sim.now + 12.0
	await _wait(3.0)
	await _shot("last_call")
	while Game.session.phase() != MatchSim.Phase.PAYDAY:
		await _wait(0.1)
	await _wait(0.5)
	await _shot("payday_a")
	await _wait(1.7)
	await _shot("payday_b")
	while not Game.view.show.at_ranking():
		await _wait(0.1)
	await _wait(0.4)
	await _shot("payday_rank")
	while Game.session.phase() != MatchSim.Phase.DAY:
		await _wait(0.1)
	await _wait(1.0)
	await _shot("day2")
	sim.day = sim.days
	sim.phase_ends = sim.now + 0.5
	while Game.session.phase() != MatchSim.Phase.OVER:
		await _wait(0.1)
	await _wait(1.5)
	await _shot("results")


## The other lesson steps, each skipped after its picture.
func _lesson() -> void:
	var lesson: Node = Game.view.get_node_or_null("Lesson")
	for step: int in range(2, 8):
		if lesson == null or not is_instance_valid(lesson):
			return
		lesson.call("_open", step)
		await _wait(1.2)
		await _shot("lesson_%d" % (step + 1))


## Every card used once on a rival's street.
func _every_card() -> void:
	Game.practice()
	await _wait(1.0)
	Game.start_match()
	while Game.session.phase() != MatchSim.Phase.DAY:
		await _wait(0.1)
	Game.host.test_players = null
	var sim: MatchSim = Game.host.sim
	var me: SimPlayer = sim.players[Game.session.my_id()]
	var rival: SimPlayer = sim.on_slot(1)
	for lot: int in 3:
		var id: int = Houses.add(sim, Houses.KINDS[lot], 1 + lot, Vector3.ZERO)
		Houses.hold(sim, rival, id)
		Houses.settle(sim, rival, lot)
	var home: Dictionary = {"fake_house": true, "shutters": true, "glue": true}
	for card: String in Cards.ids():
		var slot: int = 0 if home.has(card) else 1
		var at: Vector3 = Game.view.layout.on_street(slot, Game.view.layout.gate_r + 1.0, 0.0)
		sim.shutters.clear()
		if me.carrying != 0:
			Houses.drop(sim, me)
		me.pos = at
		Game.view.player.teleport(at + Vector3.UP * 0.1)
		Game.view.camera.yaw = atan2(-at.x, -at.z)
		Game.view.camera.pitch = -0.2
		if card == "hook":
			var ahead: Vector3 = Game.view.layout.on_street(slot, Game.view.layout.gate_r + 9.0, 0.0)
			rival.pos = ahead
			Houses.hold(sim, rival, Houses.add(sim, "fish", 1, ahead))
		if card == "deal_breaker":
			await _go_to(_some([Houses.LOT], me.slot))
		me.card = card
		await _wait(0.5)
		_press(&"card", true)
		_press(&"card", false)
		await _wait(0.25)
		await _shot("card_%s" % card)
		await _wait(0.5)
		await _shot("card_%s_b" % card)


## The small panels that are easy to forget: pause, pings, voice, LAN page, key list.
func _panels() -> void:
	_press(&"ping", true)
	await _wait(0.4)
	await _shot("panel_ping")
	_press(&"ping", false)
	await _wait(0.4)
	await _shot("panel_marker")
	_press(&"pause", true)
	_press(&"pause", false)
	await _wait(0.5)
	await _shot("panel_pause")
	for path: String in ["res://scripts/ui/rebind_screen.gd"]:
		var screen: Node = (load(path) as GDScript).new()
		add_child(screen)
		await _wait(0.5)
		await _shot("panel_keys")
		screen.queue_free()


func _some(where: Array, not_slot: int) -> int:
	var houses: Dictionary = Game.session.state["houses"]
	for id: int in houses:
		if houses[id]["at"] in where and houses[id].get("slot", -2) != not_slot:
			return id
	return 0


## Puts the own player in front of a house, facing it.
func _go_to(id: int) -> void:
	var view: MatchView = Game.view
	var house: Dictionary = Game.session.state["houses"][id]
	var at: Vector3 = house["pos"]
	var away: Vector3 = TownLayout.flat(-at).normalized() * 2.5
	if house["at"] == Houses.LOT:
		away = Basis(Vector3.UP, house["yaw"]) * Vector3.FORWARD * 2.6
		if view.layout.is_solid(at + away):
			away = -away
	var spot: Vector3 = at + away
	Game.host.sim.players[Game.session.my_id()].pos = spot
	view.player.teleport(spot + Vector3.UP * 0.1)
	view.camera.yaw = atan2(away.x, away.z)
	view.camera.pitch = -0.2
	await _wait(0.15)


func _grab(id: int) -> void:
	if id == 0:
		return
	await _go_to(id)
	Game.session.request("grab", {"house": id})
	await _wait(0.6)


func _press(action: StringName, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
