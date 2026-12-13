# Connection handling and the only message pipe between machines (spec 7). Every message goes
# through send(), so the lag simulator covers everything. The host is always peer 1.
extends Node

signal message(from: int, type: String, data: Dictionary)
signal peer_joined(peer: int)
signal peer_left(peer: int)
signal connected
signal connect_failed
signal server_lost

const PING_EVERY_S: float = 1.0

var lag: LagQueue = LagQueue.new()
var lag_preset: String = "off"
## Round trip to the host in seconds (0 on the host).
var rtt: float = 0.0
var bytes_sent: int = 0
var peers: Array[int] = []
var online: bool = false

var _hosting: bool = true
var _ping_in: float = 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connect_failed)
	multiplayer.server_disconnected.connect(_on_server_lost)


func is_host() -> bool:
	return _hosting


func my_id() -> int:
	return 1 if _hosting else multiplayer.get_unique_id()


## Practice alone: no network at all.
func host_offline() -> void:
	close()


func host_game(transport: NetTransport, max_players: int) -> bool:
	close()
	var peer: MultiplayerPeer = transport.host(max_players)
	if peer == null:
		return false
	multiplayer.multiplayer_peer = peer
	online = true
	Log.info("Hosting")
	return true


func join_game(transport: NetTransport, address: String) -> bool:
	close()
	var peer: MultiplayerPeer = transport.join(address)
	if peer == null:
		return false
	_hosting = false
	online = true
	multiplayer.multiplayer_peer = peer
	Log.info("Joining " + address)
	return true


func close() -> void:
	if online and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	_hosting = true
	peers.clear()
	lag.clear()
	rtt = 0.0


func set_lag(preset: String) -> void:
	var table: Dictionary = Rules.value(&"lag_presets")
	var values: Array = table.get(preset, [0, 0, 0])
	lag_preset = preset if table.has(preset) else "off"
	lag.latency_ms = values[0]
	lag.jitter_ms = values[1]
	lag.loss = values[2]


func send(to: int, type: String, data: Dictionary = {}, reliable: bool = true) -> void:
	if to == my_id():
		_deliver.call_deferred(to, type, data)
		return
	if not online:
		return
	var transmit: Callable = func() -> void:
		if not online or not (to == 1 or peers.has(to)):
			return
		bytes_sent += type.length() + var_to_bytes(data).size()
		if reliable:
			_receive_reliable.rpc_id(to, type, data)
		else:
			_receive_fast.rpc_id(to, type, data)
	if lag.active():
		lag.push(Time.get_ticks_msec(), "out%d" % to, reliable, transmit)
	else:
		transmit.call()


func broadcast(type: String, data: Dictionary = {}, reliable: bool = true) -> void:
	for peer: int in peers:
		send(peer, type, data, reliable)
	send(my_id(), type, data, reliable)


func _process(delta: float) -> void:
	lag.poll(Time.get_ticks_msec())
	if online and not _hosting and rtt >= 0.0:
		_ping_in -= delta
		if _ping_in <= 0.0 and multiplayer.multiplayer_peer.get_connection_status() \
				== MultiplayerPeer.CONNECTION_CONNECTED:
			_ping_in = PING_EVERY_S
			send(1, "ping", {"at": Time.get_ticks_msec()}, false)


# Sent by any peer; the receiver only trusts the host, or (on the host) its own clients.
@rpc("any_peer", "call_remote", "reliable")
func _receive_reliable(type: String, data: Dictionary) -> void:
	_incoming(multiplayer.get_remote_sender_id(), type, data, true)


# Same rule as above; used for movement, which may be lost.
@rpc("any_peer", "call_remote", "unreliable")
func _receive_fast(type: String, data: Dictionary) -> void:
	_incoming(multiplayer.get_remote_sender_id(), type, data, false)


func _incoming(from: int, type: String, data: Dictionary, reliable: bool) -> void:
	if not _hosting and from != 1:
		return
	if lag.active():
		lag.push(Time.get_ticks_msec(), "in%d" % from, reliable, _deliver.bind(from, type, data))
	else:
		_deliver(from, type, data)


func _deliver(from: int, type: String, data: Dictionary) -> void:
	if type == "ping" and _hosting:
		send(from, "pong", data, false)
	elif type == "pong":
		# Only the host answers pings, so a client's "pong" is ignored.
		if not _hosting and data.get("at") is int:
			rtt = (Time.get_ticks_msec() - int(data["at"])) / 1000.0
	else:
		message.emit(from, type, data)


func _on_peer_connected(peer: int) -> void:
	if _hosting or peer == 1:
		if not peers.has(peer) and _hosting:
			peers.append(peer)
		peer_joined.emit(peer)


func _on_peer_disconnected(peer: int) -> void:
	peers.erase(peer)
	peer_left.emit(peer)


func _on_connected() -> void:
	Log.info("Connected")
	connected.emit()


func _on_connect_failed() -> void:
	close()
	connect_failed.emit()


func _on_server_lost() -> void:
	close()
	server_lost.emit()
