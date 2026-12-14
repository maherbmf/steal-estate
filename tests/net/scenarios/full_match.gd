# Three short days from start to results, everybody fetching and robbing.
extends "res://tests/net/scenario.gd"


func rules() -> Dictionary:
	return {"match.ready_s": 2, "match.day_s": 24, "match.last_call_s": 6, "match.tower_at_s": 6}


func duration() -> float:
	return 125.0


func tick(time: float) -> void:
	if playing():
		pilot.play(index % 2 == 1 and fmod(time, 24.0) > 12.0)
	else:
		pilot.stop()
	if session.phase() == MatchSim.Phase.OVER and not heard.has("seen_end"):
		heard["seen_end"] = time


func verdict() -> String:
	if session.phase() != MatchSim.Phase.OVER:
		return "the match did not end (phase %d)" % session.phase()
	if int(heard.get("payday", 0)) != 3:
		return "%d paydays" % int(heard.get("payday", 0))
	var results: Array = session.state["match"]["results"]["rows"]
	if results.size() != clients + 1:
		return "%d rows in the results" % results.size()
	for row: Dictionary in results:
		if int(row["coins"]) != int(session.state["players"][row["id"]]["coins"]):
			return "results and coins disagree"
	return "" if int(results[0]["coins"]) > 0 else "nobody earned anything"
