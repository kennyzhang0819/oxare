@tool
class_name Wall
extends StaticBody3D
# A block of pale stone with a cap, for walls, ledges and steps, any size. Its origin is the middle of its underside.

const _ROUND := 0.04
# How high its cap is, and how far that stands out.
const _CAP := 0.14
const _OUT := 0.05

@export var size := Vector3(4, 3.4, 0.6):
	set(v):
		size = v.max(Vector3.ONE * 0.1)
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("wall %s" % size, _draw))
	Made.shape(self, Made.box(size), Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0)))


func _draw(m: Model) -> void:
	var low := size.y - _CAP
	m.put(Surf.rounded_box(Vector3(size.x, low, size.z), 0.02, 1), Paint.STONE, Vector3(0, low / 2, 0))
	m.put(Surf.rounded_box(Vector3(size.x + 2 * _OUT, _CAP, size.z + 2 * _OUT), _ROUND, 2), Paint.CAP, Vector3(0, size.y - _CAP / 2, 0))
