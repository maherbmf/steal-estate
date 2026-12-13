# App flow: menu, lobby, match, results. Creates the sessions and swaps screens.
# Local to each machine; match state itself is host-owned.
extends Node

enum State { BOOT, MENU, LOBBY, MATCH, RESULTS, TEST_LEVEL }

signal state_changed(state: State)

const TEST_LEVEL_SCENE: String = "res://scenes/world/test_level.tscn"
const PORT: int = 24555
const TrialHost := preload("res://scripts/trials/trial_host.gd")
const TrialView := preload("res://scripts/trials/trial_view.gd")
const TrialHud := preload("res://scripts/trials/trial_hud.gd")

var state: State = State.BOOT
var session: ClientSession
var host: HostSession
var view: MatchView
var hud: Hud
var steam_lobby_pending: bool = false

var _screen: Node
var _overlay: MatchOverlay
var _message: String = ""
## Set for one menu visit: open the course list straight away.
var trials_wanted: bool = false
var _token: String = ""
## Set by test runs so several processes on one computer can be told apart.
var name_override: String = ""


func _ready() -> void:
	get_window().title = tr("GAME_TITLE")
	Net.connected.connect(_say_hello)
	Net.connect_failed.connect(to_menu.bind("MSG_CONNECT_FAILED"))
	Net.server_lost.connect(to_menu.bind("MSG_HOST_LEFT"))
	SteamService.lobby_hosted.connect(_on_steam_hosted)
	SteamService.join_wanted.connect(_on_steam_join)
	SteamService.failed.connect(to_menu)


func player_name() -> String:
	if not name_override.is_empty():
		return name_override
	var saved: String = Settings.get_value("player", "name", "")
	if not saved.is_empty():
		return saved
	return SteamService.persona() if SteamService.is_available() else "Player"


## A private id so a dropped player can come back to their own seat.
func token() -> String:
	if _token.is_empty():
		_token = Settings.get_value("player", "token", "")
		if _token.is_empty():
			_token = "%08x%08x" % [randi(), randi()]
			Settings.set_value("player", "token", _token)
	return _token


## One-off notice for the menu (why we are back here).
func take_message() -> String:
	var text: String = tr(_message) if not _message.is_empty() else ""
	_message = ""
	return text


func to_menu(message: String = "") -> void:
	_end_sessions()
	Net.close()
	SteamService.leave_lobby()
	_message = message
	steam_lobby_pending = false
	get_tree().paused = false
	if state == State.TEST_LEVEL:
		get_tree().unload_current_scene()
	_show(MainMenu.new())
	_set_state(State.MENU)


func practice() -> void:
	Net.host_offline()
	_open_lobby(true)


## A solo time trial: an offline match with one player, set up as a course.
func start_trial(course_id: String) -> void:
	get_tree().paused = false
	Net.host_offline()
	var trial: TrialHost = TrialHost.new()
	trial.course_id = course_id
	_make_sessions(true, trial)
	_say_hello()


## The course is done: the pause menu and mouse capture stand down, as after a match.
func finish_trial() -> void:
	_set_state(State.RESULTS)


func to_trials() -> void:
	trials_wanted = true
	to_menu()


func host_lan() -> void:
	var transport: EnetTransport = EnetTransport.new()
	transport.port = PORT
	if not Net.host_game(transport, Rules.i(&"match.players_max")):
		to_menu("MSG_HOST_FAILED")
		return
	_open_lobby(true)


func join_lan(address: String, port: int = PORT) -> void:
	var transport: EnetTransport = EnetTransport.new()
	transport.port = port
	_make_sessions(false)
	if not Net.join_game(transport, address.strip_edges()):
		to_menu("MSG_CONNECT_FAILED")


func host_steam() -> void:
	steam_lobby_pending = true
	SteamService.create_lobby(Rules.i(&"match.players_max"))


## Public quick match: strangers, through Steam.
func quick_match() -> void:
	steam_lobby_pending = true
	SteamService.quick_match(Rules.i(&"match.players_max"))


func start_match() -> void:
	if host != null:
		host.start_match()


func open_test_level() -> void:
	_end_sessions()
	_show(null)
	_set_state(State.TEST_LEVEL)
	get_tree().change_scene_to_file.call_deferred(TEST_LEVEL_SCENE)


