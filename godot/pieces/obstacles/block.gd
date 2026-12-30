@tool
class_name Block
extends AnimatableBody3D
# A plain block of iron plates, any size.

const _ROUND := 0.3

@export var size := Vector3(4, 1.2, 4):
	set(v):
		size = v.max(Vector3.ONE * 0.1)
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	var r := minf(_ROUND, minf(size.x, minf(size.y, size.z)) / 2)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0))
	Made.mesh(self, Model.shared("block %s" % size, func(m: Model) -> void: m.add(Surf.rounded_box(size, r, 4, 1), Paint.DECK_IRON)), at)
	Made.shape(self, Made.box(size, r), at)
