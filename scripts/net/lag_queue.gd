# Lag simulator (task 1.3): holds messages back to imitate delay, jitter and loss.
# Reliable messages are never lost, only late, and stay in order, as on a real connection.
class_name LagQueue
extends RefCounted

var latency_ms: float = 0.0
var jitter_ms: float = 0.0
var loss: float = 0.0

var _waiting: Array[Dictionary] = []
var _pushed: int = 0
var _last_reliable_ms: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func active() -> bool:
	return latency_ms > 0.0 or jitter_ms > 0.0 or loss > 0.0


## Latency is the round trip; each direction through this queue takes half.
func push(now_ms: float, lane: String, reliable: bool, deliver: Callable) -> void:
	var delay: float = maxf(latency_ms * 0.5 + _rng.randf_range(-jitter_ms, jitter_ms) * 0.5, 0.0)
	if _rng.randf() < loss:
		if not reliable:
			return
		delay += latency_ms + 50.0 # a resend
	var due: float = now_ms + delay
	if reliable:
		due = maxf(due, _last_reliable_ms.get(lane, 0.0))
		_last_reliable_ms[lane] = due
	_pushed += 1
	_waiting.append({"due": due, "order": _pushed, "deliver": deliver})


func poll(now_ms: float) -> void:
	var ready_now: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	for entry: Dictionary in _waiting:
		(ready_now if entry["due"] <= now_ms else later).append(entry)
	_waiting = later
	ready_now.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["due"] < b["due"] if a["due"] != b["due"] else a["order"] < b["order"])
	for entry: Dictionary in ready_now:
		(entry["deliver"] as Callable).call()


func clear() -> void:
	_waiting.clear()
	_last_reliable_ms.clear()
