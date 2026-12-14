# Runs one peer of a network scenario:
# godot --headless --path . -- --net-test=<scenario> --role=host|client --clients=N --index=i --port=p --lag=name
extends Node

const SCENARIOS: String = "res://tests/net/scenarios/"
const PILOT: String = "res://tests/net/pilot.gd"
const JOIN_WAIT_S: float = 30.0

var scenario: RefCounted
var options: Dictionary = {}
var _time: float = 0.0
var _match_time: float = 0.0
var _started: bool = false
var _corrections: int = 0
var _done: bool = false
var _lost_host: bool = false
var starts: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.trim_prefix("--").split("=")
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	scenario = load(SCENARIOS + options["net-test"] + ".gd").new()
	scenario.test = self
	scenario.options_name = options["net-test"]
	scenario.role = options.get("role", "host")
	scenario.clients = int(options.get("clients", "1"))
	scenario.index = int(options.get("index", "0"))
	for key: String in scenario.rules():
		Rules.set_value(StringName(key), scenario.rules()[key])
	Game.name_override = "T%d" % scenario.index
	Game.state_changed.connect(_on_state)
	Net.server_lost.connect(func() -> void: _lost_host = true)
	_connect_peer.call_deferred()


func _connect_peer() -> void:
	var port: int = int(options.get("port", "24600"))
	if scenario.role == "host":
		var transport: EnetTransport = EnetTransport.new()
		transport.port = port
		if not Net.host_game(transport, 6):
			finish("could not host")
			return
		Game.call("_open_lobby", true)
	else:
		await get_tree().create_timer(0.5 + 0.2 * scenario.index).timeout
		_join(port)
	Game.session.log_hashes = true
	if scenario.role == "client":
		Net.set_lag(options.get("lag", "off"))


func _join(port: int) -> void:
	# Test processes share one settings file, so each gets its own seat token.
	Game.set("_token", "test%d" % scenario.index)
	Game.join_lan("127.0.0.1", port)


## Leaves like a dropped connection, then joins the running match again.
func drop_and_return(seconds: float) -> void:
	_started = false
	var keep: float = _match_time
	Game.to_menu()
	await get_tree().create_timer(seconds).timeout
	_match_time = keep + seconds
	_join(int(options.get("port", "24600")))
	Game.session.log_hashes = true
	Net.set_lag(options.get("lag", "off"))


func _physics_process(delta: float) -> void:
	_time += delta
	if _done:
		return
	if _dropped():
		return
	if not _started:
		if scenario.role == "host" and Game.host != null and Game.host.roster.size() == scenario.clients + 1:
			Game.host.seed_override = int(options.get("seed", "11"))
			Game.start_match()
		if _time > JOIN_WAIT_S:
			finish("match never started")
		return
	_match_time += delta
	if scenario.view != null and is_instance_valid(scenario.view) and not scenario.session.me().is_empty():
		scenario.sim = Game.host.sim if Game.host != null else null
		if scenario.pilot == null:
			scenario.pilot = load(PILOT).new()
			scenario.pilot.setup(scenario.view)
		scenario.tick(_match_time)
	if _match_time >= scenario.duration():
		finish(scenario.verdict())


func _on_state(state: Game.State) -> void:
	if state == Game.State.MENU and _started and scenario.role == "client" \
			and scenario.options_name == "host_leaves":
		# Checked a moment later, once every listener has heard why we left.
		(func() -> void: finish("" if _lost_host else "left the match, but the host did not leave")).call_deferred()
		return
	if state == Game.State.MATCH:
		_started = true
		starts += 1
		scenario.view = Game.view
		scenario.session = Game.session
		scenario.pilot = null
		if not scenario.session.game_event.is_connected(scenario.on_event):
			scenario.session.game_event.connect(scenario.on_event)
		scenario.session.corrected.connect(func(at: Vector3) -> void:
			_corrections += 1
			Log.info("CORRECTED to %s from %s" % [at, scenario.view.player.global_position]))
		scenario.view.controls.set_physics_process(false)


func _dropped() -> bool:
	return has_meta("left") and not _started


func corrections() -> int:
	return _corrections


func match_time() -> float:
	return _match_time


func finish(problem: String) -> void:
	if _done:
		return
	_done = true
	var seconds: float = maxf(_match_time, 1.0)
	var rate: float = Net.bytes_sent / seconds / 1024.0
	Log.info("SUMMARY role=%s seconds=%.0f sent_kbps=%.1f ping_ms=%d corrections=%d" % [
			scenario.role, seconds, rate, roundi(Net.rtt * 1000), _corrections])
	if problem.is_empty() and scenario.role == "host" and scenario.clients > 0 \
			and rate / scenario.clients > 30.0:
		problem = "bandwidth over budget: %.1f KB/s per client" % (rate / scenario.clients)
	print("RESULT ok" if problem.is_empty() else "RESULT fail: " + problem)
	# Everyone stops talking before anyone hangs up, so no message goes to a closed connection.
	if Game.host != null:
		Game.host.set_physics_process(false)
	await get_tree().create_timer(4.0 if scenario.role == "host" else 2.0).timeout
	get_tree().quit(0 if problem.is_empty() else 1)
