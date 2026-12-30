@tool
class_name Crate
extends Prop
# An open cage of steel bars with a dark core hanging inside it.

@export var size := Vector3(2, 1.2, 2):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("crate %s" % size, Machined.cage.bind(size)))
	Made.shape(self, Made.box(size, rounding(size)), Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0)))
