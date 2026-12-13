# One player as the host sees them: money, hand, timers. Host-owned; clients get copies.
class_name SimPlayer
extends RefCounted

var id: int = 0
var name: String = ""
var token: String = ""
var character: String = "oinkers"
var pocket: String = "crowbar"
var vault_index: int = 0
## Cosmetic choices from the roster, passed on to every client untouched.
var look: Dictionary = {}

var pos: Vector3 = Vector3.ZERO
var yaw: float = 0.0
## Recent [time, position] pairs, for lag-compensated tackles.
var history: Array = []

var carried: float = 0.0
var vault: float = 0.0
## Each {uid, id, value, street}.
var hand: Array[Dictionary] = []

var health: float = 100.0
var ammo: int = 0
var reload_until: float = 0.0
var fire_ready_at: float = 0.0
## Non-zero while dead; respawn at that time.
var dead_until: float = 0.0
## Spawn protection; firing ends it.
var protected_until: float = 0.0
var hurt_at: float = -100.0
## A blast is pushing them, so faster movement is believable until then.
var shoved_until: float = 0.0

var knocked_until: float = 0.0
var immune_until: float = 0.0
var rooted_until: float = 0.0
var recovery_until: float = 0.0
var tackle_ready_at: float = 0.0
var debt_until: float = 0.0
var marked_until: float = 0.0
var lunge: Dictionary = {}
## Hold-to-interact in progress: {kind, uid, target, own, start, end}.
var action: Dictionary = {}
var lock: LockType = null
## Open safe: {building, start, alert_at, alerted, uid}.
var crack: Dictionary = {}
## Grapple or zip line ride: {kind, from, to, start, end}.
var ride: Dictionary = {}
var grapple_left: int = 0
var rent_hike: bool = false
var swimming: bool = false
## Loophole: no tolls, fees or taxes until then.
var exempt_until: float = 0.0
## Slip Away: nobody can tackle, dart or trap them until then.
var slip_until: float = 0.0
## Stethoscope and Soft Shoes wait for the next safe.
var stops_off: int = 0
var quiet: bool = false
## Who gets their next income payout (Mail Redirect).
var redirect_to: int = 0

var connected: bool = true
var remove_at: float = 0.0
var next_draw_at: float = 0.0
## Cards waiting for the player to pick one of them.
var offer: Array[Dictionary] = []
var toll_ready: Dictionary = {}
var booth_next: Dictionary = {}
var inside: Dictionary = {}
var stats: Dictionary = {"claims": 0, "heists": 0, "tackles": 0, "banked": 0.0,
		"tolls": 0.0, "cards": 0, "knocked": 0, "kills": 0, "deaths": 0}


func perk() -> Dictionary:
	return CardDB.character(character).get("perk", {})


func perk_value(effect: String, fallback: float) -> float:
	var mine: Dictionary = perk()
	return float(mine["value"]) if mine.get("effect", "") == effect else fallback


func is_down(now: float) -> bool:
	return now < knocked_until


## Free to start something with their hands.
func can_act(now: float) -> bool:
	return connected and not is_down(now) and now >= recovery_until and lunge.is_empty() \
			and lock == null and ride.is_empty() and not swimming


func card(uid: int) -> Dictionary:
	for entry: Dictionary in hand:
		if entry["uid"] == uid:
			return entry
	return {}


func remove_card(uid: int) -> void:
	for index: int in hand.size():
		if hand[index]["uid"] == uid:
			hand.remove_at(index)
			return


func position_at(time: float) -> Vector3:
	var found: Vector3 = pos
	for index: int in range(history.size() - 1, -1, -1):
		found = history[index][1]
		if history[index][0] <= time:
			break
	return found
