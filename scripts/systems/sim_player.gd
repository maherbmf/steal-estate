# One player as the host sees them: coins, what they hold, timers. Host-owned; clients get copies.
class_name SimPlayer
extends RefCounted

var id: int = 0
var name: String = ""
var token: String = ""
var character: String = "oinkers"
## Which street is theirs.
var slot: int = 0
## Cosmetic choices from the roster, passed on to every client untouched.
var look: Dictionary = {}

var pos: Vector3 = Vector3.ZERO
var yaw: float = 0.0
## Recent [time, position] pairs, for lag-compensated tackles and shots.
var history: Array = []

var coins: int = 0
## House on their head, or 0.
var carrying: int = 0
## Held "uproot": {house, start, end, gold_from, gold_to}. Empty when their hands are free.
var action: Dictionary = {}
var card: String = ""

## Knocked over until, then safe from being knocked over until.
var down_until: float = 0.0
var immune_until: float = 0.0
## Flat on the floor after a missed tackle.
var flop_until: float = 0.0
var stuck_until: float = 0.0
var skates_until: float = 0.0
var nope_until: float = 0.0
var tackle_ready_at: float = 0.0
var lunge: Dictionary = {}
## Being pulled by a hook: {from, to, start, end}.
var ride: Dictionary = {}
## A blast is pushing them, so faster movement is believable until then.
var shoved_until: float = 0.0

## 0..100; at 100 they fall over.
var wobble: float = 0.0
var hit_at: float = -100.0
var ammo: int = 0
var reload_until: float = 0.0
var fire_ready_at: float = 0.0

var connected: bool = true
var remove_at: float = 0.0
var stats: Dictionary = {"brought": 0, "stolen": 0, "robbed": 0, "saved": 0, "tackles": 0,
		"tumbles": 0, "throws_hit": 0, "gold": 0, "sets": 0, "cards": 0, "rent": 0, "splashes": 0,
		"misses": 0, "best_day": 0, "led": 0}
## Kind of house -> times stolen, and peer id -> times robbed, for the closing line.
var stolen_kinds: Dictionary = {}
var victims: Dictionary = {}


func is_down(now: float) -> bool:
	return now < down_until


## Free to start something with their hands.
func can_act(now: float) -> bool:
	return connected and not is_down(now) and now >= flop_until and lunge.is_empty() and ride.is_empty()


func position_at(time: float) -> Vector3:
	var found: Vector3 = pos
	for index: int in range(history.size() - 1, -1, -1):
		found = history[index][1]
		if history[index][0] <= time:
			break
	return found
