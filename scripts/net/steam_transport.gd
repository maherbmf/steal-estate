# Steam networking through GodotSteam's SteamMultiplayerPeer.
class_name SteamTransport
extends NetTransport


func host(_max_players: int) -> MultiplayerPeer:
	return SteamService.make_host_peer()


func join(address: String) -> MultiplayerPeer:
	return SteamService.make_client_peer(int(address))