func _on_steam_hosted() -> void:
	if not steam_lobby_pending:
		return
	steam_lobby_pending = false
	if not Net.host_game(SteamTransport.new(), Rules.i(&"match.players_max")):
		to_menu("MSG_HOST_FAILED")
		return
	_open_lobby(true)


func _on_steam_join(host_id: int) -> void:
	_end_sessions()
	_make_sessions(false)
	if not Net.join_game(SteamTransport.new(), str(host_id)):
		to_menu("MSG_CONNECT_FAILED")


func _open_lobby(hosting: bool) -> void:
	_make_sessions(hosting)
	_say_hello()


func _make_sessions(hosting: bool, custom: HostSession = null) -> void:
	_end_sessions()
	session = ClientSession.new()
	add_child(session)
	session.lobby_changed.connect(_on_lobby)
	session.match_started.connect(_on_match_started)
	session.game_event.connect(_on_event)
	session.refused.connect(_on_refused)
	if hosting:
		host = custom if custom != null else HostSession.new()
		add_child(host)
		if custom != null:
			# A trial is the same course every time.
			host.options["modifier"] = "off"
		elif DisplayServer.get_name() != "headless":
			# Last time's lobby picks (not in test runs, which need the defaults).
			var saved: Dictionary = Settings.get_value("lobby", "options", {})
			if not saved.is_empty():
				host.set_options(saved.get("cards", []), saved.get("city", ""), saved.get("modifier", ""))


func _on_refused(reason: String) -> void:
	if reason == "REFUSED_KICKED":
		SteamService.avoid_current_lobby()
	to_menu(reason)


func _end_sessions() -> void:
	# A session on its way out must not answer the next one's messages (a trial retry).
	if is_instance_valid(host) and Net.message.is_connected(host._on_message):
		Net.message.disconnect(host._on_message)
	if is_instance_valid(session) and Net.message.is_connected(session._on_message):
		Net.message.disconnect(session._on_message)
	for node: Node in [session, host, view, hud, _overlay]:
		if is_instance_valid(node):
			node.queue_free()
	session = null
	host = null
	view = null
	hud = null
	_overlay = null


func _say_hello() -> void:
	if session != null:
		session.hello(player_name(), token())


func _on_lobby() -> void:
	# A trial has no lobby: it starts as soon as its one player is in.
	if host is TrialHost:
		if not host.in_match():
			host.start_match()
		return
	if state == State.MENU or state == State.BOOT:
		var lobby: LobbyScreen = LobbyScreen.new()
		lobby.session = session
		_show(lobby)
		_set_state(State.LOBBY)


func _on_match_started(count: int, spawn: Vector3) -> void:
	_show(null)
	for node: Node in [view, hud, _overlay]:
		if is_instance_valid(node):
			node.queue_free()
	var trial: TrialHost = host as TrialHost
	if trial != null:
		var trial_view: TrialView = TrialView.new()
		trial_view.host = trial
		trial_view.run = trial.run
		view = trial_view
		var trial_hud: TrialHud = TrialHud.new()
		trial_hud.host = trial
		trial_hud.run = trial.run
		hud = trial_hud
	else:
		view = MatchView.new()
		hud = Hud.new()
	add_child(view)
	view.setup(session, count, spawn, session.city)
	hud.view = view
	hud.session = session
	add_child(hud)
	_overlay = MatchOverlay.new()
	_overlay.view = view
	add_child(_overlay)
	_set_state(State.MATCH)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_event(type: String, data: Dictionary) -> void:
	if view == null:
		return
	Feedback.event(type, data, session.my_id())
	if type == "rush_start" and view != null:
		view.set_rush(true)
	elif type == "match_over":
		var results: ResultsScreen = ResultsScreen.new()
		results.data = data
		_show(results)
		view.set_input_enabled(false)
		MatchLogFile.save(data)
		_set_state(State.RESULTS)


func _show(screen: Node) -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	_screen = screen
	if screen != null:
		add_child(screen)


func _set_state(new_state: State) -> void:
	state = new_state
	Log.info("Game state: %s" % State.keys()[new_state])
	state_changed.emit(new_state)
