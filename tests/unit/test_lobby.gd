# The lobby's host checks, late joiners, kicking, mute and report, and quick match (fake Steam
# only: nothing here ever initialises the real one).
extends SimCase

const Social := preload("res://scripts/net/social.gd")


class FakeSteam extends RefCounted:
	signal lobby_created(result: int, lobby_id: int)
	signal lobby_joined(lobby_id: int, permissions: int, locked: bool, response: int)
	signal join_requested(lobby_id: int, friend_id: int)
	signal lobby_match_list(lobbies: Array)

	var calls: Array = []
	var states: Dictionary = {}

	func run_callbacks() -> void:
		pass

	func addRequestLobbyListStringFilter(key: String, value: String, _how: int) -> void:
		calls.append(["filter", key, value])

	func addRequestLobbyListFilterSlotsAvailable(_slots: int) -> void:
		pass

	func requestLobbyList() -> void:
		calls.append(["list"])

	func getLobbyData(lobby_id: int, _key: String) -> String:
		return states.get(lobby_id, "waiting")

	func setLobbyData(_lobby_id: int, key: String, value: String) -> void:
		calls.append(["data", key, value])

	func joinLobby(lobby_id: int) -> void:
		calls.append(["join", lobby_id])

	func createLobby(type: int, _max: int) -> void:
		calls.append(["create", type])

	func leaveLobby(lobby_id: int) -> void:
		calls.append(["leave", lobby_id])

	func setRichPresence(_key: String, _value: String) -> void:
		pass

	func clearRichPresence() -> void:
		pass

	func activateGameOverlayToUser(_type: String, steam_id: int) -> void:
		calls.append(["profile", steam_id])


func _host(names: Array) -> HostSession:
	var host: HostSession = HostSession.new()
	tree.root.add_child(host)
	for index: int in names.size():
		host._on_message(index + 1, "hello", {"name": names[index], "token": "t" + names[index]})
	return host


func _done(host: HostSession) -> void:
	tree.root.remove_child(host)
	host.free()


func test_look_from_another_machine_is_cut_down() -> void:
	var clean: Dictionary = HostSession.clean_look({"skin": "gold", "n": 2, "bad": [1],
			"long": "x".repeat(200), 5: "key"})
	check(clean == {"skin": "gold", "n": 2}, "only small plain values stay: %s" % clean)
	check(HostSession.clean_look("x").is_empty(), "not a dictionary")
	check(HostSession.clean_look({"a": "x".repeat(5000)}).is_empty(), "too big")


func test_lobby_options_are_checked_and_pocket_follows_the_deck() -> void:
	var host: HostSession = _host(["a"])
	var extra: String = ""
	for id: String in CardDB.pocket_cards(CardDB.optional_ids()):
		if CardDB.optional_ids().has(id):
			extra = id
			break
	host.set_options([extra, extra, "nonsense", "deed"], "nowhere", "maybe")
	check(host.options["cards"] == [extra], "only real optional cards, once")
	check(host.options["city"] == CityLayout.CITIES[0], "unknown city")
	check(host.options["modifier"] == "random", "unknown modifier")
	host._on_message(1, "choose", {"pocket": extra})
	check(host.roster[1]["pocket"] == extra, "optional pocket card in the deck")
	host.set_options([], CityLayout.CITIES[1], "off")
	check(host.roster[1]["pocket"] == "crowbar", "pocket card left the deck")
	check(host.options["city"] == CityLayout.CITIES[1], "city picked")
	_done(host)


func test_late_joiner_watches_until_the_match_ends() -> void:
	var host: HostSession = _host(["a", "b"])
	check(host.start_match(), "started")
	host._on_message(3, "hello", {"name": "c", "token": "tc"})
	check(host.waiting.has(3) and not host.roster.has(3), "waits in the lobby")
	check(not host.sim.players.has(3), "not in the match")
	host._on_message(3, "choose", {"character": "vaultie"})
	check(host.waiting[3]["character"] == "vaultie", "may still pick")
	host._on_message(3, "req", {"kind": "tackle", "args": {"dir": Vector3.FORWARD}})
	host._admit_waiting()
	check(host.roster.has(3) and host.waiting.is_empty(), "seated for the next match")
	_done(host)


func test_kick_has_limits_and_keeps_them_out() -> void:
	var host: HostSession = _host(["a", "b", "c"])
	check(not host.kick(1), "not the host")
	check(host.kick(2), "kicked")
	check(not host.roster.has(2), "gone")
	check(not host.kick(3), "not twice in a row")
	host._on_message(4, "hello", {"name": "b", "token": "tb"})
	check(not host.roster.has(4), "cannot come back")
	host._last_kick_ms = -HostSession.KICK_GAP_MS
	host.kicks_used = HostSession.KICK_MAX
	check(not host.kick(3), "no more kicks")
	_done(host)


func test_kick_in_a_match_gives_up_the_seat() -> void:
	var host: HostSession = _host(["a", "b", "c"])
	host.start_match()
	check(host.kick(2), "kicked")
	check(not host.sim.players[2].connected and host.sim.players[2].token == "", "no way back")
	_done(host)


func test_mute_and_report_stay_on_this_computer() -> void:
	var before: Variant = Settings.get_value("social", "muted", [])
	Social.set_muted("Rude", 0, true)
	check(Social.is_muted("Rude", 0), "muted")
	Social.set_muted("Rude", 0, false)
	check(not Social.is_muted("Rude", 0), "unmuted")
	Settings.set_value("social", "muted", before)
	var path: String = "user://test_reports.log"
	DirAccess.remove_absolute(path)
	check(Social.report("Rude", 7, path), "written")
	check(Social.report("Worse", 0, path), "appended")
	check(FileAccess.get_file_as_string(path).split("\n", false).size() == 2, "two lines")
	DirAccess.remove_absolute(path)


func test_quick_match_tries_lobbies_then_opens_its_own() -> void:
	check(not SteamService.is_available(), "tests never have real Steam")
	if SteamService.is_available():
		return
	var steam: FakeSteam = FakeSteam.new()
	SteamService._attach(steam)
	SteamService.quick_match(6)
	check(steam.calls.has(["list"]), "searched")
	steam.states = {10: "running"}
	steam.lobby_match_list.emit([10, 11])
	check(steam.calls.back() == ["join", 11], "a waiting lobby first")
	steam.lobby_joined.emit(11, 0, false, 2)
	check(steam.calls.back() == ["join", 10], "then the next")
	steam.lobby_joined.emit(10, 0, false, 2)
	check(steam.calls.back() == ["create", SteamService.LOBBY_TYPE_PUBLIC], "then a public one")
	steam.lobby_created.emit(SteamService.RESULT_OK, 99)
	check(steam.calls.has(["data", "game", SteamService.GAME_TAG]), "marked for others to find")
	SteamService.leave_lobby()
	SteamService.quick_match(6)
	SteamService.leave_lobby()
	var count: int = steam.calls.size()
	steam.lobby_match_list.emit([10])
	check(steam.calls.size() == count, "a cancelled search does nothing")
	SteamService.set("_steam", null)
	SteamService.set_process(false)
