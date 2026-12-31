@tool
class_name Wall
extends StaticBody3D
# A block of pale stone, for walls, ledges and steps, any size. Its origin is the middle of its underside.

const _ROUND := 0.05

@export var size := Vector3(4, 3.4, 0.6):
	set(v):
		size = v.max(Vector3.ONE * 0.1)
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0))
	Made.mesh(self, Model.shared("wall %s" % size, func(m: Model) -> void: m.add(Surf.rounded_box(size, _ROUND, 2), Paint.STONE)), at)
	Made.shape(self, Made.box(size), at)
