@tool
class_name Blockade
extends AnimatableBody3D
# A squat iron block with a steel top, cut through by a line of light.

const SIZE := Vector3(2, 1.5, 2)


func _ready() -> void:
	Made.mesh(self, Model.shared("blockade", _draw))


static func _draw(m: Model) -> void:
	Machined.block(m, SIZE, 1.0)
