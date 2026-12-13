# Match phases, Vault Rush, win conditions, sudden death, results and awards.
class_name Flow
extends RefCounted

const SUDDEN_LIMIT_S: float = 120.0


static func tick(sim: MatchSim) -> void:
	if sim.now < sim.phase_ends:
		return
	match sim.phase:
		MatchSim.Phase.WARMUP:
			sim.phase = MatchSim.Phase.MAIN
			sim.phase_ends = sim.now + Rules.f(&"match.main_s")
			sim.next_drop_at = sim.now + Rules.f(&"drop.interval_s")
			sim.emit(&"match_start")
		MatchSim.Phase.MAIN:
			sim.phase = MatchSim.Phase.RUSH
			sim.phase_ends = sim.now + Rules.f(&"match.rush_s")
			for peer: int in sim.players:
				var player: SimPlayer = sim.players[peer]
				player.next_draw_at = minf(player.next_draw_at, sim.now
						+ Rules.f(&"draw.interval_s") * Rules.f(&"draw.rush_interval_factor"))
			sim.emit(&"rush_start")
			Drops.call_drop(sim)
		MatchSim.Phase.RUSH:
			_time_up(sim)
		MatchSim.Phase.SUDDEN:
			_finish(sim, 0, "shared")


static func check_win(sim: MatchSim) -> void:
	if not sim.running():
		return
	for peer: int in sim.players:
		if Ownership.complete_streets(sim, peer).size() >= Rules.i(&"win.streets_to_win"):
			_finish(sim, peer, "streets")
			return


## During sudden death the next deposit by a tied player wins.
static func sudden_deposit(sim: MatchSim, player: SimPlayer) -> void:
	if sim.phase == MatchSim.Phase.SUDDEN and sim.tied.has(player.id):
		_finish(sim, player.id, "sudden_death")


static func remove_player(sim: MatchSim, peer: int) -> void:
	var player: SimPlayer = sim.players[peer]
	for other: int in sim.players:
		if sim.players[other].redirect_to == peer:
			sim.players[other].redirect_to = 0
	var building: String = Heists.carried_by(sim, peer)
	if not building.is_empty():
		Heists.give_back(sim, building)
	for id: String in sim.buildings:
		if sim.buildings[id]["owner"] == peer:
			sim.buildings[id] = {"owner": 0, "alarm": false, "fit": ""}
	if sim.big_job.get("thief", 0) == peer:
		sim.big_job = {}
	Ownership.refresh(sim)
	sim.players.erase(peer)
	sim.tied.erase(peer)
	sim.emit(&"player_left", {"name": player.name})
	if sim.players.size() == 1:
		_finish(sim, sim.players.keys()[0], "alone")
	elif sim.phase == MatchSim.Phase.SUDDEN and sim.tied.size() < 2:
		# No rival left to race: the last tied player wins, or the best of the rest.
		_finish(sim, sim.tied[0] if sim.tied.size() == 1 else standings(sim)[0]["id"], "sudden_death")


## Ranked by net worth, then complete streets, then deeds.
static func standings(sim: MatchSim) -> Array:
	var rows: Array = []
	for peer: int in sim.players:
		var player: SimPlayer = sim.players[peer]
		rows.append({"id": peer, "name": player.name, "character": player.character,
				"net": Economy.net_worth(sim, player),
				"streets": Ownership.complete_streets(sim, peer).size(),
				"deeds": Ownership.owned_by(sim, peer).size(), "stats": player.stats})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["net"] != b["net"]:
			return a["net"] > b["net"]
		if a["streets"] != b["streets"]:
			return a["streets"] > b["streets"]
		return a["deeds"] > b["deeds"])
	return rows


static func _time_up(sim: MatchSim) -> void:
	var rows: Array = standings(sim)
	sim.tied = []
	for row: Dictionary in rows:
		if row["net"] == rows[0]["net"] and row["streets"] == rows[0]["streets"] \
				and row["deeds"] == rows[0]["deeds"]:
			sim.tied.append(row["id"])
	if sim.tied.size() > 1:
		sim.phase = MatchSim.Phase.SUDDEN
		sim.phase_ends = sim.now + SUDDEN_LIMIT_S
		sim.emit(&"sudden_death")
	else:
		_finish(sim, rows[0]["id"], "time")


static func _finish(sim: MatchSim, winner: int, how: String) -> void:
	var rows: Array = standings(sim)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["id"] == winner and b["id"] != winner if winner != 0 and (a["id"] == winner
				or b["id"] == winner) else a["net"] > b["net"])
	_give_awards(rows)
	sim.results = rows
	sim.phase = MatchSim.Phase.OVER
	sim.match_log.finish(sim.now, winner, how, rows)
	sim.emit(&"match_over", {"winner": winner, "how": how, "rows": rows,
			"summary": sim.match_log.summary()})
	Rules.clear_modifier()


## Every player gets at least one positive callout (spec 4.15).
static func _give_awards(rows: Array) -> void:
	var awards: Array = [["heists", "AWARD_SAFECRACKER"], ["tackles", "AWARD_TACKLER"],
			["tolls", "AWARD_LANDLORD"], ["banked", "AWARD_BANKER"], ["claims", "AWARD_DEVELOPER"],
			["cards", "AWARD_HUSTLER"], ["knocked", "AWARD_TOUGH"]]
	for row: Dictionary in rows:
		row["awards"] = []
	for award: Array in awards:
		var best: Dictionary = {}
		for row: Dictionary in rows:
			if float(row["stats"][award[0]]) > 0.0 and (best.is_empty()
					or float(row["stats"][award[0]]) > float(best["stats"][award[0]])):
				best = row
		if not best.is_empty():
			best["awards"].append(award[1])
	for row: Dictionary in rows:
		if row["awards"].is_empty():
			row["awards"].append("AWARD_GOOD_SPORT")
