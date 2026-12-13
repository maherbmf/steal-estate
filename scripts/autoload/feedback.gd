# The only way to trigger motion, sound and rumble: Feedback.play(&"event", position).
# Stub until task 2.17: it only reports the event. Local, cosmetic.
extends Node

signal played(event: StringName, position: Vector3)


func play(event: StringName, position: Vector3 = Vector3.ZERO) -> void:
	played.emit(event, position)
