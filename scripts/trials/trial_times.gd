# Best times, kept on this computer in user://.
extends RefCounted

static var path: String = "user://trial_times.cfg"


## Seconds, or 0 when the course has never been finished.
static func best(course_id: String) -> float:
	var file: ConfigFile = ConfigFile.new()
	file.load(path)
	return float(file.get_value("best", course_id, 0.0))


## Stars for a time: the course lists the targets for one, two and three.
static func stars(course: Dictionary, seconds: float) -> int:
	var count: int = 0
	for target: Variant in course["stars_s"]:
		count += 1 if seconds > 0.0 and seconds <= float(target) else 0
	return count


static func text(seconds: float) -> String:
	if seconds <= 0.0:
		return "-:--"
	var hundredths: int = roundi(seconds * 100.0)
	return "%d:%02d.%02d" % [hundredths / 6000, (hundredths / 100) % 60, hundredths % 100]


## Keeps the time if it is the best so far. Returns true when it is.
static func submit_time(course_id: String, seconds: float) -> bool:
	# STEAM LEADERBOARDS GO HERE: once there is an app ID, upload `seconds` for `course_id`
	# to that course's leaderboard. Until then only the local best is kept.
	var old: float = best(course_id)
	if seconds <= 0.0 or (old > 0.0 and seconds >= old):
		return false
	var file: ConfigFile = ConfigFile.new()
	file.load(path)
	file.set_value("best", course_id, seconds)
	file.save(path)
	return true
