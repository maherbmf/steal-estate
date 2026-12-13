# Combo sequence (spec 4.8, mid tier): a run of arrows is shown, then hidden. A light steps round
# the four arrows; press when it is on the next one from memory. It is a dial with four wide
# zones, so timing and latency are checked exactly like the dial. A miss shows the run again.
extends DialLock

## Degrees of the light's turn that belong to each arrow: up, right, down, left.
const SECTOR_DEG: float = 90.0


func begin(seed_value: int, params: Dictionary) -> void:
	var step_s: float = params["step_s"]
	super.begin(seed_value, {"stops": params["stops"], "miss_penalty_s": params["miss_penalty_s"],
			"zone_deg": SECTOR_DEG, "zone_shrink_deg": 0.0, "needle_dps": SECTOR_DEG / step_s,
			"speed_step": 0.0})
	kind = "combo"
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for index: int in stops:
		zones[index] = rng.randi_range(0, 3) * SECTOR_DEG + SECTOR_DEG * 0.5
	# Presses are ignored while the run is first shown.
	stop_start = params["show_s"]
