# The only script allowed to touch Steam (GodotSteam). Lobbies, invites and the peers for
# Steam networking. Every call is safe when Steam is absent: the Steam object is looked up by
# name, so this compiles and does nothing without the extension, the client, or a display.
extends Node

signal lobby_hosted
signal join_wanted(host_id: int)
signal failed(message: String)

## Valve's public test app. Change here and in steam_appid.txt when the game has its own ID.
const APP_ID: int = 480
const FAILED_MESSAGE: String = "MSG_STEAM_FAILED"
const LAUNCH_ARG: String = "+connect_lobby"
# Values of Steam's enums (checked against ClassDB, GodotSteam 4.24).
const INIT_OK: int = 0
const LOBBY_TYPE_FRIENDS_ONLY: int = 1
const RESULT_OK: int = 1
const LOBBY_TYPE_PUBLIC: int = 2
const COMPARE_EQUAL: int = 0
## Lobby data that marks our public lobbies (the test app id is shared with other games).
const GAME_TAG: String = "steal_estate"
const ENTER_SUCCESS: int = 1
const VIRTUAL_PORT: int = 0

## The GodotSteam singleton; stays null until start() has initialised Steam.
var _steam: Object
var _lobby_id: int = 0
## Waiting for Steam to answer createLobby.
var _creating: bool = false
## The lobby we asked to enter and have no answer for yet.
var _joining_id: int = 0
## Quick match: waiting for the lobby list, then trying what it found, one by one.
var _searching: bool = false
var _quick: bool = false
var _candidates: Array[int] = []
var _quick_max: int = 0
## The lobby being created or hosted is open to strangers.
var _public: bool = false
## Lobbies that removed us: quick match does not go back.
var _avoid: Dictionary = {}


func _ready() -> void:
	# Steam callbacks must keep arriving while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _process(_delta: float) -> void:
	_steam.call(&"run_callbacks")


func start() -> void:
	# Headless runs (tests, export) must never sign in to anyone's Steam account.
	if _steam != null or DisplayServer.get_name() == "headless":
		return
	if not Engine.has_singleton(&"Steam") or not ClassDB.class_exists(&"SteamMultiplayerPeer"):
		Log.warn("Steam: GodotSteam is not loaded")
		return
	var steam: Object = Engine.get_singleton(&"Steam")
	var result: Dictionary = steam.call(&"steamInitEx", APP_ID, false)
	if int(result.get("status", -1)) != INIT_OK:
		Log.warn("Steam: not available (%s)" % result.get("verbal", "unknown"))
		return
	_attach(steam)
	# Warms up Valve's relay so the first connection is not slow.
	_steam.call(&"initRelayNetworkAccess")
	Log.info("Steam: ready")
	var invited: int = _lobby_from_args(OS.get_cmdline_args())
	if invited > 0:
		# Deferred: the boot scene opens the menu (which leaves any lobby) right after start().
		_join_lobby.call_deferred(invited)


func is_available() -> bool:
	return _steam != null


func persona() -> String:
	if _steam == null:
		return "Player"
	var found: String = _steam.call(&"getPersonaName")
	return found if not found.is_empty() else "Player"


func in_lobby() -> bool:
	return _lobby_id != 0


## Friends-only. Answers with lobby_hosted or failed.
func create_lobby(max_players: int) -> void:
	if _steam == null:
		failed.emit(FAILED_MESSAGE)
		return
	if _creating:
		return
	leave_lobby()
	_create(LOBBY_TYPE_FRIENDS_ONLY, max_players)


## Joins a public lobby with a free seat, or opens a new one. Answers with join_wanted,
## lobby_hosted or failed.
func quick_match(max_players: int) -> void:
	if _steam == null:
		failed.emit(FAILED_MESSAGE)
		return
	if _searching or _quick or _creating:
		return
	leave_lobby()
	_searching = true
	_quick_max = max_players
	_steam.call(&"addRequestLobbyListStringFilter", "game", GAME_TAG, COMPARE_EQUAL)
	_steam.call(&"addRequestLobbyListStringFilter", "version", _version(), COMPARE_EQUAL)
	_steam.call(&"addRequestLobbyListFilterSlotsAvailable", 1)
	_steam.call(&"requestLobbyList")


## Lets quick match prefer lobbies that are not mid-match.
func set_lobby_running(running: bool) -> void:
	if _steam != null and _lobby_id != 0 and _public:
		_steam.call(&"setLobbyData", _lobby_id, "state", "running" if running else "waiting")


func avoid_current_lobby() -> void:
	if _lobby_id != 0:
		_avoid[_lobby_id] = true


## The Steam id behind a network peer; 0 without Steam.
func steam_id_of(peer: int) -> int:
	if _steam == null:
		return 0
	if peer == Net.my_id():
		return int(_steam.call(&"getSteamID"))
	var link: MultiplayerPeer = multiplayer.multiplayer_peer
	if link != null and link.has_method(&"get_steam_id_for_peer_id"):
		return int(link.call(&"get_steam_id_for_peer_id", peer))
	return 0


## Steam's own profile page in the overlay, where Steam's report and block buttons are.
func show_profile(steam_id: int) -> void:
	if _steam != null and steam_id > 0:
		_steam.call(&"activateGameOverlayToUser", "steamid", steam_id)


func _create(type: int, max_players: int) -> void:
	_public = type == LOBBY_TYPE_PUBLIC
	_creating = true
	_steam.call(&"createLobby", type, max_players)


func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


