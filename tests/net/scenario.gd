# Base class for network scenarios. One instance runs in every process.
extends RefCounted

var test: Node
var options_name: String = ""
var view: MatchView
var session: ClientSession
var pilot: RefCounted
## Host only.
var sim: MatchSim
var role: String = "client"
var clients: int = 1
var index: int = 0


## Rule changes applied on every peer before connecting.
func rules() -> Dictionary:
	return {"match.warmup_s": 2.0}


func duration() -> float:
	return 20.0


## Called every physics tick once the match has started here.
func tick(_time: float) -> void:
	pass


## Return "" for a pass, or what went wrong.
func verdict() -> String:
	return ""


## The peer id of test process n: 0 is the host.
func peer_of(number: int) -> int:
	for peer: int in session.state["players"]:
		if session.state["players"][peer]["name"] == "T%d" % number:
			return peer
	return 0


func give(peer: int, card: String, street: String = "") -> void:
	Deck._give(sim, sim.players[peer], Deck.make(sim, card, street))


func card_uid(card: String) -> int:
	for entry: Dictionary in session.mine.get("hand", []):
		if entry["id"] == card:
			return entry["uid"]
	return 0
