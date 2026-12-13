# Smooths another player's movement: shows them a little in the past, between two known points.
class_name InterpBuffer
extends RefCounted

var _samples: Array = []


func add(time: float, position: Vector3, yaw: float) -> void:
	if not _samples.is_empty() and time <= _samples[-1][0]:
		return
	_samples.append([time, position, yaw])
	while _samples.size() > 30:
		_samples.remove_at(0)


## Returns [position, yaw] at the given time, or an empty array before any sample.
func sample(time: float) -> Array:
	if _samples.is_empty():
		return []
	for index: int in range(_samples.size() - 1, 0, -1):
		var after: Array = _samples[index]
		var before: Array = _samples[index - 1]
		if time >= before[0]:
			var weight: float = clampf((time - before[0]) / (after[0] - before[0]), 0.0, 1.0)
			return [(before[1] as Vector3).lerp(after[1], weight), lerp_angle(before[2], after[2], weight)]
	return [_samples[0][1], _samples[0][2]]
