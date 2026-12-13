# LAN and local testing over ENet.
class_name EnetTransport
extends NetTransport

var port: int = 24555


func host(max_players: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	# Spare slots let a disconnected player come back before the old connection times out.
	return peer if peer.create_server(port, max_players + 2) == OK else null


func join(address: String) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	return peer if peer.create_client(address, port) == OK else null
