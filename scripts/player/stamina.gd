# Sprint stamina, in seconds of sprint left. Pure logic, owned by one player.
class_name Stamina
extends RefCounted

var left_s: float = 0.0
var _since_sprint_s: float = 0.0
var _exhausted: bool = false


func _init(full_s: float) -> void:
	left_s = full_s


## Advances by delta and returns true if the player is sprinting this tick.
func tick(delta: float, wants_sprint: bool, full_s: float, regen_s: float,
		delay_s: float, restart_s: float) -> bool:
	left_s = minf(left_s, full_s)
	if _exhausted and left_s >= restart_s:
		_exhausted = false
	if wants_sprint and not _exhausted and left_s > 0.0:
		_since_sprint_s = 0.0
		left_s = maxf(left_s - delta, 0.0)
		if left_s <= 0.0:
			_exhausted = true
		return true
	_since_sprint_s += delta
	if _since_sprint_s > delay_s:
		left_s = minf(left_s + full_s / maxf(regen_s, 0.01) * delta, full_s)
	return false
