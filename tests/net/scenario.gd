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
## Every event this machine heard, by type.
var heard: Dictionary = {}


## Rule changes applied on every peer before connecting.
func rules() -> Dictionary:
	return {"match.ready_s": 2}


func duration() -> float:
	return 20.0


func on_event(type: String, _data: Dictionary) -> void:
	heard[type] = int(heard.get(type, 0)) + 1


## Called every physics tick once the match has started here.
func tick(_time: float) -> void:
	pass


## Return "" for a pass, or what went wrong.
func verdict() -> String:
	return ""


func playing() -> bool:
	return session.phase() == MatchSim.Phase.DAY


## The peer id of test process n: 0 is the host.
func peer_of(number: int) -> int:
	for peer: int in session.state["players"]:
		if session.state["players"][peer]["name"] == "T%d" % number:
			return peer
	return 0


func slot_of(number: int) -> int:
	return session.state["players"][peer_of(number)]["slot"]


## Host only: a house standing on a player's street.
func build(number: int, kind: String, floors: int, lot: int) -> int:
	var player: SimPlayer = sim.players[peer_of(number)]
	var id: int = Houses.add(sim, kind, floors, Vector3.ZERO)
	Houses.hold(sim, player, id)
	Houses.settle(sim, player, lot)
	return id


## Host only: puts a player somewhere, on every machine.
func place(number: int, at: Vector3) -> void:
	var peer: int = peer_of(number)
	sim.players[peer].pos = at
	Net.send(peer, "correct", {"pos": at})
