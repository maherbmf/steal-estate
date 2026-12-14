# App flow: menu, playable waiting room, match, results. Creates the sessions and swaps screens.
# Local to each machine; match state itself is host-owned.
extends Node

enum State { BOOT, MENU, LOBBY, MATCH, RESULTS }

signal state_changed(state: State)

const PORT: int = 24555
const Lesson := preload("res://scripts/match/lesson.gd")

var state: State = State.BOOT
var session: ClientSession
var host: HostSession
var view: MatchView
var hud: Hud
var steam_lobby_pending: bool = false

var _screen: Node
var _overlay: Node
## The next offline town opens with the guided lesson.
var _learning: bool = false
var _message: String = ""
var _token: String = ""
## Set by test runs so several processes on one computer can be told apart.
var name_override: String = ""


func _exit_tree() -> void:
	ToyModels.clear()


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
	_show(MainMenu.new())
	_set_state(State.MENU)


func practice() -> void:
	Net.host_offline()
	_open_lobby(true)


## The guided lesson: the waiting room on your own, with a few houses next door to rob.
func learn() -> void:
	Net.host_offline()
	_open_lobby(true)
	_learning = true


## Computer test players asked for on the command line: a testing tool, never in the menus.
static func test_player_count() -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test-players="):
			return arg.get_slice("=", 1).to_int()
	return 0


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


## Everyone back to the waiting room. Host only.
func back_to_town() -> void:
	if host != null:
		host.start_warmup()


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


func _make_sessions(hosting: bool) -> void:
	_end_sessions()
	_learning = false
	session = ClientSession.new()
	add_child(session)
	session.match_started.connect(_on_match_started)
	session.game_event.connect(_on_event)
	session.refused.connect(_on_refused)
	if hosting:
		host = HostSession.new()
		add_child(host)
		if test_player_count() > 0:
			host.test_players = TestPlayers.create(test_player_count())


func _on_refused(reason: String) -> void:
	if reason == "REFUSED_KICKED":
		SteamService.avoid_current_lobby()
	to_menu(reason)


func _end_sessions() -> void:
	# A session on its way out must not answer the next one's messages.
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


## The host opened a town: the waiting room, or a match.
func _on_match_started(count: int, spawn: Vector3) -> void:
	_show(null)
	for node: Node in [view, hud, _overlay]:
		if is_instance_valid(node):
			node.queue_free()
	view = MatchView.new()
	add_child(view)
	view.setup(session, count, spawn, session.watching)
	hud = Hud.new()
	hud.view = view
	hud.session = session
	add_child(hud)
	if session.warmup:
		if _learning:
			var lesson: Lesson = Lesson.new()
			lesson.name = "Lesson"
			lesson.view = view
			lesson.host = host
			view.add_child(lesson)
			_make_overlay()
			_set_state(State.MATCH)
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		var room: LobbyScreen = LobbyScreen.new()
		room.session = session
		room.view = view
		_overlay = room
		add_child(room)
		_set_state(State.LOBBY)
		return
	_make_overlay()
	_set_state(State.MATCH)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _make_overlay() -> void:
	var overlay: MatchOverlay = MatchOverlay.new()
	overlay.view = view
	_overlay = overlay
	add_child(overlay)


func _on_event(type: String, data: Dictionary) -> void:
	if view == null:
		return
	if type != "toast":
		Feedback.event(type, data, session.my_id())
	if type == "match_over":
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
