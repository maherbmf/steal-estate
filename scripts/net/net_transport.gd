# Makes a MultiplayerPeer for one kind of connection. Net picks ENet or Steam (spec 6).
class_name NetTransport
extends RefCounted


## Returns null if hosting failed.
func host(_max_players: int) -> MultiplayerPeer:
	return null


## address is an IP for ENet, or the host's Steam id for Steam.
func join(_address: String) -> MultiplayerPeer:
	return null
