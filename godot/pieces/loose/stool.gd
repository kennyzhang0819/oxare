@tool
class_name Stool
extends SlidingPiece
# A cage whose bars lie the one way it slides, with a core of light hanging in it.

@export var size := Vector3(2, 1.2, 1):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)


func _block_size() -> Vector3:
	return size


func _lift() -> float:
	return size.y / 2 + 0.02


func _dress(body: RigidBody3D) -> void:
	Made.mesh(body, Model.shared("stool %s" % size, Machined.lantern.bind(size, 0)))
	Made.shape(body, Made.box(size, Prop.rounding(size)))
