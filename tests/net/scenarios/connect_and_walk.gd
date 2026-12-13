# Everyone joins, walks to the clock tower's side of their own bridge and agrees on the state.
extends "res://tests/net/scenario.gd"

var arrived: bool = false


func duration() -> float:
	return 25.0


func tick(time: float) -> void:
	if time < 2.5:
		return
	var vault: Vector3 = view.own_vault()
	var goal: Vector3 = vault.normalized() * 28.0
	if pilot.walk(goal, 2.0):
		arrived = true


func verdict() -> String:
	if not arrived:
		return "never reached the goal, at %s" % view.player.global_position
	if test.corrections() > 2:
		return "%d movement corrections" % test.corrections()
	if session.state["players"].size() != clients + 1:
		return "sees %d players" % session.state["players"].size()
	return ""
