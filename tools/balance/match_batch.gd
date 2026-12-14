# One row of the balance table: many matches of one size. Used by play_matches.gd.
extends RefCounted


func play(size: int, matches: int) -> String:
	var sums: Dictionary = {}
	var add: Callable = func(key: String, amount: float) -> void: sums[key] = float(sums.get(key, 0.0)) + amount
	for index: int in matches:
		var group: TestPlayers = TestPlayers.create(size, 1000 + index)
		var sim: MatchSim = MatchSim.new()
		sim.start(group.roster(), 5000 + index)
		while sim.phase != MatchSim.Phase.OVER:
			group.think(sim, 1.0 / 30.0)
			sim.step(1.0 / 30.0)
			sim.events.clear()
		var log: MatchLog = sim.log
		var rows: Array = sim.standings()
		add.call("leader", float(log.days[1]["leader"] == log.winner))
		var coins: Dictionary = log.days[1]["coins"]
		var last: int = coins.keys()[0]
		for peer: int in coins:
			if coins[peer] < coins[last]:
				last = peer
		add.call("last", float(last == log.winner))
		add.call("close", float(rows[1]["coins"] >= rows[0]["coins"] * 0.8))
		add.call("coins", rows[0]["coins"])
		add.call("first", log.first_home_s)
		for pair: Array in [["robberies", "started"], ["robberies", "home"], ["robberies", "saved"],
				["robberies", "third"], ["robberies", "given_up"], ["robberies", "golden"], ["tackles", "hit"],
				["tackles", "missed"], ["throws", "hit"], ["throws", "thrown"], ["sets", "made"],
				["tumbles", "carrying"]]:
			add.call(pair[0] + pair[1], log.of(pair[0], pair[1]))
		for card: String in log.counts.get("cards", {}):
			add.call("cards", log.counts["cards"][card])
	var n: float = matches
	var begun: float = maxf(sums["robberiesstarted"] - sums.get("robberiesgiven_up", 0.0), 1.0)
	return "| %d | %d%% | %d%% | %d%% | %.0f | %.1f | %d%% | %d%% | %d%% | %.1f | %.1f | %.0f | %.1f/%.1f | %.1f/%.1f | %.1f | %.1f | %.1f |" % [size,
			100.0 * sums["leader"] / n, 100.0 * sums["last"] / n, 100.0 * sums["close"] / n, sums["coins"] / n,
			sums["robberiesstarted"] / n, 100.0 * sums["robberieshome"] / begun,
			100.0 * sums["robberiessaved"] / begun, 100.0 * sums["robberiesthird"] / begun,
			sums["robberiesgiven_up"] / n, sums["robberiesgolden"] / n, sums["first"] / n, sums["tackleshit"] / n,
			sums["tacklesmissed"] / n, sums["throwshit"] / n, sums["throwsthrown"] / n, sums["setsmade"] / n,
			sums.get("cards", 0.0) / n, sums["tumblescarrying"] / n]
