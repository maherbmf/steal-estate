# Everybody brings houses home, then player 1 robs the host: the basic loop, over the network.
extends "res://tests/net/scenario.gd"

var _built: bool = false


func duration() -> float:
	return 45.0


func tick(time: float) -> void:
	if not playing():
		return
	if role == "host" and not _built:
		_built = true
		build(0, "donut", 2, 1)
	if time < 22.0:
		pilot.play()
	elif index == 1:
		pilot.play(true)
	else:
		pilot.stop()


func verdict() -> String:
	if int(heard.get("settled", 0)) < clients + 1:
		return "only %d houses came home" % int(heard.get("settled", 0))
	if not heard.has("uproot_start") or not heard.has("uprooted"):
		return "nobody got robbed: %s" % heard
	if test.corrections() > 3:
		return "%d corrections" % test.corrections()
	return ""
