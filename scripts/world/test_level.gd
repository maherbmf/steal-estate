# Movement test floor (task 0.3): ramps, 1.0 / 1.6 / 2.0 m ledges, boxes, a tall block for
# camera collision and a 10 m sprint lane. Local only.
extends Node3D

const FLOOR_M: float = 60.0
const LEDGES_M: Array[float] = [1.0, 1.6, 2.0]
const RAMPS_DEG: Array[int] = [15, 30]
const LANE_M: int = 10
const FALL_LIMIT_Y: float = -10.0

@export var player: Player
@export var spawn: Marker3D


func _ready() -> void:
	GreyBox.box(self, Vector3(0, -0.5, 0), Vector3(FLOOR_M, 1, FLOOR_M), Tokens.GREY_FLOOR)
	_build_ledges()
	_build_ramps()
	_build_lane()
	_build_clutter()
	player.teleport(spawn.global_position)


func _physics_process(_delta: float) -> void:
	if player.global_position.y < FALL_LIMIT_Y:
		player.teleport(spawn.global_position)


func _build_ledges() -> void:
	for index: int in LEDGES_M.size():
		var height: float = LEDGES_M[index]
		var x: float = -10.0 + index * 6.0
		var color: Color = Tokens.CASH_MINT if height <= Rules.f(&"move.mantle_m") else Tokens.ALARM_RED
		GreyBox.box(self, Vector3(x, height * 0.5, -12), Vector3(4, height, 4), color)
		GreyBox.label(self, Vector3(x, height + 0.6, -10), tr("LEVEL_LEDGE") % height)


func _build_ramps() -> void:
	for index: int in RAMPS_DEG.size():
		var angle: float = deg_to_rad(RAMPS_DEG[index])
		var x: float = 9.0 + index * 6.0
		var length: float = 8.0
		var rise: float = sin(angle) * length
		var run: float = cos(angle) * length
		# The top face starts at floor level; the slab is 0.4 m thick.
		var center: Vector3 = Vector3(x, rise * 0.5 - cos(angle) * 0.2,
				-8.0 - run * 0.5 - sin(angle) * 0.2)
		GreyBox.box(self, center, Vector3(4, 0.4, length), Tokens.GREY_BLOCK, Vector3(angle, 0, 0))
		var top_z: float = -8.0 - run - 2.0
		GreyBox.box(self, Vector3(x, rise * 0.5, top_z), Vector3(4, rise, 4), Tokens.GREY_BLOCK)
		GreyBox.label(self, Vector3(x, rise + 0.8, top_z), tr("LEVEL_RAMP") % RAMPS_DEG[index])


func _build_lane() -> void:
	for metre: int in [0, 5, LANE_M]:
		GreyBox.box(self, Vector3(-18, 0.005, 5.0 - metre), Vector3(4, 0.01, 0.15), Tokens.LOOT_GOLD)
		GreyBox.label(self, Vector3(-20.5, 0.8, 5.0 - metre), tr("LEVEL_METRES") % metre)
	GreyBox.label(self, Vector3(-18, 2.5, 5.0 - LANE_M), tr("LEVEL_LANE"))


func _build_clutter() -> void:
	GreyBox.box(self, Vector3(6, 0.4, 6), Vector3(1.5, 0.8, 1.5), Tokens.GADGET_VIOLET)
	GreyBox.box(self, Vector3(8, 0.7, 8), Vector3(2, 1.4, 2), Tokens.GADGET_VIOLET)
	GreyBox.box(self, Vector3(10.5, 0.2, 5), Vector3(2, 0.4, 2), Tokens.GADGET_VIOLET)
	GreyBox.box(self, Vector3(16, 4.5, 12), Vector3(10, 9, 10), Tokens.GREY_BLOCK)
	GreyBox.box(self, Vector3(-8, 1.5, 14), Vector3(8, 3, 1), Tokens.GREY_BLOCK)
