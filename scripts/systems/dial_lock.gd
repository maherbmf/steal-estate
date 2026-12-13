# Timing dial: press while the needle is inside the zone. Each stop is faster and narrower.
class_name DialLock
extends LockType

## "dial", "combo" or "listen": which picture the client draws.
var kind: String = "dial"
var stops: int = 3
var stop: int = 0
var misses: int = 0
var penalty_s: float = 1.5
var zones: Array[float] = []
var widths: Array[float] = []
var speeds: Array[float] = []
## When the needle last started from the top.
var stop_start: float = 0.0


func begin(seed_value: int, params: Dictionary) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	stops = params["stops"]
	penalty_s = params["miss_penalty_s"]
	stop = 0
	misses = 0
	stop_start = 0.0
	zones.clear()
	widths.clear()
	speeds.clear()
	for index: int in stops:
		zones.append(rng.randf_range(90.0, 320.0))
		widths.append(maxf(float(params["zone_deg"]) - index * float(params["zone_shrink_deg"]), 10.0))
		speeds.append(float(params["needle_dps"]) * (1.0 + index * float(params["speed_step"])))


func angle(time: float) -> float:
	return fposmod(speeds[mini(stop, stops - 1)] * maxf(time - stop_start, 0.0), 360.0)


func on_press(time: float) -> String:
	if is_done() or time < stop_start:
		return "ignored"
	if absf(angle_difference(deg_to_rad(angle(time)), deg_to_rad(zones[stop]))) \
			<= deg_to_rad(widths[stop] * 0.5):
		stop += 1
		stop_start = time
		return "done" if is_done() else "hit"
	misses += 1
	stop_start = time + penalty_s
	return "miss"


func is_done() -> bool:
	return stop >= stops


func view() -> Dictionary:
	return {"kind": kind, "stops": stops, "stop": stop, "misses": misses, "zones": zones,
			"widths": widths, "speeds": speeds, "stop_start": stop_start}
