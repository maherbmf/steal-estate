# A boat or a duck going slowly round the moat. Cosmetic only.
extends Node3D

var angle: float = 0.0


func _process(delta: float) -> void:
	angle += delta * 0.025
	var radius: float = (TownLayout.SQUARE_R + TownLayout.MOAT_R) * 0.5 + sin(angle * 7.0) * 0.8
	position = Vector3(cos(angle) * radius, TownLayout.WATER_Y + sin(angle * 60.0) * 0.04, sin(angle) * radius)
	rotation = Vector3(sin(angle * 50.0) * 0.04, -angle - PI * 0.5 if name.begins_with("boat") else -angle + PI * 0.5, 0)
