# The host of a solo trial: a normal match with one player, set up as a course.
extends HostSession

const Run := preload("res://scripts/trials/trial_run.gd")

var course_id: String = ""
var run: Run = Run.new()


func start_match() -> bool:
	var course: Dictionary = Run.find(course_id)
	# The same seed every time, so the dials are the same on every attempt.
	seed_override = int(course["seed"])
	if not super.start_match():
		return false
	run.setup(sim, sim.players.keys()[0], course)
	_publish(true)
	return true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if sim != null:
		run.tick(sim)
