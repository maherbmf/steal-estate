# Playtest instrumentation (task 2.19): what happened in a match, and a short text summary.
class_name MatchLog
extends RefCounted

var counts: Dictionary = {}
var timeline: Array = []
var first_street_s: float = -1.0
var duration_s: float = 0.0
var winner: int = 0
var how: String = ""
var rows: Array = []


func count(kind: String, what: String) -> void:
	if not counts.has(kind):
		counts[kind] = {}
	counts[kind][what] = counts[kind].get(what, 0) + 1


func note(time: float, player: int, what: String) -> void:
	timeline.append({"t": snappedf(time, 0.1), "player": player, "what": what})


func street_completed(time: float, player: int, street: String) -> void:
	if first_street_s < 0.0:
		first_street_s = time
	note(time, player, "completed " + street)


func finish(time: float, winning_player: int, reason: String, standings: Array) -> void:
	duration_s = time
	winner = winning_player
	how = reason
	rows = standings


func total(kind: String) -> int:
	var sum: int = 0
	for value: Variant in counts.get(kind, {}).values():
		sum += int(value)
	return sum


func summary() -> String:
	var lines: PackedStringArray = []
	lines.append("Match: %d players, %d s, ended by %s" % [rows.size(), roundi(duration_s), how])
	lines.append("First street completed: %s" % ("never" if first_street_s < 0.0
			else "%d s" % roundi(first_street_s)))
	lines.append("Steals: %d tried, %d banked" % [counts.get("steals", {}).get("attempted", 0),
			counts.get("steals", {}).get("succeeded", 0)])
	lines.append("Tackles: %d hit, %d missed" % [counts.get("tackles", {}).get("hit", 0),
			counts.get("tackles", {}).get("missed", 0)])
	lines.append("Cards: %d drawn, %d played, %d cashed, %d discarded" % [total("drawn"),
			total("played"), total("cashed"), total("discarded")])
	for row: Dictionary in rows:
		lines.append("%s (%s): net %.1fK, %d streets, %d deeds" % [row["name"], row["character"],
				row["net"], row["streets"], row["deeds"]])
	var path: PackedStringArray = []
	for entry: Dictionary in timeline:
		if entry["player"] == winner:
			path.append("%ds %s" % [roundi(entry["t"]), entry["what"]])
	lines.append("Winner's path: " + ", ".join(path))
	return "\n".join(lines)


func to_dict() -> Dictionary:
	return {"counts": counts, "timeline": timeline, "first_street_s": first_street_s,
			"duration_s": duration_s, "winner": winner, "how": how, "rows": rows}
