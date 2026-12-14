# One true, kind or funny thing about each player for the end screen. Host only.
class_name ClosingLines
extends RefCounted


## Returns {key, args}: a strings key and what to fill in. The rarest true thing wins.
static func pick(player: SimPlayer, sim: MatchSim, rows: Array, taken: Array = []) -> Dictionary:
	var stats: Dictionary = player.stats
	# Each {score, key, args}.
	var options: Array = []
	for kind: String in player.stolen_kinds:
		if player.stolen_kinds[kind] >= 3:
			options.append([4.0 + player.stolen_kinds[kind], "LINE_KIND",
					[player.stolen_kinds[kind], "KIND_" + kind.to_upper()]])
	for peer: int in player.victims:
		if player.victims[peer] >= 3 and sim.players.has(peer):
			options.append([4.5 + player.victims[peer], "LINE_VICTIM",
					[player.victims[peer], sim.players[peer].name]])
	# stat, at least, base score, score per unit, line
	for rule: Array in [["splashes", 1, 5.0, 1.0, "LINE_SPLASH"], ["throws_hit", 1, 5.5, 1.0, "LINE_THROW"],
			["gold", 2, 3.0, 1.0, "LINE_GOLD"], ["saved", 2, 4.0, 1.0, "LINE_SAVED"],
			["tackles", 3, 2.0, 0.7, "LINE_TACKLES"], ["misses", 4, 1.0, 0.8, "LINE_MISSES"],
			["tumbles", 4, 1.0, 0.6, "LINE_TUMBLES"], ["best_day", 20, 2.0, 0.1, "LINE_RICH"]]:
		var amount: int = stats[rule[0]]
		if amount >= rule[1]:
			options.append([rule[2] + rule[3] * amount, rule[4], [amount]])
	if stats["robbed"] == 0 and sim.players.size() > 2:
		options.append([6.0, "LINE_FORTRESS", []])
	if stats["stolen"] == 0 and stats["brought"] > 2:
		options.append([6.0, "LINE_HONEST", []])
	if rows.size() > 1 and rows[1]["id"] == player.id and rows[0]["coins"] - rows[1]["coins"] in [1, 2, 3]:
		options.append([9.0, "LINE_CLOSE", [rows[0]["coins"] - rows[1]["coins"]]])
	# Two players never get the same line while there is another true one.
	options = options.filter(func(option: Array) -> bool: return not taken.has(option[1]))
	if options.is_empty():
		return {"key": "LINE_BROUGHT", "args": [stats["brought"]]}
	options.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return {"key": options[0][1], "args": options[0][2]}
