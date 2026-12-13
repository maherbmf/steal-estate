# The match view for a trial: the house's buildings look like nobody's colour, the tower shows
# the run time, and trial_marks draws where to go.
extends MatchView

const Run := preload("res://scripts/trials/trial_run.gd")
const Times := preload("res://scripts/trials/trial_times.gd")
const Marks := preload("res://scripts/trials/trial_marks.gd")

var host: HostSession
var run: Run


func setup(client: ClientSession, count: int, spawn: Vector3,
		city_id: String = CityLayout.DEFAULT_CITY) -> void:
	super.setup(client, count, spawn, city_id)
	var marks: Marks = Marks.new()
	marks.view = self
	add_child(marks)


func color_of(peer: int) -> Color:
	return Tokens.ALARM_RED if peer == Run.HOUSE else super.color_of(peer)


func player_label(peer: int) -> String:
	return "$" if peer == Run.HOUSE else super.player_label(peer)


func _update_labels() -> void:
	super._update_labels()
	(_labels["clock"] as Label3D).text = Times.text(run.time(host.sim)).get_slice(".", 0)
