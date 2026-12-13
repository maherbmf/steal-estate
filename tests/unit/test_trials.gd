# Every time trial course can be finished with the match's own requests; best times are kept.
extends SimCase

const Run := preload("res://scripts/trials/trial_run.gd")
const Times := preload("res://scripts/trials/trial_times.gd")

var trial: Run


func _start(id: String) -> void:
	var course: Dictionary = Run.find(id)
	sim = MatchSim.new()
	sim.start({1: {"name": "Solo", "pocket": "crowbar", "character": "ching"}}, int(course["seed"]))
	trial = Run.new()
	trial.setup(sim, 1, course)


func _wait(seconds: float) -> void:
	for tick: int in ceili(seconds / DT):
		sim.step(DT)
		trial.tick(sim)


func _go(at: Vector3) -> void:
	place(1, at)
	_wait(DT)


func _card(id: String) -> int:
	for card: Dictionary in p(1).hand:
		if card["id"] == id:
			return card["uid"]
	return 0


## Does whatever the current step asks, the way a player would.
func _do_step() -> void:
	var entry: Dictionary = trial.current()
	match str(entry["do"]):
		"claim":
			_go(door(entry["building"]))
			equal(use(1, _card("deed"), {"target": entry["building"]}), "", "claim")
			_wait(Rules.f(&"claim.hold_s") + 0.1)
		"cash":
			_go(Run.point(entry["at"]))
			_go(sim.vault_of(p(1)))
		"dummy":
			_go(Run.point(entry["at"]) + Vector3(0, 0, 3))
			equal(sim.request(1, "tackle", {"dir": Vector3.FORWARD}), "", "tackle")
			_wait(Rules.f(&"tackle.lunge_s") + Rules.f(&"tackle.miss_recovery_s") + 0.1)
		"crack":
			_go(door(entry["building"]))
			if trial.wanted_card(sim) == "smoke_bomb":
				equal(use(1, _card("smoke_bomb"), {"point": p(1).pos}), "", "smoke")
				_wait(DT)
			for attempt: int in 2: # an alarm eats the first crowbar
				if Heists.carried_by(sim, 1) == entry["building"]:
					break
				equal(use(1, _card("crowbar"), {"target": entry["building"]}), "", "crowbar")
				_wait(Rules.f(&"crack.start_hold_s") + 0.1)
				crack(1)
				_wait(DT)
		"reach":
			_go(Run.point(entry["at"]))
		"bank":
			_go(sim.vault_of(p(1)))


func test_every_course_can_be_finished() -> void:
	equal(Run.courses().size(), 3, "three courses")
	for course: Dictionary in Run.courses():
		_start(course["id"])
		for attempt: int in (course["steps"] as Array).size() * 2:
			if trial.finished:
				break
			_do_step()
		check(trial.finished, "%s stuck at step %d" % [course["id"], trial.step])
		check(trial.time(sim) > 0.0, "%s has a time" % course["id"])
		equal(trial.penalty_s, 0.0, "%s with smoke has no penalty" % course["id"])


func test_alarm_without_smoke_costs_time_but_not_the_run() -> void:
	_start("big_night")
	var building: String = trial.current()["building"]
	_go(door(building))
	equal(use(1, _card("crowbar"), {"target": building}), "", "crowbar")
	_wait(Rules.f(&"crack.start_hold_s") + 0.1)
	equal(trial.penalty_s, Run.ALARM_PENALTY_S, "penalty")
	check(_card("crowbar") != 0, "a new crowbar arrives")


func test_best_times_keep_only_the_fastest() -> void:
	var old: String = Times.path
	Times.path = "user://trial_times_test.cfg"
	DirAccess.remove_absolute(Times.path)
	check(Times.submit_time("first_job", 80.0), "first time is a best")
	check(not Times.submit_time("first_job", 90.0), "slower is not")
	check(Times.submit_time("first_job", 70.0), "faster is")
	equal(Times.best("first_job"), 70.0, "kept")
	DirAccess.remove_absolute(Times.path)
	Times.path = old
