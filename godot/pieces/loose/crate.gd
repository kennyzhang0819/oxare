@tool
class_name Crate
extends Prop
# A white crate with a dark cross on every face and a green light round each corner.

@export var size := Vector3(2, 1.2, 2):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)


func _build() -> void:
	Made.clear(self)
	var r := minf(0.22, minf(size.x, minf(size.y, size.z)) / 2) * 0.99
	var at := Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0))
	Made.mesh(self, Model.shared("crate %s" % size, func(m: Model) -> void: m.add(Surf.rounded_box(size, r, 6), Paint.CRATE)), at)
	Made.shape(self, Made.box(size, r), at)
