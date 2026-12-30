@tool
class_name Crate
extends Prop
# A cage of thin bars with a core of light hanging in it.

@export var size := Vector3(2, 1.2, 2):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("crate %s" % size, Machined.lantern.bind(size)), Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0)))
	Made.shape(self, Made.box(size, rounding(size)), Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0)))