func _on_lobby_list(found: Array) -> void:
	if not _searching:
		return
	_searching = false
	_quick = true
	_candidates.clear()
	var busy: Array[int] = []
	for id: Variant in found:
		if str(_steam.call(&"getLobbyData", id, "state")) == "running":
			busy.append(int(id))
		else:
			_candidates.append(int(id))
	_candidates.append_array(busy)
	_try_next()


func _try_next() -> void:
	while not _candidates.is_empty():
		var id: int = _candidates.pop_front()
		if not _avoid.has(id):
			_joining_id = id
			_steam.call(&"joinLobby", id)
			return
	_quick = false
	_create(LOBBY_TYPE_PUBLIC, _quick_max)


## Also forgets a create or join that Steam has not answered yet.
func leave_lobby() -> void:
	_creating = false
	_joining_id = 0
	_searching = false
	_quick = false
	_candidates.clear()
	if _steam == null or _lobby_id == 0:
		_lobby_id = 0
		return
	_steam.call(&"leaveLobby", _lobby_id)
	_steam.call(&"clearRichPresence")
	_lobby_id = 0


## Opens the overlay's invite list for the current lobby.
func invite() -> void:
	if _steam == null or _lobby_id == 0:
		return
	# Not reported through failed(): that would return to the menu and close the lobby.
	if not _steam.call(&"isOverlayEnabled"):
		Log.warn("Steam: the overlay is off, the invite window may not open")
	_steam.call(&"activateGameOverlayInviteDialog", _lobby_id)


func make_host_peer() -> MultiplayerPeer:
	if _steam == null:
		return null
	var peer: MultiplayerPeer = _new_peer()
	var error: int = peer.call(&"create_host", VIRTUAL_PORT)
	return _checked(peer, error)


func make_client_peer(host_id: int) -> MultiplayerPeer:
	if _steam == null or host_id <= 0:
		return null
	var peer: MultiplayerPeer = _new_peer()
	var error: int = peer.call(&"create_client", host_id, VIRTUAL_PORT)
	return _checked(peer, error)


func _new_peer() -> MultiplayerPeer:
	return ClassDB.instantiate(&"SteamMultiplayerPeer") as MultiplayerPeer


func _checked(peer: MultiplayerPeer, error: int) -> MultiplayerPeer:
	if error != OK:
		Log.warn("Steam: could not make a connection (%s)" % error_string(error))
		return null
	peer.call(&"set_server_relay", true)
	return peer


func _attach(steam: Object) -> void:
	_steam = steam
	_steam.connect(&"lobby_created", _on_lobby_created)
	_steam.connect(&"lobby_joined", _on_lobby_joined)
	# Sent when an invite is accepted, or "Join Game" is picked, while the game is running.
	_steam.connect(&"join_requested", _on_join_requested)
	if _steam.has_signal(&"lobby_match_list"):
		_steam.connect(&"lobby_match_list", _on_lobby_list)
	set_process(true)


## Steam starts the game with "+connect_lobby <id>" when an invite is accepted while it is closed.
func _lobby_from_args(args: PackedStringArray) -> int:
	var at: int = args.find(LAUNCH_ARG)
	if at < 0 or at + 1 >= args.size() or not args[at + 1].is_valid_int():
		return 0
	return args[at + 1].to_int()


func _join_lobby(lobby_id: int) -> void:
	if _steam == null or lobby_id <= 0 or lobby_id == _lobby_id or lobby_id == _joining_id:
		return
	# An invite can arrive mid-match or in another lobby: go to the menu first, as the join
	# flow starts from there.
	if Game.state != Game.State.MENU:
		Game.to_menu()
	leave_lobby()
	_joining_id = lobby_id
	_steam.call(&"joinLobby", lobby_id)


func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	_join_lobby(lobby_id)


func _on_lobby_created(result: int, lobby_id: int) -> void:
	if not _creating:
		# The player gave up while Steam was still working.
		if result == RESULT_OK:
			_steam.call(&"leaveLobby", lobby_id)
		return
	_creating = false
	if result != RESULT_OK:
		Log.warn("Steam: lobby not created (result %d)" % result)
		failed.emit(FAILED_MESSAGE)
		return
	_lobby_id = lobby_id
	_steam.call(&"setRichPresence", "status", tr("LOBBY_TITLE"))
	if _public:
		_steam.call(&"setLobbyData", lobby_id, "game", GAME_TAG)
		_steam.call(&"setLobbyData", lobby_id, "version", _version())
		set_lobby_running(false)
	lobby_hosted.emit()


# Fires for our own new lobby too, not only for lobbies we asked to join.
func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if lobby_id == _lobby_id:
		return
	var owner_id: int = _steam.call(&"getLobbyOwner", lobby_id) if response == ENTER_SUCCESS else 0
	var mine: bool = owner_id != 0 and owner_id == int(_steam.call(&"getSteamID"))
	if lobby_id != _joining_id:
		# A join we gave up on: leave it again. Our own lobby is handled by _on_lobby_created.
		if response == ENTER_SUCCESS and not (mine and _creating):
			_steam.call(&"leaveLobby", lobby_id)
		return
	_joining_id = 0
	if response != ENTER_SUCCESS or owner_id == 0 or mine:
		Log.warn("Steam: could not join the lobby (response %d)" % response)
		if response == ENTER_SUCCESS:
			_steam.call(&"leaveLobby", lobby_id)
		if _quick:
			_try_next()
		else:
			failed.emit(FAILED_MESSAGE)
		return
	_quick = false
	_public = false
	_lobby_id = lobby_id
	join_wanted.emit(owner_id)
