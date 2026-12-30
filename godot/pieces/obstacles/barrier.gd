@tool
class_name Barrier
extends AnimatableBody3D
# A row of upright blades between a black foot and a thin rail.

const SIZE := Vector3(2.5, 1.4, 0.5)


func _ready() -> void:
	Made.mesh(self, Model.shared("barrier", Machined.barrier.bind(SIZE)))
	Made.shape(self, Made.box(SIZE, 0.05), Transform3D(Basis.IDENTITY, Vector3(0, SIZE.y / 2, 0)))
