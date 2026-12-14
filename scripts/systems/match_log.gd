# What happened in a match, for balance runs and playtests (docs/RULES_V3.md, section 12).
class_name MatchLog
extends RefCounted

var counts: Dictionary = {}
## One entry per payday: {day, leader, coins: {peer: coins}}.
var days: Array = []
var first_home_s: float = -1.0
var duration_s: float = 0.0
var winner: int = 0
var rows: Array = []


func count(kind: String, what: String) -> void:
	if not counts.has(kind):
		counts[kind] = {}
	counts[kind][what] = int(counts[kind].get(what, 0)) + 1


func of(kind: String, what: String) -> int:
	return int(counts.get(kind, {}).get(what, 0))


func first_home(time: float) -> void:
	if first_home_s < 0.0:
		first_home_s = time


func day_over(day: int, leader: int, standings: Array) -> void:
	var coins: Dictionary = {}
	for row: Dictionary in standings:
		coins[row["id"]] = row["coins"]
	days.append({"day": day, "leader": leader, "coins": coins})


func finish(time: float, winning_player: int, standings: Array) -> void:
	duration_s = time
	winner = winning_player
	rows = standings


func summary() -> String:
	var lines: PackedStringArray = []
	lines.append("Match: %d players, %d s, first house home after %.0f s" % [rows.size(), roundi(duration_s),
			first_home_s])
	lines.append("Robberies: %d started, %d home, %d saved, %d taken by a third player" % [
			of("robberies", "started"), of("robberies", "home"), of("robberies", "saved"), of("robberies", "third")])
	lines.append("Tackles: %d hit, %d missed. Throws: %d, %d hit" % [of("tackles", "hit"), of("tackles", "missed"),
			of("throws", "thrown"), of("throws", "hit")])
	for row: Dictionary in rows:
		lines.append("%s (%s): %d coins, %d floors" % [row["name"], row["character"], row["coins"], row["floors"]])
	return "\n".join(lines)


func to_dict() -> Dictionary:
	return {"counts": counts, "days": days, "first_home_s": first_home_s, "duration_s": duration_s,
			"winner": winner, "rows": rows}
