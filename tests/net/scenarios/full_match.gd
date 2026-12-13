# A short whole match: player 1 claims buildings and banks cash; the clock ends it and every
# machine shows the same results.
extends "res://tests/net/scenario.gd"

var _results: Dictionary = {}
var _set_up: bool = false
var _rush: bool = false
var _claims: int = 0
var _asked: float = -10.0
var _target: String = ""


func rules() -> Dictionary:
	return {"match.warmup_s": 2.0, "match.main_s": 45.0, "match.rush_s": 25.0,
			"drop.interval_s": 12.0, "drop.rush_interval_s": 10.0}


func duration() -> float:
	return 90.0


func tick(time: float) -> void:
	if not _set_up:
		_set_up = true
		session.game_event.connect(func(type: String, data: Dictionary) -> void:
			if type == "rush_start":
				_rush = true
			elif type == "match_over":
				_results = data
			elif type == "claim_done" and data.get("player", 0) == session.my_id():
				_claims += 1)
	if time < 2.5 or session.phase() == MatchSim.Phase.OVER:
		pilot.stop()
		return
	var owners: Dictionary = session.state["board"]["owners"]
	if _target.is_empty() or owners[_target] != 0:
		_target = ""
		for card: Dictionary in session.mine.get("hand", []):
			for number: int in 3:
				var building: String = "%s:%d" % [card.get("street", ""), number]
				if card["id"] == "deed" and owners.get(building, -1) == 0 and _target.is_empty():
					_target = building
	if not _target.is_empty() and session.me()["action"].is_empty():
		if pilot.walk(view.layout.buildings[_target]["door"], 1.5) and time - _asked > 2.5:
			_asked = time
			for card: Dictionary in session.mine.get("hand", []):
				if card["id"] == "deed" and card["street"] == view.layout.buildings[_target]["street"]:
					session.request("use", {"uid": card["uid"], "target": _target})
					break
	elif _target.is_empty():
		pilot.walk(view.own_vault(), 2.0)


func verdict() -> String:
	if _results.is_empty():
		return "no results, phase %d" % session.phase()
	if not _rush:
		return "Vault Rush never started"
	if _results["rows"].size() != clients + 1:
		return "results list %d players" % _results["rows"].size()
	if test.corrections() > 3:
		return "%d movement corrections" % test.corrections()
	Log.info("claims by me: %d; %s" % [_claims, _results["summary"]])
	return ""
